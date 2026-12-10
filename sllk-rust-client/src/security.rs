use std::collections::{HashMap, VecDeque};
use std::net::{IpAddr, SocketAddr};
use std::sync::Arc;
use std::time::{Instant, SystemTime, UNIX_EPOCH};

use axum::extract::{ConnectInfo, Request, State};
use axum::http::header::{HeaderName, HeaderValue, X_CONTENT_TYPE_OPTIONS, X_FRAME_OPTIONS};
use axum::http::StatusCode;
use axum::middleware::Next;
use axum::response::{IntoResponse, Response};
use reqwest::Url;
use tokio::sync::Mutex;
use tracing::warn;

/// Allowed upstream hosts for the `/library/:id/pdf` streaming proxy (SSRF protection).
const ALLOWED_PDF_HOSTS: &[&str] = &[
    "drive.google.com",
    "docs.google.com",
    "archive.org",
    "raw.githubusercontent.com",
    "github.com",
    "objects.githubusercontent.com",
];

/// Validates that an upstream PDF URL uses HTTPS and targets a known trusted archive host.
pub fn is_allowed_pdf_url(raw: &str) -> bool {
    let Ok(parsed) = Url::parse(raw.trim()) else {
        return false;
    };
    if parsed.scheme() != "https" {
        return false;
    }
    let Some(host) = parsed.host_str() else {
        return false;
    };
    let host_lower = host.to_ascii_lowercase();
    if host_lower == "localhost" || host_lower.parse::<IpAddr>().is_ok() {
        return false;
    }

    ALLOWED_PDF_HOSTS.iter().any(|allowed| {
        host_lower == *allowed || host_lower.ends_with(&format!(".{allowed}"))
    })
}

/// Constant-time string comparison for bearer/admin/webhook secrets.
pub fn constant_time_eq(a: &str, b: &str) -> bool {
    let ab = a.as_bytes();
    let bb = b.as_bytes();
    if ab.len() != bb.len() {
        return false;
    }
    let mut diff = 0u8;
    for (x, y) in ab.iter().zip(bb.iter()) {
        diff |= x ^ y;
    }
    diff == 0
}

/// Extracts the best client IP string from reverse-proxy headers or socket ConnectInfo.
pub fn extract_client_ip(req: &Request) -> String {
    let addr = req.extensions().get::<ConnectInfo<SocketAddr>>().map(|c| c.0);
    extract_ip_from_parts(req.headers(), addr)
}

pub fn extract_ip_from_parts(headers: &axum::http::HeaderMap, addr: Option<SocketAddr>) -> String {
    if let Some(xff) = headers.get("x-forwarded-for").and_then(|v| v.to_str().ok()) {
        if let Some(first) = xff.split(',').next().map(str::trim).filter(|s| !s.is_empty()) {
            return first.to_string();
        }
    }
    if let Some(real_ip) = headers.get("x-real-ip").and_then(|v| v.to_str().ok()) {
        let trimmed = real_ip.trim();
        if !trimmed.is_empty() {
            return trimmed.to_string();
        }
    }
    if let Some(a) = addr {
        return a.ip().to_string();
    }
    "unknown".to_string()
}

/// Adds strict HTTP security headers to every response.
pub async fn security_headers_middleware(req: Request, next: Next) -> Response {
    let mut resp = next.run(req).await;
    let headers = resp.headers_mut();

    headers.insert(X_CONTENT_TYPE_OPTIONS, HeaderValue::from_static("nosniff"));
    headers.insert(X_FRAME_OPTIONS, HeaderValue::from_static("DENY"));
    headers.insert(
        HeaderName::from_static("referrer-policy"),
        HeaderValue::from_static("strict-origin-when-cross-origin"),
    );
    headers.insert(
        HeaderName::from_static("permissions-policy"),
        HeaderValue::from_static("camera=(), microphone=(), geolocation=()"),
    );
    headers.insert(
        HeaderName::from_static("cross-origin-opener-policy"),
        HeaderValue::from_static("same-origin"),
    );
    headers.insert(
        HeaderName::from_static("content-security-policy"),
        HeaderValue::from_static(
            "default-src 'self'; \
             script-src 'self' 'unsafe-inline' https://cdn.jsdelivr.net; \
             worker-src 'self' blob: https://cdn.jsdelivr.net; \
             style-src 'self' 'unsafe-inline' https://fonts.googleapis.com; \
             font-src 'self' https://fonts.gstatic.com; \
             img-src 'self' https: data:; \
             connect-src 'self' https://cdn.jsdelivr.net; \
             frame-src https://drive.google.com https://www.youtube-nocookie.com https://www.youtube.com; \
             object-src 'none'; \
             base-uri 'self'; \
             frame-ancestors 'none'",
        ),
    );

    resp
}

