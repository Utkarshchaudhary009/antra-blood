# Ideas (not planned)

Ideas parked here until promoted into `TODO/plan.md`.

- Port discography/discovery/availability resolvers once mirror adapters are understood.
- Port FLAC/MP3 tag inspection and tagging (`/files/inspect`, `/files/tag`) in native Blood with `pkg/flac`/ID3 parsing.
- Port authenticated lyrics mirrors (Apple/Deezer/Musixmatch/Genius) if needed beyond free synced-first providers (`lrclib.net`, `lrc.red`, LyricsPlus) promoted in P62b.
- Port `pkg/audio`/`pkg/flac` based spectrogram/loudness analysis.
- Add per-client-IP rate limiting once the server exposes the peer address to App handlers.
- SO_REUSEPORT multi-worker autoscaler (`app.scaler`) once Blood exposes reuseport listener shards.
- Consider `pkg/http` TLS security warning: TLS is pre-alpha/unaudited; do not publish production credentials through it until audited.
- Multi-worker shared load tracking (`ANTRA_LOAD_DIR`) and worker autoscaling.
- OpenCode suggest (`opencode.py`) via OpenCode HTTP v1 API.
- Serve static OpenAPI schema (`/openapi.json`) and interactive docs (`/docs`); currently intentionally omitted (404 `not_found`) because FastAPI auto-generates them and `GET /` preserves the Antra discovery fields.
