mod analytics;
mod cms;
mod config;
mod markdown;
mod meetei;
mod meetei_ref;
mod models;
mod routes;
mod security;

use std::net::SocketAddr;

use axum::extract::DefaultBodyLimit;
use axum::middleware;
use axum::routing::{get, post};
use axum::Router;
use tower_http::compression::CompressionLayer;
use tower_http::trace::TraceLayer;
use tracing::{info, warn};
use tracing_subscriber::EnvFilter;

use crate::analytics::{analytics_middleware, AnalyticsStore};
use crate::cms::CmsStore;
use crate::config::AppConfig;
use crate::routes::AppState;
use crate::security::{rate_limit_middleware, security_headers_middleware, RateLimiter};

#[tokio::main]
async fn main() {
    tracing_subscriber::fmt()
        .with_env_filter(
            EnvFilter::try_from_default_env().unwrap_or_else(|_| EnvFilter::new("info")),
        )
        .init();

    let config = AppConfig::from_env();
    let addr: SocketAddr = format!("{}:{}", config.host, config.port)
        .parse()
        .expect("invalid HOST:PORT");

    let cms = CmsStore::new(config.clone());
    let analytics = AnalyticsStore::load_or_new(&config.analytics_file);
    analytics.spawn_flusher();

    info!(
        "Performing initial sync from GitHub repo {}/{}",
        config.github_repo, config.github_branch
    );
    if let Err(err) = cms.sync_now(true).await {
        warn!("Initial sync failed (will retry in background): {err}");
    }

    cms.spawn_background_sync();

    let limiter = RateLimiter::new();
    let state = AppState::new(cms, analytics.clone());

    let app = Router::new()
        .route("/", get(routes::home))
        .route("/articles", get(routes::articles_index))
        .route("/articles/:id", get(routes::article_detail))
        .route("/library", get(routes::library_index))
        .route("/library/:id", get(routes::library_viewer))
        .route("/library/:id/pdf", get(routes::library_pdf_stream))
        .route("/script", get(routes::script_studio))
        .route("/support", get(routes::support_page))
        .route("/stats", get(routes::stats_page))
        .route("/api/visitors/stream", get(routes::visitors_stream))
        .route(
            "/api/transliterate",
            post(routes::api_transliterate).layer(DefaultBodyLimit::max(32 * 1024)),
        )
        .route(
            "/consent",
            post(routes::consent_cookie).layer(DefaultBodyLimit::max(4096)),
        )
        .route("/assets/donation-qr.png", get(routes::donation_qr_png))
        .route("/assets/community-qr.png", get(routes::community_qr_png))
        .route("/assets/og-thumbnail.png", get(routes::og_thumbnail_png))
        .route("/assets/og-support-community.png", get(routes::og_support_community_png))
        .route("/assets/og-support-developer.png", get(routes::og_support_developer_png))
        .route("/assets/kanglasha.svg", get(routes::kanglasha_svg))
        .route("/assets/kanglasha-mark.svg", get(routes::kanglasha_mark_svg))
        .route("/assets/meetei-cosmos.svg", get(routes::meetei_cosmos_svg))
        .route("/assets/sllk-banner.svg", get(routes::sllk_banner_svg))
        .route("/favicon.svg", get(routes::favicon_svg))
        .route("/favicon.ico", get(routes::favicon_ico))
        .route("/apple-touch-icon.png", get(routes::apple_touch_icon_png))
        .route("/robots.txt", get(routes::robots_txt))
        .route("/sitemap.xml", get(routes::sitemap_xml))
        .route("/fonts/PukokEeyek.otf", get(routes::font_pukok))
        .route(
            "/fonts/NotoSansMeeteiMayek-Regular.ttf",
            get(routes::font_meetei),
        )
        .route(
            "/webhook/github",
            post(routes::github_webhook).layer(DefaultBodyLimit::max(256 * 1024)),
        )
        .route("/health", get(routes::health))
        .route("/styles.css", get(routes::styles_css))
        .route("/reader.js", get(routes::reader_js))
        .route("/script_studio.js", get(routes::script_studio_js))
        .layer(middleware::from_fn_with_state(
            analytics,
            analytics_middleware,
        ))
        .layer(middleware::from_fn_with_state(
            limiter,
            rate_limit_middleware,
        ))
        .layer(middleware::from_fn(security_headers_middleware))
        .layer(CompressionLayer::new())
        .layer(TraceLayer::new_for_http())
        .with_state(state);

    info!("SLLK Rust client listening on http://{addr}");
    let listener = tokio::net::TcpListener::bind(addr)
        .await
        .expect("failed to bind TCP listener");
    axum::serve(
        listener,
        app.into_make_service_with_connect_info::<SocketAddr>(),
    )
    .await
    .expect("server exited unexpectedly");
}
