# SLLK Web Client (`sllk.org`)

The web platform for **SLLK: Cultural Reader & Digital Archive**, built with **Rust (Axum + Askama + Tokio)** to deliver fast, server-side rendered access to Manipuri literature, historical manuscripts (*Puyas*), and Meetei Mayek resources.

## Architecture Overview
- **Git-Backed Content Sync:** Automatically stays in sync with the `Arnold-cd/blog-cms` content repository without requiring a separate database server.
- **Server-Side Rendered (SSR):** Lightweight Rust backend delivering fast HTML responses, clean SEO metadata, and global edge caching via Cloudflare.

## Key Features
- **Cultural Literature & Essays:** Distraction-free reading with dark/light/system themes and embedded media support.
- **Digital Manuscript Library:** Browse digitized historical texts and read documents directly in the browser.
- **Meetei Mayek (`ꯃꯤꯇꯩ ꯃꯌꯦꯛ`) Script Studio:** Native Unicode typography and dual-script (Meetei Mayek / Latin) transliteration tools.
- **Privacy-First Design:** Strict security headers and privacy-respecting aggregate analytics with zero raw IP storage.

## Links
- **Website:** https://sllk.org
- **Content & Mobile Repository:** `Arnold-cd/blog-cms`
