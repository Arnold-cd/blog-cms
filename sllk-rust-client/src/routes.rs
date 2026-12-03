use std::convert::Infallible;
use std::net::SocketAddr;
use std::time::Duration;

use askama::Template;
use axum::body::{Body, Bytes};
use axum::extract::{ConnectInfo, Path, Query, State};
use axum::http::header::{
    ACCEPT_RANGES, AUTHORIZATION, CACHE_CONTROL, CONTENT_DISPOSITION, CONTENT_LENGTH,
    CONTENT_RANGE, CONTENT_TYPE, RANGE, SET_COOKIE, USER_AGENT,
};
use axum::http::{HeaderMap, HeaderValue, StatusCode};
use axum::response::sse::{Event, KeepAlive, Sse};
use axum::response::{Html, IntoResponse, Response};
use axum::Json;
use futures_util::stream;
use hmac::{Hmac, Mac};
use reqwest::Client;
use serde::{Deserialize, Serialize};
use sha2::Sha256;
use tokio::sync::broadcast;
use tracing::{info, warn};

use crate::analytics::{AnalyticsStore, LiveReaderGuard, PublicVisitorStats};
use crate::cms::CmsStore;
use crate::meetei::{convert_unicode_to_pukok, translate_plain, translate_to_meetei_unicode, ScriptMode};
use crate::meetei_ref::{
    cheishing_thiba, cheitap_9, core_18, extensions_block, independent_vowels_7, khutam_5,
    khutam_signs, lolsum_10, lom_9, numerals_11, special_marks_3, CheishingEntry, GlyphEntry,
    KhutamEntry, VowelEntry,
};
use crate::models::{BlogPost, PdfDocument};
use crate::security::{constant_time_eq, extract_ip_from_parts, is_allowed_pdf_url};

type HmacSha256 = Hmac<Sha256>;

#[derive(Clone)]
pub struct AppState {
    pub cms: CmsStore,
    pub analytics: AnalyticsStore,
    pub pdf_http: Client,
}

impl AppState {
    pub fn new(cms: CmsStore, analytics: AnalyticsStore) -> Self {
        let pdf_http = Client::builder()
            .connect_timeout(Duration::from_secs(15))
            // Longer read timeout for streaming large manuscripts (100MB+)
            .timeout(Duration::from_secs(300))
            .redirect(reqwest::redirect::Policy::limited(10))
            .build()
            .expect("failed to build pdf streaming client");
        Self {
            cms,
            analytics,
            pdf_http,
        }
    }
}

const PAGE_SIZE: usize = 12;

#[derive(Deserialize, Default)]
pub struct FilterQuery {
    #[serde(default)]
    pub q: String,
    #[serde(default)]
    pub category: String,
    #[serde(default)]
    pub page: Option<usize>,
}

#[derive(Clone, Debug)]
pub struct CategoryLink {
    pub name: String,
    pub encoded: String,
}

#[derive(Clone, Debug)]
pub struct PageLink {
    pub number: usize,
    pub url: String,
    pub is_current: bool,
}

#[derive(Clone, Debug)]
pub struct Pagination {
    pub current_page: usize,
    pub total_pages: usize,
    pub total_items: usize,
    pub has_prev: bool,
    pub has_next: bool,
    pub prev_url: String,
    pub next_url: String,
    pub pages: Vec<PageLink>,
}

#[derive(Template)]
#[template(path = "home.html")]
struct HomeTemplate {
    site_title: String,
    site_description: String,
    featured_post: Option<BlogPost>,
    preview_posts: Vec<BlogPost>,
    preview_pdfs: Vec<PdfDocument>,
    preview_manuscripts: Vec<PdfDocument>,
    total_posts: usize,
    total_pdfs: usize,
    puya_count: usize,
    live_online: usize,
    live_total_views: u64,
}

#[derive(Template)]
#[template(path = "articles.html")]
struct ArticlesTemplate {
    site_title: String,
    site_description: String,
    posts: Vec<BlogPost>,
    categories: Vec<CategoryLink>,
    active_category: String,
    query: String,
    pagination: Pagination,
    total_posts: usize,
}

