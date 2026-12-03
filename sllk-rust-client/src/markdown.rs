use pulldown_cmark::{html, Options, Parser};
use reqwest::Url;

use crate::meetei::{translate_markdown, ScriptMode};

/// Strips leading YAML frontmatter (`--- ... ---`) from a Markdown post.
pub fn strip_frontmatter(input: &str) -> &str {
    let trimmed = input.trim_start_matches('\u{feff}');
    if let Some(rest) = trimmed.strip_prefix("---\n") {
        if let Some(end_idx) = rest.find("\n---\n") {
            return &rest[end_idx + 5..];
        }
        if let Some(end_idx) = rest.find("\n---\r\n") {
            return &rest[end_idx + 6..];
        }
    } else if let Some(rest) = trimmed.strip_prefix("---\r\n") {
        if let Some(end_idx) = rest.find("\r\n---\r\n") {
            return &rest[end_idx + 7..];
        }
    }
    trimmed
}

/// Converts Markdown to sanitized HTML and resolves relative `images/`, `posts/`, and
/// `library/` asset paths against the GitHub repository's raw base URL.
#[allow(dead_code)]
pub fn render_markdown(raw_md: &str, raw_base_url: &str) -> String {
    render_markdown_with_script(raw_md, raw_base_url, ScriptMode::Original)
}

pub fn render_markdown_with_script(raw_md: &str, raw_base_url: &str, script: ScriptMode) -> String {
    let stripped = strip_frontmatter(raw_md);
    let transformed = translate_markdown(stripped, script);
    let body = transformed.as_str();

    let options = Options::ENABLE_TABLES
        | Options::ENABLE_STRIKETHROUGH
        | Options::ENABLE_TASKLISTS
        | Options::ENABLE_FOOTNOTES;

    let parser = Parser::new_ext(body, options);
    let mut unsafe_html = String::with_capacity(body.len() * 2);
    html::push_html(&mut unsafe_html, parser);

    let mut cleaner = ammonia::Builder::default();
    cleaner.add_tag_attributes("img", &["loading"]);
    let safe_html = cleaner.clean(&unsafe_html).to_string();
    let with_assets = resolve_relative_asset_urls(&safe_html, raw_base_url);

    embed_standalone_youtube_links(&with_assets)
}

fn resolve_relative_asset_urls(html_str: &str, raw_base_url: &str) -> String {
    let base = raw_base_url.trim_end_matches('/');
    let mut out = html_str.to_string();

    for folder in ["images/", "posts/", "library/", "assets/", "fonts/"] {
        let dot_attr_src = format!("src=\"./{folder}");
        let plain_attr_src = format!("src=\"{folder}");
        let abs_attr_src = format!("src=\"{base}/{folder}");
        out = out.replace(&dot_attr_src, &abs_attr_src);
        out = out.replace(&plain_attr_src, &abs_attr_src);

        let dot_attr_href = format!("href=\"./{folder}");
        let plain_attr_href = format!("href=\"{folder}");
        let abs_attr_href = format!("href=\"{base}/{folder}");
        out = out.replace(&dot_attr_href, &abs_attr_href);
        out = out.replace(&plain_attr_href, &abs_attr_href);
    }

    out
}

/// Validates and extracts a strict 11-character YouTube video ID from standard
/// `youtube.com` (`watch?v=`, `/shorts/`, `/live/`, `/embed/`) and `youtu.be/` URLs.
pub fn extract_youtube_id(raw_url: &str) -> Option<(String, Option<u64>)> {
    let parsed = Url::parse(raw_url.trim()).ok()?;
    if parsed.scheme() != "https" && parsed.scheme() != "http" {
        return None;
    }
    let host = parsed.host_str()?.to_ascii_lowercase();
    let segments: Vec<&str> = parsed
        .path_segments()
        .map(|s| s.filter(|seg| !seg.is_empty()).collect())
        .unwrap_or_default();

    let raw_id = if host == "youtu.be" || host == "www.youtu.be" {
        segments.first().copied()?.to_string()
    } else if matches!(
        host.as_str(),
        "youtube.com" | "www.youtube.com" | "m.youtube.com" | "www.youtube-nocookie.com"
    ) {
        if parsed.path() == "/watch" {
            parsed
                .query_pairs()
                .find(|(k, _)| k == "v")
                .map(|(_, v)| v.into_owned())?
        } else if matches!(segments.first().copied(), Some("shorts" | "live" | "embed")) {
            segments.get(1)?.to_string()
        } else {
            return None;
        }
    } else {
        return None;
    };

    if !is_valid_youtube_id(&raw_id) {
        return None;
    }

    let start_secs = parsed
        .query_pairs()
        .find(|(k, _)| k == "t" || k == "start")
        .and_then(|(_, v)| parse_start_seconds(&v));

    Some((raw_id, start_secs))
}

fn is_valid_youtube_id(id: &str) -> bool {
    id.len() == 11
        && id
            .bytes()
            .all(|b| b.is_ascii_alphanumeric() || b == b'-' || b == b'_')
}

fn parse_start_seconds(raw: &str) -> Option<u64> {
    let trimmed = raw.trim().trim_end_matches('s');
    if !trimmed.is_empty() && trimmed.bytes().all(|b| b.is_ascii_digit()) {
        trimmed.parse::<u64>().ok().filter(|&s| s > 0)
    } else {
        None
    }
}

