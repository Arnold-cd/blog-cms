use std::collections::{HashMap, HashSet};
use std::fs;
use std::path::PathBuf;
use std::sync::atomic::{AtomicBool, AtomicU64, Ordering};
use std::sync::{Arc, Mutex as StdMutex};
use std::time::{Duration, SystemTime, UNIX_EPOCH};

use axum::extract::{Request, State};
use axum::http::header::{COOKIE, REFERER, USER_AGENT};
use axum::middleware::Next;
use axum::response::Response;
use reqwest::Url;
use serde::{Deserialize, Serialize};
use sha2::{Digest, Sha256};
use tokio::sync::{broadcast, Mutex};
use tracing::warn;

use crate::security::extract_client_ip;

const MAX_SSE_PER_IP: usize = 5;
const MAX_GLOBAL_SSE: usize = 2000;
const MAX_SEEN_VISITORS_PER_DAY: usize = 250_000;

#[derive(Clone, Debug, Default, Serialize)]
pub struct PublicVisitorStats {
    pub online: usize,
    pub today_views: u64,
    pub total_views: u64,
}

#[derive(Default)]
struct LiveState {
    global_conns: usize,
    ip_conns: HashMap<String, usize>,
    reader_tabs: HashMap<String, usize>,
}

struct LiveTracker {
    state: StdMutex<LiveState>,
    total_views: AtomicU64,
    today_views: AtomicU64,
    live_dirty: AtomicBool,
    tx: broadcast::Sender<PublicVisitorStats>,
}

impl LiveTracker {
    fn new(initial_total: u64, initial_today: u64) -> Self {
        let (tx, _) = broadcast::channel(64);
        Self {
            state: StdMutex::new(LiveState::default()),
            total_views: AtomicU64::new(initial_total),
            today_views: AtomicU64::new(initial_today),
            live_dirty: AtomicBool::new(false),
            tx,
        }
    }

    fn current_stats(&self) -> PublicVisitorStats {
        let online = self
            .state
            .lock()
            .map(|g| g.reader_tabs.len())
            .unwrap_or(0);
        PublicVisitorStats {
            online,
            today_views: self.today_views.load(Ordering::Relaxed),
            total_views: self.total_views.load(Ordering::Relaxed),
        }
    }

    fn mark_dirty(&self) {
        self.live_dirty.store(true, Ordering::Release);
    }

    fn flush_live_broadcast(&self) {
        if self.live_dirty.swap(false, Ordering::AcqRel) {
            let _ = self.tx.send(self.current_stats());
        }
    }
}

pub struct LiveReaderGuard {
    tracker: Arc<LiveTracker>,
    ip: String,
    reader_key: String,
}

impl Drop for LiveReaderGuard {
    fn drop(&mut self) {
        if let Ok(mut guard) = self.tracker.state.lock() {
            guard.global_conns = guard.global_conns.saturating_sub(1);
            if let Some(cnt) = guard.ip_conns.get_mut(&self.ip) {
                if *cnt <= 1 {
                    guard.ip_conns.remove(&self.ip);
                } else {
                    *cnt -= 1;
                }
            }
            if let Some(tabs) = guard.reader_tabs.get_mut(&self.reader_key) {
                if *tabs <= 1 {
                    guard.reader_tabs.remove(&self.reader_key);
                } else {
                    *tabs -= 1;
                }
            }
        }
        self.tracker.mark_dirty();
    }
}

#[derive(Clone, Debug, Default, Serialize, Deserialize)]
pub struct DailyMetric {
    pub views: u64,
    pub unique_visitors: u64,
}

#[derive(Clone, Debug, Default, Serialize, Deserialize)]
pub struct PersistedAnalytics {
    pub total_views: u64,
    pub daily: HashMap<String, DailyMetric>,
    pub path_views: HashMap<String, u64>,
    pub referrers: HashMap<String, u64>,
}