#[derive(Deserialize, Default)]
pub struct ScriptQuery {
    #[serde(default)]
    pub script: String,
}

#[derive(Deserialize, Default)]
pub struct StatsQuery {
    #[serde(default)]
    pub token: String,
}

#[derive(Deserialize)]
pub struct ConsentPayload {
    pub choice: String,
}

#[derive(Template)]
#[template(path = "article.html")]
struct ArticleTemplate {
    site_title: String,
    post: BlogPost,
    encoded_category: String,
    script_mode: String,
    display_title_text: String,
    display_summary_text: String,
    content_html: String,
    related_posts: Vec<BlogPost>,
}

#[derive(Template)]
#[template(path = "library.html")]
struct LibraryTemplate {
    site_title: String,
    site_description: String,
    documents: Vec<PdfDocument>,
    categories: Vec<CategoryLink>,
    active_category: String,
    query: String,
    pagination: Pagination,
    total_pdfs: usize,
}

#[derive(Template)]
#[template(path = "pdf_viewer.html")]
struct PdfViewerTemplate {
    site_title: String,
    doc: PdfDocument,
    stream_url: String,
    is_gdrive: bool,
    gdrive_preview_url: String,
}

#[derive(Template)]
#[template(path = "support.html")]
struct SupportTemplate {
    site_title: String,
    site_description: String,
    upi_pay_url: String,
}

#[derive(Template)]
#[template(path = "stats.html")]
struct StatsTemplate {
    site_title: String,
    total_views: u64,
    today_date: String,
    today_views: u64,
    today_uniques: u64,
    recent_days: Vec<(String, u64, u64)>,
    top_pages: Vec<(String, u64)>,
    top_referrers: Vec<(String, u64)>,
}

#[derive(Deserialize)]
pub struct TransliteratePayload {
    pub text: String,
}

#[derive(Serialize)]
pub struct TransliterateResponse {
    pub meetei: String,
    pub pukok: String,
}

#[derive(Template)]
#[template(path = "script.html")]
struct ScriptTemplate {
    site_title: String,
    core_18: Vec<GlyphEntry>,
    lom_9: Vec<GlyphEntry>,
    lolsum_10: Vec<GlyphEntry>,
    cheitap_9: Vec<GlyphEntry>,
    special_marks_3: Vec<GlyphEntry>,
    numerals_11: Vec<GlyphEntry>,
    cheishing_thiba: Vec<CheishingEntry>,
    khutam_5: Vec<KhutamEntry>,
    khutam_signs: Vec<KhutamEntry>,
    vowels_7: Vec<VowelEntry>,
    extensions: Vec<GlyphEntry>,
}

#[derive(Serialize)]
pub struct HealthResponse {
    status: &'static str,
    repo: String,
    branch: String,
    posts_count: usize,
    library_count: usize,
    last_synced_unix: u64,
}

fn render_html<T: Template>(tpl: T) -> Response {
    match tpl.render() {
        Ok(html) => (
            [(
                CACHE_CONTROL,
                "public, max-age=30, s-maxage=120, stale-while-revalidate=600",
            )],
            Html(html),
        )
            .into_response(),
        Err(err) => (
            StatusCode::INTERNAL_SERVER_ERROR,
            format!("Template rendering error: {err}"),
        )
            .into_response(),
    }
}

fn render_html_private<T: Template>(tpl: T) -> Response {
    match tpl.render() {
        Ok(html) => ([(CACHE_CONTROL, "no-store")], Html(html)).into_response(),
        Err(err) => (
            StatusCode::INTERNAL_SERVER_ERROR,
            format!("Template rendering error: {err}"),
        )
            .into_response(),
    }
}

