# SLLK Rust Client Website

A standalone **Rust (Axum + Askama + Tokio)** SSR client website that automatically syncs articles (`posts.json` + `posts/*.md`) and manuscripts (`library.json` + PDFs) from `Arnold-cd/blog-cms` without modifying the GitHub admin pipeline or the live Play Store mobile app.

## Features
- **Zero changes to `blog-cms` or `mobile/`**: Reads directly from the published `posts.json` and `library.json` feeds on GitHub.
- **Automatic Sync**:
  - Background polling every `CMS_SYNC_INTERVAL_SECS` (default `120s`) using `ETag` / `If-None-Match` so unchanged polls are lightweight.
  - Optional instant sync (`< 1s`) via `POST /webhook/github` (add in GitHub Repo Settings → Webhooks, no code changes in `blog-cms` needed).
- **Streaming PDF Proxy (`/library/:id/pdf`)**: Streams Google Drive / Archive.org / GitHub PDFs with HTTP `Range` pass-through so `PDF.js` works without CORS errors even on 100 MB+ manuscripts.
- **Meetei Mayek Support & SEO**: Server-rendered HTML with OpenGraph meta tags, `Noto Sans Meetei Mayek` typography, dark/light theme toggle, and search/category filtering.

## Run Locally
You can move this folder outside `blog-cms` into its own repository anytime:
```bash
mv sllk-rust-client ../sllk-rust-client
cd ../sllk-rust-client
cargo run --release
```
Then open `http://localhost:3000`.

## Run with Docker
```bash
docker build -t sllk-rust-client .
docker run -p 3000:3000 --env-file .env.example sllk-rust-client
```

## Optional Instant GitHub Webhook
1. Set `CMS_WEBHOOK_SECRET=<your-secret>` in the server environment.
2. In `Arnold-cd/blog-cms` on GitHub: **Settings → Webhooks → Add webhook**:
   - Payload URL: `https://your-client-domain.com/webhook/github`
   - Content type: `application/json`
   - Secret: `<your-secret>`
   - Event: Just the `push` event.
