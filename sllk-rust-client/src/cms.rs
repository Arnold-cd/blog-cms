use std::collections::{BTreeSet, HashMap};
use std::sync::Arc;
use std::time::{Duration, SystemTime, UNIX_EPOCH};

use arc_swap::ArcSwap;
use reqwest::header::{HeaderMap, HeaderValue, ACCEPT, AUTHORIZATION, ETAG, IF_NONE_MATCH, USER_AGENT};
use reqwest::{Client, StatusCode};
use tokio::sync::{watch, Mutex, RwLock};
use tracing::{error, info, warn};

use crate::config::AppConfig;
use crate::markdown::render_markdown_with_script;
use crate::meetei::ScriptMode;
use crate::models::{BlogPost, PdfDocument};

#[derive(Clone, Debug, Default)]
pub struct CmsSnapshot {
    pub posts: Vec<BlogPost>,
    pub library: Vec<PdfDocument>,
    pub post_categories: Vec<String>,
    pub library_categories: Vec<String>,
    pub last_synced_unix: u64,
    pub posts_etag: Option<String>,
    pub library_etag: Option<String>,
}

#[derive(Clone, Debug)]
struct CachedMarkdown {
    content_url: String,
    rendered_html: String,
    fetched_unix: u64,
}

type InFlightResult = Option<Result<String, String>>;

#[derive(Clone)]
pub struct CmsStore {
    pub config: AppConfig,
    pub http: Client,
    snapshot: Arc<ArcSwap<CmsSnapshot>>,
    article_cache: Arc<RwLock<HashMap<String, CachedMarkdown>>>,
    article_inflight: Arc<Mutex<HashMap<String, watch::Sender<InFlightResult>>>>,
    sync_lock: Arc<Mutex<()>>,
}

impl CmsStore {
    pub fn new(config: AppConfig) -> Self {
        let http = Client::builder()
            .timeout(Duration::from_secs(30))
            .connect_timeout(Duration::from_secs(10))
            .redirect(reqwest::redirect::Policy::limited(10))
            .build()
            .expect("failed to build reqwest client");

        Self {
            config,
            http,
            snapshot: Arc::new(ArcSwap::from_pointee(CmsSnapshot::default())),
            article_cache: Arc::new(RwLock::new(HashMap::new())),
            article_inflight: Arc::new(Mutex::new(HashMap::new())),
            sync_lock: Arc::new(Mutex::new(())),
        }
    }

    pub fn snapshot(&self) -> Arc<CmsSnapshot> {
        self.snapshot.load_full()
    }

    /// Starts the periodic background sync task that checks GitHub for new posts/PDFs.
    pub fn spawn_background_sync(&self) {
        let store = self.clone();
        let interval_secs = store.config.sync_interval_secs;
        tokio::spawn(async move {
            let mut ticker = tokio::time::interval(Duration::from_secs(interval_secs));
            ticker.set_missed_tick_behavior(tokio::time::MissedTickBehavior::Skip);
            loop {
                ticker.tick().await;
                if let Err(err) = store.sync_now(false).await {
                    warn!("Background CMS sync failed: {err}");
                }
            }
        });
    }

    /// Syncs `posts.json` and `library.json` from GitHub. If `force` is true, bypasses ETag.
    pub async fn sync_now(&self, force: bool) -> Result<bool, String> {
        let _guard = self.sync_lock.lock().await;
        let current = self.snapshot();

        let posts_etag = if force { None } else { current.posts_etag.as_deref() };
        let library_etag = if force { None } else { current.library_etag.as_deref() };

        let (posts_res, library_res) = tokio::join!(
            self.fetch_manifest::<BlogPost>("posts.json", posts_etag),
            self.fetch_manifest::<PdfDocument>("library.json", library_etag),
        );

        let mut changed = false;

        let (posts, new_posts_etag) = match posts_res {
            Ok(Some((items, etag))) => {
                changed = true;
                let normalized: Vec<BlogPost> = items.into_iter().map(BlogPost::normalized).collect();
                (normalized, etag)
            }
            Ok(None) => (current.posts.clone(), current.posts_etag.clone()),
            Err(err) => {
                if current.posts.is_empty() {
                    return Err(err);
                }
                warn!("Failed refreshing posts.json, keeping cached snapshot: {err}");
                (current.posts.clone(), current.posts_etag.clone())
            }
        };

        let (library, new_library_etag) = match library_res {
            Ok(Some((items, etag))) => {
                changed = true;
                let normalized: Vec<PdfDocument> =
                    items.into_iter().map(PdfDocument::normalized).collect();
                (normalized, etag)
            }
            Ok(None) => (current.library.clone(), current.library_etag.clone()),
            Err(err) => {
                if current.library.is_empty() {
                    return Err(err);
                }
                warn!("Failed refreshing library.json, keeping cached snapshot: {err}");
                (current.library.clone(), current.library_etag.clone())
            }
        };

        let post_categories = collect_categories(posts.iter().map(|p| p.category.as_str()));
        let library_categories = collect_categories(library.iter().map(|d| d.category.as_str()));

        let next = CmsSnapshot {
            posts,
            library,
            post_categories,
            library_categories,
            last_synced_unix: now_unix(),
            posts_etag: new_posts_etag,
            library_etag: new_library_etag,
        };

        let posts_count = next.posts.len();
        let library_count = next.library.len();
        self.snapshot.store(Arc::new(next));

        if changed || force {
            self.article_cache.write().await.clear();
            info!(
                "CMS synced: {} posts, {} PDFs (force={})",
                posts_count, library_count, force
            );
        }

        Ok(changed)
    }