/// Replaces standalone `<p><a href="...youtu...">label</a></p>` blocks emitted by
/// `ammonia` with an interactive 16:9 click-to-play YouTube embed card.
fn embed_standalone_youtube_links(html_str: &str) -> String {
    let mut out = String::with_capacity(html_str.len() + 256);
    let mut cursor = 0usize;

    while let Some(rel_start) = html_str[cursor..].find("<p>") {
        let p_start = cursor + rel_start;
        out.push_str(&html_str[cursor..p_start]);

        let Some(rel_end) = html_str[p_start..].find("</p>") else {
            out.push_str(&html_str[p_start..]);
            return out;
        };
        let p_end = p_start + rel_end + 4;
        let inner = html_str[p_start + 3..p_start + rel_end].trim();

        if let Some(card_html) = try_build_youtube_card(inner) {
            out.push_str(&card_html);
        } else {
            out.push_str(&html_str[p_start..p_end]);
        }

        cursor = p_end;
    }

    out.push_str(&html_str[cursor..]);
    out
}

fn try_build_youtube_card(inner: &str) -> Option<String> {
    if !inner.starts_with("<a ") || !inner.ends_with("</a>") {
        return None;
    }
    let open_close = inner.find('>')?;
    // Ensure there is only this single anchor inside the <p>
    if inner[open_close + 1..inner.len() - 4].contains("</a>") {
        return None;
    }

    let attrs = &inner[3..open_close];
    let label_html = inner[open_close + 1..inner.len() - 4].trim();
    let raw_href = extract_href_attr(attrs)?;
    let href_parsed = raw_href.replace("&amp;", "&");
    let (video_id, start_secs) = extract_youtube_id(&href_parsed)?;

    let start_attr = start_secs
        .map(|s| format!(" data-yt-start=\"{s}\""))
        .unwrap_or_default();
    let caption = if label_html.is_empty() {
        "Watch video"
    } else {
        label_html
    };

    Some(format!(
        "<figure class=\"yt-embed-card\" data-yt-id=\"{video_id}\"{start_attr}>\
           <div class=\"yt-embed-stage\">\
             <img src=\"https://i.ytimg.com/vi/{video_id}/hqdefault.jpg\" alt=\"Video thumbnail\" loading=\"lazy\" decoding=\"async\" />\
             <button type=\"button\" class=\"yt-play-btn\" aria-label=\"Play video\">\
               <svg viewBox=\"0 0 24 24\" width=\"26\" height=\"26\" fill=\"currentColor\" aria-hidden=\"true\"><path d=\"M8 5.14v14l11-7-11-7z\"/></svg>\
               <span>Play Video</span>\
             </button>\
           </div>\
           <figcaption class=\"yt-embed-bar\">\
             <span class=\"yt-embed-label\">{caption}</span>\
             <a href=\"{raw_href}\" class=\"yt-ext-link\" target=\"_blank\" rel=\"noopener noreferrer\">Open on YouTube &nearr;</a>\
           </figcaption>\
         </figure>"
    ))
}

fn extract_href_attr(attrs: &str) -> Option<&str> {
    let idx = attrs.find("href=\"")?;
    let rest = &attrs[idx + 6..];
    let end = rest.find('"')?;
    Some(&rest[..end])
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn strips_frontmatter_and_resolves_relative_image() {
        let md = "---\nid: \"test\"\ntitle: \"Test\"\n---\n\n![alt](images/pic.jpg)\n\nHello **world**.";
        let html = render_markdown(md, "https://raw.githubusercontent.com/Arnold-cd/blog-cms/main");
        assert!(!html.contains("title: \"Test\""));
        assert!(html.contains("https://raw.githubusercontent.com/Arnold-cd/blog-cms/main/images/pic.jpg"));
        assert!(html.contains("<strong>world</strong>"));
    }

    #[test]
    fn embeds_standalone_youtube_links_and_keeps_inline_links_untouched() {
        let md = "[watch now](https://youtu.be/drINjNy-3K0?si=gsqVz2lC2RLt7n8h&t=15)\n\nInline text with [link](https://www.youtube.com/watch?v=dQw4w9WgXcQ) stays inline.";
        let html = render_markdown(md, "https://raw.githubusercontent.com/Arnold-cd/blog-cms/main");
        assert!(html.contains("class=\"yt-embed-card\""));
        assert!(html.contains("data-yt-id=\"drINjNy-3K0\""));
        assert!(html.contains("data-yt-start=\"15\""));
        assert!(html.contains("Inline text with <a href=\"https://www.youtube.com/watch?v=dQw4w9WgXcQ\""));
        assert!(!html.contains("data-yt-id=\"dQw4w9WgXcQ\""));
    }

    #[test]
    fn rejects_invalid_youtube_ids_and_raw_iframes() {
        let md = "<iframe src=\"https://evil.example\"></iframe>\n\n[bad](https://youtu.be/short)";
        let html = render_markdown(md, "https://raw.githubusercontent.com/Arnold-cd/blog-cms/main");
        assert!(!html.contains("<iframe"));
        assert!(!html.contains("yt-embed-card"));
    }
}