pub async fn styles_css() -> impl IntoResponse {
    (
        [
            (CONTENT_TYPE, "text/css; charset=utf-8"),
            (
                CACHE_CONTROL,
                "public, max-age=300, s-maxage=3600, stale-while-revalidate=86400",
            ),
        ],
        include_str!("../static/styles.css"),
    )
}

pub async fn donation_qr_png() -> impl IntoResponse {
    (
        [
            (CONTENT_TYPE, "image/png"),
            (CACHE_CONTROL, "public, max-age=86400"),
        ],
        include_bytes!("../static/donation_qr.png").as_slice(),
    )
}

pub async fn kanglasha_svg() -> impl IntoResponse {
    (
        [
            (CONTENT_TYPE, "image/svg+xml; charset=utf-8"),
            (CACHE_CONTROL, "public, max-age=604800"),
        ],
        include_str!("../static/kanglasha.svg"),
    )
}

pub async fn kanglasha_mark_svg() -> impl IntoResponse {
    (
        [
            (CONTENT_TYPE, "image/svg+xml; charset=utf-8"),
            (CACHE_CONTROL, "public, max-age=604800"),
        ],
        include_str!("../static/kanglasha-mark.svg"),
    )
}

pub async fn meetei_cosmos_svg() -> impl IntoResponse {
    (
        [
            (CONTENT_TYPE, "image/svg+xml; charset=utf-8"),
            (CACHE_CONTROL, "public, max-age=604800"),
        ],
        include_str!("../static/meetei-cosmos.svg"),
    )
}

pub async fn sllk_banner_svg() -> impl IntoResponse {
    (
        [
            (CONTENT_TYPE, "image/svg+xml; charset=utf-8"),
            (CACHE_CONTROL, "public, max-age=604800"),
        ],
        include_str!("../static/sllk-banner.svg"),
    )
}

pub async fn font_pukok() -> impl IntoResponse {
    (
        [
            (CONTENT_TYPE, "font/otf"),
            (CACHE_CONTROL, "public, max-age=604800"),
        ],
        include_bytes!("../static/fonts/PukokEeyek.otf").as_slice(),
    )
}

pub async fn font_meetei() -> impl IntoResponse {
    (
        [
            (CONTENT_TYPE, "font/ttf"),
            (CACHE_CONTROL, "public, max-age=604800"),
        ],
        include_bytes!("../static/fonts/NotoSansMeeteiMayek-Regular.ttf").as_slice(),
    )
}

pub async fn consent_cookie(
    req_headers: HeaderMap,
    Json(payload): Json<ConsentPayload>,
) -> Response {
    let val = match payload.choice.trim() {
        "accepted" => "accepted",
        _ => "essential",
    };

    let is_https = req_headers
        .get("x-forwarded-proto")
        .and_then(|v| v.to_str().ok())
        .map(|p| p.eq_ignore_ascii_case("https"))
        .unwrap_or(false);

    let cookie = if is_https {
        format!("sllk_consent={val}; Path=/; Max-Age=15552000; SameSite=Lax; Secure")
    } else {
        format!("sllk_consent={val}; Path=/; Max-Age=15552000; SameSite=Lax")
    };

    let mut resp = (
        StatusCode::OK,
        Json(serde_json::json!({ "ok": true, "consent": val })),
    )
        .into_response();
    if let Ok(hv) = HeaderValue::from_str(&cookie) {
        resp.headers_mut().insert(SET_COOKIE, hv);
    }
    resp
}