    /// Fetches and renders Markdown for an article, caching sanitized HTML in memory
    /// and coalescing concurrent misses (`singleflight`) to prevent GitHub stampedes.
    pub async fn get_article_html(&self, post: &BlogPost, script: ScriptMode) -> Result<String, String> {
        let cache_key = format!("{}:{}", post.id, script.as_str());
        if let Some(hit) = self.read_cached_article(&cache_key, &post.content_url).await {
            return Ok(hit);
        }

        let (tx, mut rx, is_leader) = {
            let mut inflight = self.article_inflight.lock().await;
            if let Some(hit) = self.read_cached_article(&cache_key, &post.content_url).await {
                return Ok(hit);
            }
            if let Some(existing_tx) = inflight.get(&cache_key) {
                (None, Some(existing_tx.subscribe()), false)
            } else {
                let (new_tx, _) = watch::channel(None);
                inflight.insert(cache_key.clone(), new_tx.clone());
                (Some(new_tx), None, true)
            }
        };

        if !is_leader {
            if let Some(mut rx) = rx.take() {
                loop {
                    if let Some(res) = rx.borrow().clone() {
                        return res;
                    }
                    if rx.changed().await.is_err() {
                        break;
                    }
                }
            }
            return self.fetch_and_cache_article(post, &cache_key, script).await;
        }

        let store = self.clone();
        let post_owned = post.clone();
        let key_owned = cache_key.clone();
        let handle = tokio::spawn(async move {
            let res = store.fetch_and_cache_article(&post_owned, &key_owned, script).await;
            {
                let mut inflight = store.article_inflight.lock().await;
                inflight.remove(&key_owned);
            }
            if let Some(sender) = tx {
                let _ = sender.send(Some(res.clone()));
            }
            res
        });

        handle
            .await
            .map_err(|e| format!("Article fetch task failed: {e}"))?
    }

    async fn read_cached_article(&self, cache_key: &str, content_url: &str) -> Option<String> {
        let cache = self.article_cache.read().await;
        let entry = cache.get(cache_key)?;
        if entry.content_url == content_url
            && now_unix().saturating_sub(entry.fetched_unix) < self.config.sync_interval_secs
        {
            Some(entry.rendered_html.clone())
        } else {
            None
        }
    }

    async fn fetch_and_cache_article(
        &self,
        post: &BlogPost,
        cache_key: &str,
        script: ScriptMode,
    ) -> Result<String, String> {
        let target_url = self.resolve_post_fetch_url(post);
        let mut headers = self.github_headers(None);
        headers.insert(ACCEPT, HeaderValue::from_static("text/plain; charset=utf-8"));

        let resp = self
            .http
            .get(&target_url)
            .headers(headers)
            .send()
            .await
            .map_err(|e| format!("Failed fetching markdown from {target_url}: {e}"))?;

        let raw_md = if resp.status().is_success() {
            resp.text()
                .await
                .map_err(|e| format!("Failed reading markdown body: {e}"))?
        } else {
            // Fallback to direct `content_url` if GitHub Contents API fails (e.g., rate limit)
            let fallback = self
                .http
                .get(&post.content_url)
                .header(USER_AGENT, "sllk-rust-client/0.1")
                .send()
                .await
                .map_err(|e| format!("Fallback fetch failed for {}: {e}", post.content_url))?;
            if !fallback.status().is_success() {
                return Err(format!(
                    "Upstream returned {} for article {}",
                    fallback.status(),
                    post.id
                ));
            }
            fallback
                .text()
                .await
                .map_err(|e| format!("Failed reading fallback markdown body: {e}"))?
        };

        let rendered_html = render_markdown_with_script(&raw_md, &self.config.raw_base_url(), script);
        let mut cache = self.article_cache.write().await;
        cache.insert(
            cache_key.to_string(),
            CachedMarkdown {
                content_url: post.content_url.clone(),
                rendered_html: rendered_html.clone(),
                fetched_unix: now_unix(),
            },
        );

        Ok(rendered_html)
    }

