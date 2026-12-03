use serde::{Deserialize, Serialize};

/// Matches an entry in `posts.json` from the `blog-cms` repository.
#[derive(Clone, Debug, Deserialize, Serialize)]
pub struct BlogPost {
    pub id: String,
    pub title: String,
    #[serde(default)]
    pub summary: String,
    #[serde(default)]
    pub date: String,
    #[serde(default)]
    pub author: String,
    #[serde(default = "default_category")]
    pub category: String,
    #[serde(default)]
    pub thumbnail_url: String,
    #[serde(default)]
    pub content_url: String,
    #[serde(default = "default_reading_time")]
    pub reading_time_min: u32,
    #[serde(default = "default_language")]
    pub language: String,
    #[serde(default)]
    pub featured: bool,
}

/// Matches an entry in `library.json` from the `blog-cms` repository.
#[derive(Clone, Debug, Deserialize, Serialize)]
pub struct PdfDocument {
    pub id: String,
    pub title: String,
    #[serde(default)]
    pub description: String,
    #[serde(default)]
    pub author: String,
    #[serde(default = "default_category")]
    pub category: String,
    #[serde(default = "default_language")]
    pub language: String,
    #[serde(default)]
    pub published_date: String,
    #[serde(default)]
    pub file_name: String,
    #[serde(default)]
    pub pdf_url: String,
    #[serde(default)]
    pub cover_url: String,
    #[serde(default)]
    pub page_count: u32,
    #[serde(default)]
    pub file_size_bytes: u64,
    #[serde(default)]
    pub file_size_formatted: String,
    #[serde(default)]
    pub featured: bool,
    #[serde(default)]
    pub tags: Vec<String>,
    #[serde(default)]
    pub source_type: Option<String>,
}

fn default_category() -> String {
    "General".to_string()
}

fn default_reading_time() -> u32 {
    1
}

fn default_language() -> String {
    "en".to_string()
}

/// Normalizes repository asset URLs that may contain `/./` segments.
pub fn normalize_cms_url(raw: &str) -> String {
    let mut cleaned = raw.trim().to_string();
    while cleaned.contains("/./") {
        cleaned = cleaned.replace("/./", "/");
    }
    cleaned
}

/// Collapses repeated spaces and converts shouting ALL-CAPS titles into clean editorial
/// Title Case while preserving mixed-case titles, Meetei Mayek text, acronyms, and Roman numerals.
pub fn format_display_title(raw: &str) -> String {
    let collapsed: String = raw.split_whitespace().collect::<Vec<_>>().join(" ");
    let mut ascii_letters = 0usize;
    let mut has_ascii_lower = false;

    for ch in collapsed.chars() {
        if ch.is_ascii_alphabetic() {
            ascii_letters += 1;
            if ch.is_ascii_lowercase() {
                has_ascii_lower = true;
                break;
            }
        }
    }

    if ascii_letters < 2 || has_ascii_lower {
        return collapsed;
    }

    let words: Vec<&str> = collapsed.split(' ').collect();
    let last_idx = words.len().saturating_sub(1);

    words
        .into_iter()
        .enumerate()
        .map(|(idx, word)| format_title_word(word, idx == 0, idx == last_idx))
        .collect::<Vec<_>>()
        .join(" ")
}

fn format_title_word(word: &str, is_first: bool, is_last: bool) -> String {
    if word.contains('-') && word.len() > 1 {
        return word
            .split('-')
            .enumerate()
            .map(|(i, part)| format_title_word(part, is_first && i == 0, is_last))
            .collect::<Vec<_>>()
            .join("-");
    }

    let trimmed = word.trim_matches(|c: char| !c.is_ascii_alphanumeric());
    if is_preserved_uppercase(trimmed) {
        return word.to_string();
    }

    let lower = word.to_lowercase();
    let lower_trimmed = trimmed.to_lowercase();
    const MINOR_WORDS: &[&str] = &["of", "the", "and", "in", "on", "at", "to", "for", "by", "a", "an", "or"];

    if !is_first && !is_last && MINOR_WORDS.contains(&lower_trimmed.as_str()) {
        return lower;
    }

    let mut out = String::with_capacity(lower.len());
    let mut capitalized = false;
    for ch in lower.chars() {
        if !capitalized && ch.is_alphabetic() {
            for up in ch.to_uppercase() {
                out.push(up);
            }
            capitalized = true;
        } else {
            out.push(ch);
        }
    }
    out
}

fn is_preserved_uppercase(token: &str) -> bool {
    matches!(
        token,
        "SLLK" | "PDF" | "CMS" | "AI" | "I" | "II" | "III" | "IV" | "VI" | "VII" | "VIII" | "IX" | "X" | "XI" | "XII"
    )
}

impl BlogPost {
    pub fn normalized(mut self) -> Self {
        self.thumbnail_url = normalize_cms_url(&self.thumbnail_url);
        self.content_url = normalize_cms_url(&self.content_url);
        self
    }

    pub fn display_title(&self) -> String {
        format_display_title(&self.title)
    }

    pub fn language_label(&self) -> &'static str {
        match self.language.as_str() {
            "mni" => "Meetei",
            "en" => "English",
            _ => "Multilingual",
        }
    }
}

impl PdfDocument {
    pub fn normalized(mut self) -> Self {
        self.pdf_url = normalize_cms_url(&self.pdf_url);
        self.cover_url = normalize_cms_url(&self.cover_url);
        self
    }

    pub fn display_title(&self) -> String {
        format_display_title(&self.title)
    }

    pub fn language_label(&self) -> &'static str {
        match self.language.as_str() {
            "mni" => "Meetei",
            "en" => "English",
            _ => "Multilingual",
        }
    }

    pub fn source_badge(&self) -> &'static str {
        match self.source_type.as_deref() {
            Some("gdrive") => "Google Drive",
            Some("archive") => "Internet Archive",
            Some("local") => "GitHub Archive",
            _ => "Cloud PDF",
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn normalizes_shouting_titles_without_touching_mixed_case() {
        assert_eq!(
            format_display_title("PUYA GI WAHANTHOK"),
            "Puya Gi Wahanthok"
        );
        assert_eq!(
            format_display_title("A SHORT HISTORY OF KANGLEIPAK (MANIPUR)  PART - II"),
            "A Short History of Kangleipak (Manipur) Part - II"
        );
        assert_eq!(
            format_display_title("The Puya – Wakoklon And Modern Science"),
            "The Puya – Wakoklon And Modern Science"
        );
        assert_eq!(
            format_display_title("ꯈꯨ꯬ꯂꯨ꯬ꯝꯄꯥ  Khulumpa"),
            "ꯈꯨ꯬ꯂꯨ꯬ꯝꯄꯥ Khulumpa"
        );
    }
}