#[derive(Clone)]
pub struct RateLimiter {
    buckets: Arc<Mutex<HashMap<String, VecDeque<Instant>>>>,
    last_cleanup_unix: Arc<Mutex<u64>>,
}

impl RateLimiter {
    pub fn new() -> Self {
        Self {
            buckets: Arc::new(Mutex::new(HashMap::new())),
            last_cleanup_unix: Arc::new(Mutex::new(0)),
        }
    }

    pub async fn allow(&self, bucket_key: &str, max_requests: usize, window_secs: u64) -> bool {
        let now = Instant::now();
        let window = std::time::Duration::from_secs(window_secs);
        let mut map = self.buckets.lock().await;

        let queue = map.entry(bucket_key.to_string()).or_default();
        while let Some(&front) = queue.front() {
            if now.duration_since(front) > window {
                queue.pop_front();
            } else {
                break;
            }
        }

        if queue.len() >= max_requests {
            return false;
        }
        queue.push_back(now);

        // Periodically prune stale IP buckets to keep memory bounded
        if map.len() > 2000 {
            let now_u = SystemTime::now()
                .duration_since(UNIX_EPOCH)
                .map(|d| d.as_secs())
                .unwrap_or(0);
            let mut last = self.last_cleanup_unix.lock().await;
            if now_u.saturating_sub(*last) >= 60 {
                *last = now_u;
                map.retain(|_, q| {
                    q.back()
                        .map(|&t| now.duration_since(t) <= window)
                        .unwrap_or(false)
                });
            }
        }

        true
    }
}

/// Sliding-window rate-limiting middleware tuned per route class.
pub async fn rate_limit_middleware(
    State(limiter): State<RateLimiter>,
    req: Request,
    next: Next,
) -> Response {
    let path = req.uri().path().to_string();

    // Skip rate limiting on lightweight embedded assets
    if path.starts_with("/styles.css")
        || path.starts_with("/reader.js")
        || path.starts_with("/script_studio.js")
        || path.starts_with("/fonts/")
        || path.starts_with("/assets/")
    {
        return next.run(req).await;
    }

    let ip = extract_client_ip(&req);
    let (route_class, max_req, window_secs) = if path.ends_with("/pdf") {
        ("pdf", 30, 60)
    } else if path == "/webhook/github" {
        ("webhook", 20, 60)
    } else if path == "/stats" || path == "/consent" {
        ("sensitive", 30, 60)
    } else {
        ("web", 180, 60)
    };

    let key = format!("{route_class}:{ip}");
    if !limiter.allow(&key, max_req, window_secs).await {
        warn!("Rate limit exceeded for {key} on {path}");
        return (
            StatusCode::TOO_MANY_REQUESTS,
            [("retry-after", "60")],
            "Too many requests. Please slow down.",
        )
            .into_response();
    }

    next.run(req).await
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn ssrf_allowlist_blocks_internal_and_http_urls() {
        assert!(is_allowed_pdf_url(
            "https://drive.google.com/uc?export=download&id=abc&confirm=t"
        ));
        assert!(is_allowed_pdf_url(
            "https://archive.org/download/Meetambal/Meetambal.pdf"
        ));
        assert!(is_allowed_pdf_url(
            "https://ia801234.us.archive.org/12/items/test.pdf"
        ));
        assert!(!is_allowed_pdf_url("http://archive.org/download/a.pdf"));
        assert!(!is_allowed_pdf_url("https://127.0.0.1/secret.pdf"));
        assert!(!is_allowed_pdf_url("https://169.254.169.254/latest/meta-data"));
        assert!(!is_allowed_pdf_url("https://localhost:8080/a.pdf"));
        assert!(!is_allowed_pdf_url("https://evil.example.com/a.pdf"));
    }

    #[test]
    fn constant_time_check_matches_exact() {
        assert!(constant_time_eq("secret123", "secret123"));
        assert!(!constant_time_eq("secret123", "secret124"));
        assert!(!constant_time_eq("secret123", "secret12"));
    }
}
