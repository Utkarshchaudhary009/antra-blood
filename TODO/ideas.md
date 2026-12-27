# Ideas (not planned)

Ideas parked here until promoted into `TODO/plan.md`.

- Port Antra's catalog search (`/api/v1/search`, `/api/v1/artists/search`) to Blood HTTP clients against Apple's public search API; Spotify needs OAuth credentials.
- Port discography/discovery/availability resolvers once mirror adapters are understood.
- Port FLAC/MP3 tag inspection and tagging (`/files/inspect`, `/files/tag`) in native Blood with `pkg/flac`/ID3 parsing.
- Port direct source-stream relay (`/track/download?stream=true`) with range forwarding and per-source allowlists.
- Port lyrics providers (Musixmatch/Genius/Apple/Deezer mirrors) with provider failover.
- Port `pkg/audio`/`pkg/flac` based spectrogram/loudness analysis.
- Add per-client-IP rate limiting once the server exposes the peer address to App handlers.
- SO_REUSEPORT multi-worker autoscaler (`app.scaler`) once Blood exposes reuseport listener shards.
- Consider `pkg/http` TLS security warning: TLS is pre-alpha/unaudited; do not publish production credentials through it until audited.
- Multi-worker shared load tracking (`ANTRA_LOAD_DIR`) and worker autoscaling.
- OpenCode suggest (`opencode.py`) via OpenCode HTTP v1 API.
- Serve static OpenAPI schema (`/openapi.json`) and interactive docs (`/docs`); currently intentionally omitted (404 `not_found`) because FastAPI auto-generates them and `GET /` preserves the Antra discovery fields.