struct RuntimeAnalytics {
    data: PersistedAnalytics,
    active_day: String,
    daily_salt: String,
    seen_visitors: HashSet<String>,
    dirty: bool,
}

#[derive(Clone)]
pub struct AnalyticsStore {
    file_path: PathBuf,
    inner: Arc<Mutex<RuntimeAnalytics>>,
    live: Arc<LiveTracker>,
}

#[derive(Clone, Debug)]
pub struct AnalyticsSnapshot {
    pub total_views: u64,
    pub today_date: String,
    pub today_views: u64,
    pub today_uniques: u64,
    pub recent_days: Vec<(String, u64, u64)>,
    pub top_pages: Vec<(String, u64)>,
    pub top_referrers: Vec<(String, u64)>,
}

impl AnalyticsStore {
    pub fn load_or_new(file_path: &str) -> Self {
        let path = PathBuf::from(file_path);
        let data = fs::read_to_string(&path)
            .ok()
            .and_then(|raw| serde_json::from_str::<PersistedAnalytics>(&raw).ok())
            .unwrap_or_default();

        let today = utc_today_string();
        let salt = generate_daily_salt(&today);
        let initial_total = data.total_views;
        let initial_today = data.daily.get(&today).map(|d| d.views).unwrap_or(0);

        Self {
            file_path: path,
            inner: Arc::new(Mutex::new(RuntimeAnalytics {
                data,
                active_day: today,
                daily_salt: salt,
                seen_visitors: HashSet::new(),
                dirty: false,
            })),
            live: Arc::new(LiveTracker::new(initial_total, initial_today)),
        }
    }

    pub fn public_stats(&self) -> PublicVisitorStats {
        self.live.current_stats()
    }

    /// Registers a live SSE reader connection (capped per IP, deduplicated per visitor hash).
    pub async fn enter_live_reader(
        &self,
        ip: &str,
        user_agent: &str,
    ) -> Option<(
        PublicVisitorStats,
        broadcast::Receiver<PublicVisitorStats>,
        LiveReaderGuard,
    )> {
        let salt = {
            let guard = self.inner.lock().await;
            guard.daily_salt.clone()
        };
        let reader_key = hash_visitor(ip, user_agent, &salt);

        {
            let mut state = self.live.state.lock().ok()?;
            if state.global_conns >= MAX_GLOBAL_SSE {
                return None;
            }
            let count = state.ip_conns.get(ip).copied().unwrap_or(0);
            if count >= MAX_SSE_PER_IP {
                return None;
            }
            state.global_conns += 1;
            *state.ip_conns.entry(ip.to_string()).or_insert(0) += 1;
            *state.reader_tabs.entry(reader_key.clone()).or_insert(0) += 1;
        }

        let rx = self.live.tx.subscribe();
        let stats = self.live.current_stats();
        self.live.mark_dirty();

        Some((
            stats,
            rx,
            LiveReaderGuard {
                tracker: self.live.clone(),
                ip: ip.to_string(),
                reader_key,
            },
        ))
    }

    pub fn spawn_flusher(&self) {
        let store = self.clone();
        tokio::spawn(async move {
            let mut disk_ticker = tokio::time::interval(Duration::from_secs(30));
            disk_ticker.set_missed_tick_behavior(tokio::time::MissedTickBehavior::Skip);
            loop {
                disk_ticker.tick().await;
                store.flush_if_dirty().await;
            }
        });

        let live_store = self.clone();
        tokio::spawn(async move {
            let mut sse_ticker = tokio::time::interval(Duration::from_secs(2));
            sse_ticker.set_missed_tick_behavior(tokio::time::MissedTickBehavior::Skip);
            loop {
                sse_ticker.tick().await;
                live_store.live.flush_live_broadcast();
            }
        });
    }

