use std::collections::HashMap;
use std::env;
use std::fs;

/// Runtime configuration loaded from environment variables with sensible defaults
/// pointing to the existing `Arnold-cd/blog-cms` repository.
#[derive(Clone, Debug)]
pub struct AppConfig {
    pub host: String,
    pub port: u16,
    pub github_repo: String,
    pub github_branch: String,
    pub github_token: Option<String>,
    pub webhook_secret: Option<String>,
    pub sync_interval_secs: u64,
    pub site_title: String,
    pub site_description: String,
    pub site_url: String,
    pub upi_id: Option<String>,
    pub upi_name: String,
    pub upi_note: String,
    pub community_upi_id: Option<String>,
    pub community_upi_name: String,
    pub community_upi_note: String,
    pub admin_stats_token: Option<String>,
    pub analytics_file: String,
}

impl AppConfig {
    pub fn from_env() -> Self {
        let dotenv = load_dotenv(".env");
        let get_var = |key: &str| -> Option<String> {
            env::var(key)
                .ok()
                .or_else(|| dotenv.get(key).cloned())
                .map(|v| v.trim().to_string())
                .filter(|v| !v.is_empty())
        };

        let host = get_var("HOST").unwrap_or_else(|| "0.0.0.0".to_string());
        let port = get_var("PORT")
            .and_then(|v| v.parse::<u16>().ok())
            .unwrap_or(3000);
        let github_repo =
            get_var("CMS_GITHUB_REPO").unwrap_or_else(|| "Arnold-cd/blog-cms".to_string());
        let github_branch =
            get_var("CMS_GITHUB_BRANCH").unwrap_or_else(|| "main".to_string());
        let github_token = get_var("CMS_GITHUB_TOKEN");
        let webhook_secret = get_var("CMS_WEBHOOK_SECRET");
        let sync_interval_secs = get_var("CMS_SYNC_INTERVAL_SECS")
            .and_then(|v| v.parse::<u64>().ok())
            .filter(|&s| s >= 10)
            .unwrap_or(120);
        let site_title = get_var("SITE_TITLE")
            .unwrap_or_else(|| "SLLK — Cultural Reader & Digital Archive".to_string());
        let site_description = get_var("SITE_DESCRIPTION").unwrap_or_else(|| {
            "Indigenous literature, historical chronicles (Puyas), philosophical articles, and digitized manuscripts."
                .to_string()
        });
        let site_url = get_var("SITE_URL")
            .unwrap_or_else(|| "https://sllk.org".to_string())
            .trim_end_matches('/')
            .to_string();
        let upi_id = get_var("DEVELOPER_UPI_ID").or_else(|| get_var("SUPPORT_UPI_ID"));
        let upi_name =
            get_var("SUPPORT_UPI_NAME").unwrap_or_else(|| "SLLK Cultural Archive".to_string());
        let upi_note = get_var("SUPPORT_UPI_NOTE").unwrap_or_else(|| "Support SLLK".to_string());
        let community_upi_id = get_var("COMMUNITY_UPI_ID");
        let community_upi_name =
            get_var("COMMUNITY_UPI_NAME").unwrap_or_else(|| "SLLK Community Fund".to_string());
        let community_upi_note =
            get_var("COMMUNITY_UPI_NOTE").unwrap_or_else(|| "SLLK Community Support".to_string());
        let admin_stats_token = get_var("ADMIN_STATS_TOKEN");
        let analytics_file =
            get_var("ANALYTICS_FILE").unwrap_or_else(|| "data/analytics.json".to_string());

        Self {
            host,
            port,
            github_repo,
            github_branch,
            github_token,
            webhook_secret,
            sync_interval_secs,
            site_title,
            site_description,
            site_url,
            upi_id,
            upi_name,
            upi_note,
            community_upi_id,
            community_upi_name,
            community_upi_note,
            admin_stats_token,
            analytics_file,
        }
    }

    pub fn raw_base_url(&self) -> String {
        format!(
            "https://raw.githubusercontent.com/{}/{}",
            self.github_repo.trim_matches('/'),
            self.github_branch.trim_matches('/')
        )
    }

    pub fn contents_api_url(&self, path: &str) -> String {
        let clean_path = path.trim_start_matches('/');
        format!(
            "https://api.github.com/repos/{}/contents/{}?ref={}",
            self.github_repo.trim_matches('/'),
            clean_path,
            self.github_branch.trim_matches('/')
        )
    }
}

fn load_dotenv(path: &str) -> HashMap<String, String> {
    let mut map = HashMap::new();
    let Ok(contents) = fs::read_to_string(path) else {
        return map;
    };
    for raw_line in contents.lines() {
        let line = raw_line.trim();
        if line.is_empty() || line.starts_with('#') {
            continue;
        }
        if let Some((k, v)) = line.split_once('=') {
            let key = k.trim().to_string();
            let val = v
                .trim()
                .trim_matches('"')
                .trim_matches('\'')
                .to_string();
            if !key.is_empty() {
                map.insert(key, val);
            }
        }
    }
    map
}