pub async fn stats_page(
    State(state): State<AppState>,
    Query(query): Query<StatsQuery>,
    headers: HeaderMap,
) -> Response {
    let Some(expected_token) = state.cms.config.admin_stats_token.as_deref() else {
        return (
            StatusCode::FORBIDDEN,
            "Analytics dashboard disabled: set ADMIN_STATS_TOKEN in .env to enable.",
        )
            .into_response();
    };

    let provided_bearer = headers
        .get(AUTHORIZATION)
        .and_then(|v| v.to_str().ok())
        .and_then(|s| s.strip_prefix("Bearer "))
        .map(str::trim);

    let authorized = provided_bearer
        .map(|tok| constant_time_eq(tok, expected_token))
        .unwrap_or(false)
        || (!query.token.is_empty() && constant_time_eq(query.token.trim(), expected_token));

    if !authorized {
        return (StatusCode::UNAUTHORIZED, "Unauthorized: valid admin token required.")
            .into_response();
    }

    let snap = state.analytics.snapshot().await;
    render_html_private(StatsTemplate {
        site_title: state.cms.config.site_title.clone(),
        total_views: snap.total_views,
        today_date: snap.today_date,
        today_views: snap.today_views,
        today_uniques: snap.today_uniques,
        recent_days: snap.recent_days,
        top_pages: snap.top_pages,
        top_referrers: snap.top_referrers,
    })
}

pub async fn script_studio(State(state): State<AppState>) -> Response {
    render_html(ScriptTemplate {
        site_title: state.cms.config.site_title.clone(),
        core_18: core_18(),
        lom_9: lom_9(),
        lolsum_10: lolsum_10(),
        cheitap_9: cheitap_9(),
        special_marks_3: special_marks_3(),
        numerals_11: numerals_11(),
        cheishing_thiba: cheishing_thiba(),
        khutam_5: khutam_5(),
        khutam_signs: khutam_signs(),
        vowels_7: independent_vowels_7(),
        extensions: extensions_block(),
    })
}

pub async fn api_transliterate(
    Json(payload): Json<TransliteratePayload>,
) -> Json<TransliterateResponse> {
    let trimmed = payload.text.chars().take(12_000).collect::<String>();
    let meetei = translate_to_meetei_unicode(&trimmed);
    let pukok = convert_unicode_to_pukok(&meetei);
    Json(TransliterateResponse { meetei, pukok })
}

pub async fn support_page(State(state): State<AppState>) -> Response {
    let upi_id = state.cms.config.upi_id.clone().unwrap_or_default();
    let upi_pay_url = if upi_id.is_empty() {
        String::new()
    } else {
        format!(
            "upi://pay?pa={}&pn={}&tn={}&cu=INR",
            percent_encode_query(&upi_id),
            percent_encode_query(&state.cms.config.upi_name),
            percent_encode_query(&state.cms.config.upi_note),
        )
    };

    render_html(SupportTemplate {
        site_title: state.cms.config.site_title.clone(),
        site_description: state.cms.config.site_description.clone(),
        upi_pay_url,
    })
}

/// Dedicated landing home page showcasing SLLK features and curated previews of
/// articles, PDF books, and sacred Puya manuscripts without mixing the full catalog.
pub async fn home(State(state): State<AppState>) -> Response {
    let snap = state.cms.snapshot();

    let featured_post = snap
        .posts
        .iter()
        .find(|p| p.featured)
        .or_else(|| snap.posts.first())
        .cloned();

    let featured_id = featured_post
        .as_ref()
        .map(|p| p.id.as_str())
        .unwrap_or("");

    let preview_posts: Vec<BlogPost> = snap
        .posts
        .iter()
        .filter(|p| p.id != featured_id)
        .take(3)
        .cloned()
        .collect();

    let is_puya = |d: &PdfDocument| -> bool {
        d.category.to_ascii_lowercase().contains("puya")
            || d.tags
                .iter()
                .any(|t| t.to_ascii_lowercase().contains("puya"))
    };

    let puya_count = snap.library.iter().filter(|d| is_puya(d)).count();

    let preview_manuscripts: Vec<PdfDocument> = snap
        .library
        .iter()
        .filter(|d| is_puya(d))
        .take(2)
        .cloned()
        .collect();

    let preview_pdfs: Vec<PdfDocument> = snap
        .library
        .iter()
        .filter(|d| !is_puya(d))
        .take(2)
        .cloned()
        .collect();

    let preview_pdfs = if preview_pdfs.is_empty() {
        snap.library.iter().skip(2).take(2).cloned().collect()
    } else {
        preview_pdfs
    };

    let live = state.analytics.public_stats();
    render_html(HomeTemplate {
        site_title: state.cms.config.site_title.clone(),
        site_description: state.cms.config.site_description.clone(),
        featured_post,
        preview_posts,
        preview_pdfs,
        preview_manuscripts,
        total_posts: snap.posts.len(),
        total_pdfs: snap.library.len(),
        puya_count,
        live_online: live.online,
        live_total_views: live.total_views,
    })
}