    pub async fn flush_if_dirty(&self) {
        let snapshot_json = {
            let mut guard = self.inner.lock().await;
            if !guard.dirty {
                return;
            }
            guard.dirty = false;
            serde_json::to_string_pretty(&guard.data).ok()
        };

        if let Some(json) = snapshot_json {
            if let Some(parent) = self.file_path.parent() {
                if !parent.as_os_str().is_empty() {
                    let _ = tokio::fs::create_dir_all(parent).await;
                }
            }
            if let Err(err) = tokio::fs::write(&self.file_path, json).await {
                warn!("Failed writing analytics file {}: {err}", self.file_path.display());
            }
        }
    }

    pub async fn record_view(
        &self,
        path: &str,
        client_ip: &str,
        user_agent: &str,
        referer_host: Option<&str>,
    ) {
        let today = utc_today_string();
        let mut guard = self.inner.lock().await;

        if guard.active_day != today {
            guard.active_day = today.clone();
            guard.daily_salt = generate_daily_salt(&today);
            guard.seen_visitors.clear();
        } else if guard.seen_visitors.len() >= MAX_SEEN_VISITORS_PER_DAY {
            guard.seen_visitors.clear();
        }

        let visitor_hash = hash_visitor(client_ip, user_agent, &guard.daily_salt);
        let is_new = guard.seen_visitors.insert(visitor_hash);

        guard.data.total_views += 1;
        let total_views = guard.data.total_views;
        let day_entry = guard.data.daily.entry(today).or_default();
        day_entry.views += 1;
        let today_views = day_entry.views;
        if is_new {
            day_entry.unique_visitors += 1;
        }

        *guard.data.path_views.entry(path.to_string()).or_insert(0) += 1;

        if let Some(ref_host) = referer_host {
            *guard
                .data
                .referrers
                .entry(ref_host.to_string())
                .or_insert(0) += 1;
        }

        guard.dirty = true;
        drop(guard);

        self.live.total_views.store(total_views, Ordering::Relaxed);
        self.live.today_views.store(today_views, Ordering::Relaxed);
        self.live.mark_dirty();
    }

    pub async fn snapshot(&self) -> AnalyticsSnapshot {
        let today = utc_today_string();
        let guard = self.inner.lock().await;

        let today_metric = guard.data.daily.get(&today).cloned().unwrap_or_default();

        let mut recent_days: Vec<(String, u64, u64)> = guard
            .data
            .daily
            .iter()
            .map(|(day, m)| (day.clone(), m.views, m.unique_visitors))
            .collect();
        recent_days.sort_by(|a, b| b.0.cmp(&a.0));
        recent_days.truncate(14);

        let mut top_pages: Vec<(String, u64)> = guard
            .data
            .path_views
            .iter()
            .map(|(k, v)| (k.clone(), *v))
            .collect();
        top_pages.sort_by(|a, b| b.1.cmp(&a.1).then_with(|| a.0.cmp(&b.0)));
        top_pages.truncate(15);

        let mut top_referrers: Vec<(String, u64)> = guard
            .data
            .referrers
            .iter()
            .map(|(k, v)| (k.clone(), *v))
            .collect();
        top_referrers.sort_by(|a, b| b.1.cmp(&a.1).then_with(|| a.0.cmp(&b.0)));
        top_referrers.truncate(10);

        AnalyticsSnapshot {
            total_views: guard.data.total_views,
            today_date: today,
            today_views: today_metric.views,
            today_uniques: today_metric.unique_visitors,
            recent_days,
            top_pages,
            top_referrers,
        }
    }
}