    fn resolve_post_fetch_url(&self, post: &BlogPost) -> String {
        if self.config.github_token.is_some() {
            let raw_prefix = format!("{}/", self.config.raw_base_url().trim_end_matches('/'));
            if let Some(rel_path) = post.content_url.strip_prefix(&raw_prefix) {
                return self.config.contents_api_url(rel_path);
            }
        }
        post.content_url.clone()
    }

    async fn fetch_manifest<T: serde::de::DeserializeOwned>(
        &self,
        repo_path: &str,
        etag: Option<&str>,
    ) -> Result<Option<(Vec<T>, Option<String>)>, String> {
        // Only use GitHub Contents API when a token is configured (unauthenticated API is limited to 60 req/hr).
        if self.config.github_token.is_some() {
            let api_url = self.config.contents_api_url(repo_path);
            let headers = self.github_headers(etag);

            match self.http.get(&api_url).headers(headers).send().await {
                Ok(resp) if resp.status() == StatusCode::NOT_MODIFIED => return Ok(None),
                Ok(resp) if resp.status().is_success() => {
                    let new_etag = resp
                        .headers()
                        .get(ETAG)
                        .and_then(|v| v.to_str().ok())
                        .map(ToString::to_string);
                    let items = resp
                        .json::<Vec<T>>()
                        .await
                        .map_err(|e| format!("JSON parse error for {repo_path} via API: {e}"))?;
                    return Ok(Some((items, new_etag)));
                }
                Ok(resp) => {
                    warn!(
                        "GitHub API returned {} for {}, falling back to raw.githubusercontent.com",
                        resp.status(),
                        repo_path
                    );
                }
                Err(err) => {
                    error!("GitHub API request error for {repo_path}: {err}");
                }
            }
        }

        // Direct fetch from raw.githubusercontent.com (no 60 req/hr API cap)
        let raw_url = format!("{}/{}", self.config.raw_base_url(), repo_path);
        let mut raw_headers = HeaderMap::new();
        raw_headers.insert(USER_AGENT, HeaderValue::from_static("sllk-rust-client/0.1"));
        if let Some(tag) = etag {
            if let Ok(hv) = HeaderValue::from_str(tag) {
                raw_headers.insert(IF_NONE_MATCH, hv);
            }
        }

        let resp = self
            .http
            .get(&raw_url)
            .headers(raw_headers)
            .send()
            .await
            .map_err(|e| format!("Raw GitHub fetch failed for {repo_path}: {e}"))?;

        if resp.status() == StatusCode::NOT_MODIFIED {
            return Ok(None);
        }
        if !resp.status().is_success() {
            return Err(format!(
                "Raw GitHub returned {} for {}",
                resp.status(),
                repo_path
            ));
        }

        let new_etag = resp
            .headers()
            .get(ETAG)
            .and_then(|v| v.to_str().ok())
            .map(ToString::to_string);
        let items = resp
            .json::<Vec<T>>()
            .await
            .map_err(|e| format!("JSON parse error for {repo_path} via raw: {e}"))?;

        Ok(Some((items, new_etag)))
    }

    fn github_headers(&self, etag: Option<&str>) -> HeaderMap {
        let mut headers = HeaderMap::new();
        headers.insert(USER_AGENT, HeaderValue::from_static("sllk-rust-client/0.1"));
        headers.insert(
            ACCEPT,
            HeaderValue::from_static("application/vnd.github.raw+json"),
        );
        if let Some(token) = &self.config.github_token {
            if let Ok(hv) = HeaderValue::from_str(&format!("Bearer {token}")) {
                headers.insert(AUTHORIZATION, hv);
            }
        }
        if let Some(tag) = etag {
            if let Ok(hv) = HeaderValue::from_str(tag) {
                headers.insert(IF_NONE_MATCH, hv);
            }
        }
        headers
    }
}

fn collect_categories<'a>(iter: impl Iterator<Item = &'a str>) -> Vec<String> {
    let set: BTreeSet<String> = iter
        .map(str::trim)
        .filter(|s| !s.is_empty())
        .map(ToString::to_string)
        .collect();
    set.into_iter().collect()
}

pub fn now_unix() -> u64 {
    SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .map(|d| d.as_secs())
        .unwrap_or(0)
}
