use pulldown_cmark::{html, Options, Parser};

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

    resolve_relative_asset_urls(&safe_html, raw_base_url)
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
}