struct LiveSseState {
    initial: Option<PublicVisitorStats>,
    rx: broadcast::Receiver<PublicVisitorStats>,
    _guard: LiveReaderGuard,
}

/// Real-time Server-Sent Events stream (`GET /api/visitors/stream`) broadcasting
/// aggregate active reader count & total reads with zero third-party services.
pub async fn visitors_stream(
    State(state): State<AppState>,
    headers: HeaderMap,
    ConnectInfo(addr): ConnectInfo<SocketAddr>,
) -> Response {
    let ip = extract_ip_from_parts(&headers, Some(addr));
    let ua = headers
        .get(USER_AGENT)
        .and_then(|v| v.to_str().ok())
        .unwrap_or("");

    let Some((initial_stats, rx, guard)) = state.analytics.enter_live_reader(&ip, ua).await else {
        return (
            StatusCode::TOO_MANY_REQUESTS,
            "Live reader stream limit reached.",
        )
            .into_response();
    };

    let sse_state = LiveSseState {
        initial: Some(initial_stats),
        rx,
        _guard: guard,
    };

    let event_stream = stream::unfold(sse_state, |mut st| async move {
        if let Some(first) = st.initial.take() {
            let payload = serde_json::to_string(&first).unwrap_or_else(|_| "{}".to_string());
            let event = Event::default().event("visitors").data(payload);
            return Some((Ok::<Event, Infallible>(event), st));
        }

        loop {
            match st.rx.recv().await {
                Ok(next_stats) => {
                    let payload =
                        serde_json::to_string(&next_stats).unwrap_or_else(|_| "{}".to_string());
                    let event = Event::default().event("visitors").data(payload);
                    return Some((Ok::<Event, Infallible>(event), st));
                }
                Err(broadcast::error::RecvError::Lagged(_)) => continue,
                Err(broadcast::error::RecvError::Closed) => return None,
            }
        }
    });

    Sse::new(event_stream)
        .keep_alive(KeepAlive::default())
        .into_response()
}

/// Dedicated Articles catalog page (`/articles`) with search, categories, and pagination.
pub async fn articles_index(
    State(state): State<AppState>,
    Query(filter): Query<FilterQuery>,
) -> Response {
    let snap = state.cms.snapshot();
    let q = filter.q.trim().to_string();
    let q_lower = q.to_lowercase();
    let active_category = filter.category.trim().to_string();

    let filtered_posts: Vec<BlogPost> = snap
        .posts
        .iter()
        .filter(|p| {
            let cat_ok = active_category.is_empty()
                || p.category.eq_ignore_ascii_case(&active_category);
            let q_ok = q_lower.is_empty()
                || p.title.to_lowercase().contains(&q_lower)
                || p.summary.to_lowercase().contains(&q_lower)
                || p.author.to_lowercase().contains(&q_lower);
            cat_ok && q_ok
        })
        .cloned()
        .collect();

    let (paged_posts, pagination) = paginate_items(
        &filtered_posts,
        filter.page.unwrap_or(1),
        PAGE_SIZE,
        "/articles",
        &active_category,
        &q,
    );

    render_html(ArticlesTemplate {
        site_title: state.cms.config.site_title.clone(),
        site_description: state.cms.config.site_description.clone(),
        posts: paged_posts,
        categories: build_category_links(&snap.post_categories),
        active_category,
        query: q,
        pagination,
        total_posts: snap.posts.len(),
    })
}

