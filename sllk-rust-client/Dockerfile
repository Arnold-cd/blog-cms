FROM rust:slim-bookworm AS builder
WORKDIR /app

COPY Cargo.toml Cargo.lock ./
COPY src ./src
COPY templates ./templates
COPY static ./static

RUN cargo build --release --locked

FROM debian:bookworm-slim
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates && rm -rf /var/lib/apt/lists/*
WORKDIR /app

COPY --from=builder /app/target/release/sllk-rust-client /usr/local/bin/sllk-rust-client

ENV HOST=0.0.0.0
ENV PORT=3000
EXPOSE 3000

CMD ["sllk-rust-client"]