/// Privacy-safe analytics middleware:
/// - Skips static assets, healthchecks, webhooks, and `/stats`.
/// - Respects `sllk_consent=essential` (skips visitor recording completely).
/// - Never persists raw IP addresses or User-Agents.
pub async fn analytics_middleware(
    State(analytics): State<AnalyticsStore>,
    req: Request,
    next: Next,
) -> Response {
    let method = req.method().clone();
    let path = req.uri().path().to_string();

    let trackable = method == axum::http::Method::GET
        && !path.starts_with("/styles.css")
        && !path.starts_with("/fonts/")
        && !path.starts_with("/assets/")
        && !path.starts_with("/api/")
        && path != "/health"
        && path != "/stats"
        && path != "/robots.txt"
        && path != "/sitemap.xml"
        && path != "/favicon.ico"
        && path != "/favicon.svg"
        && path != "/apple-touch-icon.png";

    let consent = req
        .headers()
        .get(COOKIE)
        .and_then(|v| v.to_str().ok())
        .and_then(|raw| extract_cookie(raw, "sllk_consent"))
        .map(str::to_string);

    let client_ip = if trackable {
        extract_client_ip(&req)
    } else {
        String::new()
    };
    let user_agent = if trackable {
        req.headers()
            .get(USER_AGENT)
            .and_then(|v| v.to_str().ok())
            .unwrap_or("")
            .to_string()
    } else {
        String::new()
    };
    let referer_host = if trackable {
        req.headers()
            .get(REFERER)
            .and_then(|v| v.to_str().ok())
            .and_then(|r| Url::parse(r).ok())
            .and_then(|u| u.host_str().map(ToString::to_string))
    } else {
        None
    };

    let resp = next.run(req).await;

    if trackable
        && resp.status().is_success()
        && consent.as_deref() != Some("essential")
    {
        analytics
            .record_view(&path, &client_ip, &user_agent, referer_host.as_deref())
            .await;
    }

    resp
}

pub fn extract_cookie<'a>(cookie_header: &'a str, name: &str) -> Option<&'a str> {
    for part in cookie_header.split(';') {
        let trimmed = part.trim();
        if let Some((k, v)) = trimmed.split_once('=') {
            if k.trim() == name {
                return Some(v.trim());
            }
        }
    }
    None
}

fn hash_visitor(ip: &str, ua: &str, salt: &str) -> String {
    let mut hasher = Sha256::new();
    hasher.update(salt.as_bytes());
    hasher.update(b"|");
    hasher.update(ip.as_bytes());
    hasher.update(b"|");
    hasher.update(ua.as_bytes());
    hex::encode(hasher.finalize())
}

fn generate_daily_salt(day: &str) -> String {
    let nanos = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .map(|d| d.as_nanos())
        .unwrap_or(0);
    format!("{day}-{nanos}")
}

/// Computes `YYYY-MM-DD` in UTC without external date crates.
pub fn utc_today_string() -> String {
    let secs = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .map(|d| d.as_secs() as i64)
        .unwrap_or(0);
    let days = secs.div_euclid(86_400);
    let (year, month, day) = civil_from_days(days);
    format!("{year:04}-{month:02}-{day:02}")
}

fn civil_from_days(days: i64) -> (i64, u32, u32) {
    let z = days + 719_468;
    let era = if z >= 0 { z } else { z - 146_096 } / 146_097;
    let doe = (z - era * 146_097) as u64;
    let yoe = (doe - doe / 1460 + doe / 36524 - doe / 146_096) / 365;
    let y = (yoe as i64) + era * 400;
    let doy = doe - (365 * yoe + yoe / 4 - yoe / 100);
    let mp = (5 * doy + 2) / 153;
    let d = doy - (153 * mp + 2) / 5 + 1;
    let m = if mp < 10 { mp + 3 } else { mp - 9 };
    let year = y + if m <= 2 { 1 } else { 0 };
    (year, m as u32, d as u32)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn extracts_cookies_and_hashes_without_exposing_ip() {
        let header = "foo=bar; sllk_consent=accepted; theme=dark";
        assert_eq!(extract_cookie(header, "sllk_consent"), Some("accepted"));
        assert_eq!(extract_cookie(header, "missing"), None);

        let h = hash_visitor("203.0.113.5", "Mozilla/5.0", "2026-12-02-salt");
        assert_eq!(h.len(), 64);
        assert!(!h.contains("203.0.113.5"));
    }
}