pub async fn article_detail(
    State(state): State<AppState>,
    Path(id): Path<String>,
    Query(sq): Query<ScriptQuery>,
) -> Response {
    let snap = state.cms.snapshot();
    let Some(post) = snap.posts.iter().find(|p| p.id == id).cloned() else {
        return (StatusCode::NOT_FOUND, "Article not found").into_response();
    };

    let script = ScriptMode::from_param(&sq.script);

    let content_html = match state.cms.get_article_html(&post, script).await {
        Ok(html) => html,
        Err(err) => {
            warn!("Error loading article {}: {err}", post.id);
            format!(
                "<p class=\"error-banner\">Unable to load article content from GitHub right now ({err}).</p>"
            )
        }
    };

    let display_title_text = if script == ScriptMode::Original {
        post.display_title()
    } else {
        translate_plain(&post.display_title(), script)
    };
    let display_summary_text = if script == ScriptMode::Original {
        post.summary.clone()
    } else {
        translate_plain(&post.summary, script)
    };

    let related_posts: Vec<BlogPost> = snap
        .posts
        .iter()
        .filter(|p| p.id != post.id && p.category == post.category)
        .take(3)
        .cloned()
        .collect();

    let encoded_category = percent_encode_query(&post.category);
    render_html(ArticleTemplate {
        site_title: state.cms.config.site_title.clone(),
        post,
        encoded_category,
        script_mode: script.as_str().to_string(),
        display_title_text,
        display_summary_text,
        content_html,
        related_posts,
    })
}

pub async fn library_index(
    State(state): State<AppState>,
    Query(filter): Query<FilterQuery>,
) -> Response {
    let snap = state.cms.snapshot();
    let q = filter.q.trim().to_string();
    let q_lower = q.to_lowercase();
    let active_category = filter.category.trim().to_string();

    let documents: Vec<PdfDocument> = snap
        .library
        .iter()
        .filter(|d| {
            let cat_ok = active_category.is_empty()
                || d.category.eq_ignore_ascii_case(&active_category);
            let q_ok = q_lower.is_empty()
                || d.title.to_lowercase().contains(&q_lower)
                || d.description.to_lowercase().contains(&q_lower)
                || d.author.to_lowercase().contains(&q_lower)
                || d.tags.iter().any(|t| t.to_lowercase().contains(&q_lower));
            cat_ok && q_ok
        })
        .cloned()
        .collect();

    let (paged_docs, pagination) = paginate_items(
        &documents,
        filter.page.unwrap_or(1),
        PAGE_SIZE,
        "/library",
        &active_category,
        &q,
    );

    render_html(LibraryTemplate {
        site_title: state.cms.config.site_title.clone(),
        site_description: state.cms.config.site_description.clone(),
        documents: paged_docs,
        categories: build_category_links(&snap.library_categories),
        active_category,
        query: q,
        pagination,
        total_pdfs: snap.library.len(),
    })
}

pub async fn library_viewer(
    State(state): State<AppState>,
    Path(id): Path<String>,
) -> Response {
    let snap = state.cms.snapshot();
    let Some(doc) = snap.library.iter().find(|d| d.id == id).cloned() else {
        return (StatusCode::NOT_FOUND, "Manuscript not found").into_response();
    };

    let stream_url = format!("/library/{}/pdf", doc.id);
    let gdrive_id = extract_gdrive_id(&doc.pdf_url);
    let is_gdrive = gdrive_id.is_some();
    let gdrive_preview_url = gdrive_id
        .map(|gid| format!("https://drive.google.com/file/d/{gid}/preview"))
        .unwrap_or_default();

    render_html(PdfViewerTemplate {
        site_title: state.cms.config.site_title.clone(),
        doc,
        stream_url,
        is_gdrive,
        gdrive_preview_url,
    })
}

/// Streams the PDF from upstream (GitHub, Archive.org, or Google Drive) with Range support
/// so browser PDF.js viewers never hit CORS issues and large files stream page-by-page.
pub async fn library_pdf_stream(
    State(state): State<AppState>,
    Path(id): Path<String>,
    req_headers: HeaderMap,
) -> Response {
    let snap = state.cms.snapshot();
    let Some(doc) = snap.library.iter().find(|d| d.id == id).cloned() else {
        return (StatusCode::NOT_FOUND, "PDF not found").into_response();
    };

    if doc.pdf_url.is_empty() {
        return (StatusCode::NOT_FOUND, "PDF URL missing").into_response();
    }

    if !is_allowed_pdf_url(&doc.pdf_url) {
        warn!("Blocked non-allowlisted PDF upstream URL for {}", doc.id);
        return (StatusCode::FORBIDDEN, "Untrusted PDF upstream host").into_response();
    }

    let mut req = state
        .pdf_http
        .get(&doc.pdf_url)
        .header("User-Agent", "sllk-rust-client/0.1");

    if let Some(range) = req_headers.get(RANGE) {
        req = req.header(RANGE, range.clone());
    }

    let upstream = match req.send().await {
        Ok(r) => r,
        Err(err) => {
            warn!("PDF proxy upstream request failed for {}: {err}", doc.id);
            return (StatusCode::BAD_GATEWAY, "Failed to reach PDF upstream").into_response();
        }
    };

    let status = StatusCode::from_u16(upstream.status().as_u16())
        .unwrap_or(StatusCode::BAD_GATEWAY);
    if !upstream.status().is_success() {
        return (status, "Upstream PDF unavailable").into_response();
    }

    let mut builder = Response::builder().status(status);
    let headers = builder.headers_mut().expect("response headers");

    headers.insert(CONTENT_TYPE, HeaderValue::from_static("application/pdf"));
    headers.insert(
        CACHE_CONTROL,
        HeaderValue::from_static("public, max-age=3600"),
    );

    let safe_filename = doc
        .file_name
        .chars()
        .filter(|c| c.is_ascii_alphanumeric() || *c == '-' || *c == '_' || *c == '.')
        .collect::<String>();
    let filename = if safe_filename.is_empty() {
        format!("{}.pdf", doc.id)
    } else {
        safe_filename
    };
    if let Ok(cd) = HeaderValue::from_str(&format!("inline; filename=\"{filename}\"")) {
        headers.insert(CONTENT_DISPOSITION, cd);
    }

    for key in [CONTENT_LENGTH, CONTENT_RANGE, ACCEPT_RANGES] {
        if let Some(val) = upstream.headers().get(&key) {
            headers.insert(key, val.clone());
        }
    }

    let body = Body::from_stream(upstream.bytes_stream());
    builder
        .body(body)
        .unwrap_or_else(|_| (StatusCode::INTERNAL_SERVER_ERROR, "Stream error").into_response())
}

/// Optional webhook receiver: configure in GitHub Repo Settings -> Webhooks (`application/json`)
/// to reflect new articles & PDFs in under 1 second without touching any code in `blog-cms`.
pub async fn github_webhook(
    State(state): State<AppState>,
    headers: HeaderMap,
    body: Bytes,
) -> Response {
    if let Some(secret) = &state.cms.config.webhook_secret {
        let Some(sig_header) = headers
            .get("x-hub-signature-256")
            .and_then(|v| v.to_str().ok())
        else {
            return (StatusCode::UNAUTHORIZED, "Missing X-Hub-Signature-256").into_response();
        };

        let Some(hex_sig) = sig_header.strip_prefix("sha256=") else {
            return (StatusCode::UNAUTHORIZED, "Invalid signature format").into_response();
        };

        let Ok(expected) = hex::decode(hex_sig) else {
            return (StatusCode::UNAUTHORIZED, "Malformed hex signature").into_response();
        };

        let Ok(mut mac) = HmacSha256::new_from_slice(secret.as_bytes()) else {
            return (StatusCode::INTERNAL_SERVER_ERROR, "Invalid HMAC config").into_response();
        };
        mac.update(&body);
        if mac.verify_slice(&expected).is_err() {
            return (StatusCode::UNAUTHORIZED, "Signature mismatch").into_response();
        }
    }

    info!("Received GitHub webhook, triggering immediate CMS refresh");
    match state.cms.sync_now(true).await {
        Ok(changed) => (
            StatusCode::OK,
            Json(serde_json::json!({ "ok": true, "updated": changed })),
        )
            .into_response(),
        Err(err) => (
            StatusCode::INTERNAL_SERVER_ERROR,
            Json(serde_json::json!({ "ok": false, "error": err })),
        )
            .into_response(),
    }
}

pub async fn health(State(state): State<AppState>) -> Json<HealthResponse> {
    let snap = state.cms.snapshot();
    Json(HealthResponse {
        status: "ok",
        repo: state.cms.config.github_repo.clone(),
        branch: state.cms.config.github_branch.clone(),
        posts_count: snap.posts.len(),
        library_count: snap.library.len(),
        last_synced_unix: snap.last_synced_unix,
    })
}

fn paginate_items<T: Clone>(
    items: &[T],
    requested_page: usize,
    page_size: usize,
    base_path: &str,
    category: &str,
    query: &str,
) -> (Vec<T>, Pagination) {
    let total_items = items.len();
    let total_pages = total_items.div_ceil(page_size).max(1);
    let current_page = requested_page.clamp(1, total_pages);
    let start = (current_page - 1) * page_size;
    let end = (start + page_size).min(total_items);
    let page_items = if start < total_items {
        items[start..end].to_vec()
    } else {
        Vec::new()
    };

    let has_prev = current_page > 1;
    let has_next = current_page < total_pages;
    let prev_url = if has_prev {
        build_page_url(base_path, category, query, current_page - 1)
    } else {
        String::new()
    };
    let next_url = if has_next {
        build_page_url(base_path, category, query, current_page + 1)
    } else {
        String::new()
    };

    let pages = (1..=total_pages)
        .map(|num| PageLink {
            number: num,
            url: build_page_url(base_path, category, query, num),
            is_current: num == current_page,
        })
        .collect();

    (
        page_items,
        Pagination {
            current_page,
            total_pages,
            total_items,
            has_prev,
            has_next,
            prev_url,
            next_url,
            pages,
        },
    )
}

fn build_page_url(base_path: &str, category: &str, query: &str, page: usize) -> String {
    let mut params = Vec::new();
    if !category.is_empty() {
        params.push(format!("category={}", percent_encode_query(category)));
    }
    if !query.is_empty() {
        params.push(format!("q={}", percent_encode_query(query)));
    }
    if page > 1 {
        params.push(format!("page={page}"));
    }
    if params.is_empty() {
        base_path.to_string()
    } else {
        format!("{base_path}?{}", params.join("&"))
    }
}

fn build_category_links(categories: &[String]) -> Vec<CategoryLink> {
    categories
        .iter()
        .map(|name| CategoryLink {
            name: name.clone(),
            encoded: percent_encode_query(name),
        })
        .collect()
}

fn percent_encode_query(input: &str) -> String {
    let mut out = String::with_capacity(input.len());
    for byte in input.bytes() {
        match byte {
            b'A'..=b'Z' | b'a'..=b'z' | b'0'..=b'9' | b'-' | b'_' | b'.' | b'~' => {
                out.push(byte as char);
            }
            b' ' => out.push_str("%20"),
            _ => out.push_str(&format!("%{byte:02X}")),
        }
    }
    out
}

fn extract_gdrive_id(url: &str) -> Option<&str> {
    if !url.contains("drive.google.com") {
        return None;
    }
    if let Some(after_id) = url.split("id=").nth(1) {
        let id = after_id.split('&').next().unwrap_or("").trim();
        if !id.is_empty() {
            return Some(id);
        }
    }
    if let Some(after_d) = url.split("/file/d/").nth(1) {
        let id = after_d.split('/').next().unwrap_or("").trim();
        if !id.is_empty() {
            return Some(id);
        }
    }
    None
}
