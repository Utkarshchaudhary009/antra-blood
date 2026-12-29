# antra-blood

Blood-native rewrite of the Antra API (TubeLens `afterlife/`) and its tunnel workflow. The service, scripts, and tests are Blood; no Python or Node runtime is used.

## Build and run

```sh
blood pkg fetch
blood build --release -o antra
./antra serve --port 8080
```

Checks used on every change: `blood check`, `blood lint`, `blood test`, `blood build`.

## CLI

| Command | Behavior |
| --- | --- |
| `antra serve [--port N]` | Bind `127.0.0.1` and serve HTTP. Port precedence: `--port N`, then `PORT`, then `ANTRA_API_PORT`, then `8080`. Invalid or out-of-range values fall through; a trailing `--port` without a value exits 2. Bind failure prints one stderr line and exits 1. |
| `antra tunnel` | Read tunnel config, wait for local health, spawn cloudflared, extract and verify the public URL, write `tunnel-url.txt`, publish once to `POST {API_BASE}/api/v1/tunnel-url`, run keepalive, and request the next workflow run. Missing required env exits 2 with an actionable message. |
| `antra search [--source apple\|spotify] [--kind song\|album\|artist] [--limit 1..100] [--format table\|json] [--json] <query>` | Query Apple iTunes or Spotify Web API (with client-credentials credentials and Apple fallback), print a table or JSON, and exit 2 on usage/validation errors or 1 on runtime/upstream errors. |
| `antra metadata [--format table\|json] [--json] <url>` | Resolve Apple Music/iTunes or Spotify track/album/playlist metadata; exit 2 on unsupported or malformed URLs and 1 on runtime/missing-credential errors. |
| `antra download [--source apple\|qobuz_mirror\|tidal_mirror] [--format FORMAT] [-o PATH] [--json] <url>` | Resolve metadata, search configured mirrors, and relay the raw stream into a new file (exclusive create, no overwrite, rejects traversal/unresolved `-o` paths). Non-streaming, non-relayable formats, and unconfigured mirrors exit 1 before writing; `--format` defaults to `source`. |
| `antra version`, `antra --version` | Print `1.0.0` and exit 0. |
| `antra help`, `antra --help`, `antra -h`, no arguments | Print usage and exit 0. |
| unknown command | Print an error and usage to stderr and exit 2. |

## Environment

Service settings (`src/config.blood`). Secrets are shown by name only and are never returned by `/api/v1/system/config` or written to logs.

| Variable | Default |
| --- | --- |
| `ANTRA_ENGINE_PATH` | `/tmp/antra` |
| `ANTRA_LIBRARY_ROOT` | `~/Music` (`~` expanded) |
| `ANTRA_ALLOW_WRITES` | `false` (`1`/`true`/`yes`/`on` enable) |
| `ANTRA_API_CORS_ORIGINS` | `*` (comma-separated allowlist) |
| `ANTRA_API_RATE_LIMIT` | `120` requests per 60-second sliding window per client |
| `ANTRA_API_MAX_ARTWORK_BYTES` | `8388608` |
| `ANTRA_API_REQUEST_TIMEOUT` | `60` |
| `ANTRA_API_UPSTREAM_HOSTS` | `itunes.apple.com,api.spotify.com,accounts.spotify.com,lrclib.net,lrc.red,lyricsplus.binimum.org,lyricsplus.prjktla.my.id` (exact HTTPS host allowlist) |
| `ANTRA_API_UPSTREAM_TIMEOUT` | `20` (positive only) |
| `ANTRA_API_UPSTREAM_MAX_BYTES` | `8388608` (positive only) |
| `ANTRA_API_UPSTREAM_MAX_REDIRECTS` | `3` (non-negative; `0` disables redirects) |
| `SPOTIFY_CLIENT_ID` | empty (optional Spotify catalog search; absent values use Apple fallback) |
| `SPOTIFY_CLIENT_SECRET` | empty (never logged or included in `/api/v1/system/config`) |
| `SPOTIFY_MARKET` | `US` (trimmed; blank falls back to `US`) |
| `APPLE_MIRROR_URL` | empty (optional HTTPS Apple streaming mirror base; add its host to the upstream allowlist) |
| `QOBUZ_MIRROR_URL` | empty (optional HTTPS Qobuz mirror base) |
| `TIDAL_MIRROR_URL` | empty (optional HTTPS Tidal mirror base) |
| `DEEZER_MIRROR_URL` | empty (configured mirror base; Deezer relay/decryption remains unported) |
| `ANTRA_MIRROR_API_KEY` | empty (mirror `X-API-Key`; falls back to `ANTRA_API_KEY`; never logged) |
| `OPENCODE_BASE_URL` | `http://127.0.0.1:4096` |
| `OPENCODE_MODEL` | empty (`null` in config snapshot) |
| `OPENCODE_SERVER_USERNAME` | `opencode` |
| `OPENCODE_TIMEOUT` | `90` (positive only) |
| `OLLAMA_BASE_URL` | `http://127.0.0.1:11434/v1` |
| `OLLAMA_MODEL` | `qwen3.5:0.8b-mlx` |
| `OLLAMA_TIMEOUT` | `120` (positive only) |
| `ANTRA_API_ARTWORK_HOSTS` | `mzstatic.com,scdn.co,spotifycdn.com,dzcdn.net,deezer.com,qobuz.com,tidal.com,amazon.com,media-amazon.com` |
| `ANTRA_JOBS_DIR` | unset (in-memory job history; keep 200, 4 workers) |
| `ANTRA_ANALYZER_SPECTROGRAM_WIDTH` | `640` (positive only; clamped to `64..2048`) |
| `ANTRA_ANALYZER_SPECTROGRAM_HEIGHT` | `240` (positive only; clamped to `64..1024`) |
| `ANTRA_ANALYZER_MAX_FILE_BYTES` | `134217728` (128 MiB, positive only) |
| `PORT`, `ANTRA_API_PORT` | `8080` fallback when `--port` is absent |

Tunnel settings (`src/tunnel.blood`). `API_BASE` must be `https://`; tokens are never logged.

| Variable | Default |
| --- | --- |
| `API_BASE` | `https://tubelens-neon.vercel.app` |
| `TUNNEL_SLOT` | `afterlife` |
| `TUNNEL_URL_FILE` | `tunnel-url.txt` |
| `CLOUDFLARED_BIN` | `cloudflared` |
| `CLOUDFLARED_LOG` | `/tmp/cloudflared.log` |
| `LOCAL_PORT` | `PORT`, then `ANTRA_API_PORT`, then `8080` |
| `GITHUB_REPOSITORY` | unset (dispatch skipped when missing) |
| `TUNNEL_WORKFLOW` | `afterlife-tunnel.yml` |
| `TUNNEL_REF` | `main` |
| `TUNNEL_START_ATTEMPTS` | `6` (bounds `1..20`) |
| `TUNNEL_URL_POLL_ATTEMPTS` | `45` (bounds `1..300`) |
| `TUNNEL_URL_POLL_INTERVAL_S` | `2` (bounds `1..60`) |
| `TUNNEL_BACKOFF_BASE_S` | `30` (bounds `1..300`) |
| `TUNNEL_LOCAL_POLL_ATTEMPTS` | `60` (bounds `1..300`) |
| `TUNNEL_LOCAL_POLL_INTERVAL_S` | `2` (bounds `1..60`) |
| `TUNNEL_VERIFY_ATTEMPTS` | `20` (bounds `1..120`) |
| `TUNNEL_VERIFY_INTERVAL_S` | `5` (bounds `1..60`) |
| `TUNNEL_KEEPALIVE_ITERATIONS` | `10` (bounds `1..100`) |
| `TUNNEL_KEEPALIVE_INTERVAL_S` | `1770` (bounds `1..7200`) |
| `TUNNEL_DEAD_THRESHOLD` | `3` (bounds `1..20`) |
| `TUNNEL_PUBLISH_MAX_RETRIES` | `3` (bounds `1..10`) |
| `TUNNEL_REQUEST_TIMEOUT_S` | `30` (bounds `1..300`) |

Credential variables are read only when their feature runs and have no committed value: `SPOTIFY_CLIENT_ID`, `SPOTIFY_CLIENT_SECRET`, `ANTRA_MIRROR_API_KEY`, `ANTRA_API_KEY`, `OPENCODE_SERVER_PASSWORD`, `OLLAMA_API_KEY`, `TUNNEL_UPDATE_TOKEN`, `GH_TOKEN`, `GITHUB_TOKEN`.

Optional live network smoke check (skipped unless explicitly enabled):

```sh
ANTRA_LIVE_SMOKE=1 blood test -k "opt-in live Apple"
```

## HTTP contract

- CORS: configured origins, `X-Request-ID` exposed, all methods and headers allowed, no credentials. `OPTIONS` preflight returns 204 with an empty body.
- Request IDs: a non-blank `X-Request-ID` up to 128 bytes without CR/LF is echoed; otherwise a fresh id is generated. Every response, including errors, carries `X-Request-ID`.
- Rate limits: `/api/v1/*` is limited per client key except health routes; `/health`, `/`, and preflight are unlimited. A limited request returns 429 with `details.retry_after_seconds` (rounded up, at least 1).
- Errors use `{"error":{"code":"code","message":"message","details":null},"request_id":"id"}`. `details` is `null` unless supplied (for example the rate-limit retry seconds).
- Status/code pairs: 400 `bad_request`, 400 `unsafe_request`, 403 `forbidden`, 404 `not_found`, 405 `method_not_allowed`, 429 `rate_limited`, 502 `upstream_error`, 503 `engine_unavailable`, 503 `feature_unavailable`, 500 `internal_error`.
- `/api/v1/system/config` returns exactly `engine_path`, `library_root`, `allow_writes`, `rate_limit_per_minute`, `max_artwork_bytes`, `cors_origins`, and `opencode_model` (or `null`); it never returns credentials.

### Endpoints

| Method | Path | Status | Behavior |
| --- | --- | --- | --- |
| GET | `/` | 200 | Service discovery: `name`, `version`, `docs`, `openapi`, `health`. |
| GET | `/health` | 200 | Health payload: `status` (`ok` when engine path is an accessible directory, else `degraded`), `version`, `engine`, `writes_enabled`, `library_root`. Unlimited. |
| GET | `/api/v1/system/health` | 200 | Same payload as `/health`. Unlimited. |
| GET | `/api/v1/system/status` | 200 | `engine_path`, `engine_found`, `available`, and 12-key per-feature map. |
| GET | `/api/v1/system/config` | 200 | Non-secret config snapshot. |
| GET | `/api/v1/playlists/formats` | 200 | `{"formats":["csv","m3u8","xspf","json","txt"]}`. |
| POST | `/api/v1/playlists/export` | 200/400/403 | Export CSV/M3U8/XSPF/JSON/TXT inline or to a confined `save_path` when writes are enabled. |
| POST | `/api/v1/playlists/import` | 200/400 | Multipart JSON playlist upload normalized into the import response. |
| GET | `/api/v1/jobs` | 200 | Bounded job list in creation order. |
| GET | `/api/v1/jobs/{job_id}` | 200/404 | Public job object; malformed ids return 400. |
| GET | `/api/v1/jobs/{job_id}/events` | 200/404 | Server-sent events for job status and terminal event. |
| GET | `/api/v1/library/duplicates/albums` | 200/400 | Deterministic duplicate album groups under the confined root. |
| GET | `/api/v1/library/duplicates/songs` | 200/400 | Deterministic duplicate audio groups under the confined root. |
| GET | `/api/v1/library/cleanup/candidates` | 200/400 | Sorted reclaimable cache/temp candidates. |
| POST | `/api/v1/library/dedupe/albums` | 202/400/403 | Accepted job (dry run by default); non-dry-run requires writes. |
| POST | `/api/v1/library/dedupe/songs` | 202/400/403 | Accepted job (dry run by default); non-dry-run requires writes. |
| POST | `/api/v1/library/cleanup` | 202/400/403 | Accepted job (dry run by default); non-dry-run requires writes. |
| POST | `/api/v1/files/inspect` | 200/400/404 | Confined stat plus sidecar and embedded FLAC/ID3/MP4 metadata summary. |
| POST | `/api/v1/files/analyze` | 200/400/403/404/503 | Confined audio analysis: peak/RMS dBFS, true peak dBTP, ITU-R BS.1770-4 integrated LUFS, LRA, FFT dominant frequency, cutoff detection, quality badge (`Fake Lossless`, `Likely Transcode`, `Suspect Quality`), ReplayGain 2.0 measurement and optional `REPLAYGAIN_*` tag writing (403 when writes disabled), pure-Blood spectrogram PNG, container/truncation/FLAC decode verification, and optional `fpcalc` preview comparison (503 actionable error when `fpcalc` or `ffmpeg` is absent). |
| POST | `/api/v1/files/lyrics` | 200/400 | Validates a JSON track payload (title, artist, optional album/duration/ISRC), tries the free synced-first provider waterfall (LRCLIB exact/search/simplified, lrc.red ISRC, LyricsPlus primary/fallback), and returns `plain`, `synced`, `has_timing`, and `line_count` (honest empty result when nothing plausible is found). |
| POST | `/api/v1/files/tag` | 400/403/503 | Validates body, checks `allow_writes` (403 when disabled), then 503 `feature_unavailable` (`tagger`). |
| GET | `/api/v1/search` | 200/400/502 | Validates required `q`, `kind` (`song`/`album`/`artist`), `source` (`apple`/`spotify`), and `limit` (1–100, default 25); queries Apple iTunes, or Spotify Web API with env-gated client-credentials OAuth when configured, sorts by `match_score`, and reports `source`; missing credentials and upstream 401/403/429 fall back to Apple (`source: "apple"`). Other upstream HTTP/JSON failures return 502 `upstream_error`. |
| GET | `/api/v1/artists/search` | 200/400/502 | Validates required `q` and `source` (`apple`/`spotify`, default `spotify`); queries Spotify or Apple iTunes artists (limit 8), sorts by `match_score`, and reports `source` with the same OAuth caching, Apple fallback, and 502 mapping. |
| GET | `/api/v1/discography` | 503 | 503 `feature_unavailable` (`discography`); query is not validated yet. |
| GET | `/api/v1/discovery` | 503 | 503 `feature_unavailable` (`discovery`); query is not validated yet. |
| GET | `/api/v1/discovery/genres` | 503 | 503 `feature_unavailable` (`discovery`); query is not validated yet. |
| GET | `/api/v1/track/metadata` | 200/400/502/503 | Resolves `url` for Apple Music/iTunes songs/albums (iTunes lookup) and Spotify tracks/albums/playlists (env-gated client-credentials OAuth). Unsupported hosts return 400; missing Spotify credentials and Apple playlists return 503 `feature_unavailable`; upstream failures return 502 `upstream_error`. |
| GET | `/api/v1/artwork` | 400/503 | Validates scheme/host allowlist and size, then 503 `feature_unavailable` (`metadata`); the artwork proxy itself is not ported. |
| GET | `/api/v1/track/download` | 200/206/400/502/503 | Resolves metadata, searches configured mirror adapters (`apple`, `qobuz_mirror`, `tidal_mirror`), and with `stream=true` relays Range-capable raw bytes from an allowlisted HTTPS mirror with sanitized filename and safe forwarded headers. Non-streaming, non-relayable formats, and unconfigured mirrors return 503; mirror/upstream failures return 502. |
| GET | `/api/v1/availability` | 400/503 | Validates `url`, then 503 `feature_unavailable` (`availability`). |
| GET | `/api/v1/suggest` | 400/503 | Validates `artist` and `song`, then 503 `feature_unavailable` (`search`). |
| POST | `/api/v1/suggest` | 400/503 | Validates JSON string input, then 503 `feature_unavailable` (`search`). |

Unregistered paths return 404 `not_found`; wrong methods on registered paths return 405 `method_not_allowed` with `Allow` and `details: null`. `/docs` and `/openapi.json` are advertised by `/` but intentionally not served (404); track this omission in the parity matrix.

## Contract differences from reference Antra

These differences from the Python FastAPI service are intentional and covered by tests:

- **Validation errors**: malformed query/body values return 400 `bad_request` (or `unsafe_request`) in the standard error envelope; FastAPI/Pydantic returns 422 with a `detail` array. Unknown fields still follow the reference models where implemented.
- **Trailing slashes**: paths with an unexpected trailing slash return 404; FastAPI issues a 307 redirect to the canonical route.
- **CORS preflight**: `OPTIONS` preflight returns 204 with an empty body; Starlette's CORS middleware returns 200.
- **Malformed job IDs**: IDs outside 1–128 alphanumerics return 400 before lookup; the reference passes any path segment to job lookup and returns 404 when absent.
- **Synchronous jobs**: library write endpoints execute their work before responding, so `status` in the 202 body is already terminal and the SSE stream replays recorded events and closes. The reference returns `queued` immediately and runs work in a background thread pool.
- **Library writes when disabled**: non-dry-run library writes with `ANTRA_ALLOW_WRITES` unset return immediate 403 `forbidden`; the reference accepts 202 and fails the background job.
- **Engine and feature detection**: `/health` and `/api/v1/system/status` treat the configured engine path as an accessible directory and report only Blood-native features as available; Python feature-module imports are never performed. `ANTRA_ENGINE_PATH` therefore does not change which features are marked available beyond the `engine_found` gate.

## Parity gaps

Native today: system routes, request context/CORS/rate limiting/error envelope, playlist formats/export/import, jobs and SSE, library duplicate/cleanup scans and write jobs, file inspection with embedded FLAC/ID3/MP4 tags, audio analyzer with pure-Blood spectrogram PNG generation, ReplayGain 2.0 measurement/tag writing, and verification (`POST /api/v1/files/analyze`), Apple iTunes catalog search, optional Spotify Web API catalog search with cached client-credentials tokens and honest source fallback, Apple/Spotify track metadata resolution, synced-first free lyrics providers, source resolver + mirror searches with raw stream relay for configured Apple/Qobuz/Tidal mirrors, and the CLI `search`, `metadata`, and `download` commands.

Unported behavior returns truthful `503 feature_unavailable` instead of guessing or calling an engine. Only `GET/POST /api/v1/suggest` remain as 503 stubs (leaving 30 native routes, 2 stubs, and 2 intentionally omitted doc routes). Gaps against the reference Antra contract:

- **Spotify catalog edge cases**: client-credentials search is supported when credentials are configured; calls with missing credentials or upstream 401/403/429 fall back to Apple iTunes and report `source: "apple"`. Spotify `sp_dc` Partner GraphQL and user-scoped flows remain unported.
- **metadata** (`GET /api/v1/track/metadata`, `GET /api/v1/artwork`): Apple Music/iTunes songs/albums and Spotify tracks/albums/playlists via OAuth are supported; the artwork proxy remains a 503 stub, Apple playlists return 503, and Amazon/Tidal/Qobuz/Deezer/YouTube metadata extraction plus Spotify web-page/`SpotFetch` fallback remain unported.
- **stream/download** (`GET /api/v1/track/download`): raw relay is available for `stream=true` with configured Apple/Qobuz/Tidal mirrors and native relayable formats. Non-streaming downloads, local `ffmpeg` transcode/tag embedding, Deezer decryption, YouTube/yt-dlp, and the remaining source adapters are unported.
- **discography** (`GET /api/v1/discography`): 503 `feature_unavailable`; no Apple artist discography fetch.
- **discovery** (`GET /api/v1/discovery`, `GET /api/v1/discovery/genres`): 503 `feature_unavailable`; no storefront/genre discovery.
- **availability** (`GET /api/v1/availability`): 503 `feature_unavailable`; no regional availability probe.
- **suggest** (`GET`/`POST /api/v1/suggest`): 503 `feature_unavailable`; no OpenCode/Ollama suggestion call.
- **lyrics** (`POST /api/v1/files/lyrics`): the free online provider waterfall is native (synced-first); paid/authenticated providers and embedded file lyric extraction are unported.
- **tagger** (`POST /api/v1/files/tag`): 403 when writes are disabled, otherwise 503 `feature_unavailable`; no tag writing.
- **files analyze** (`POST /api/v1/files/analyze`): native for WAV and verbatim FLAC; compressed FLAC/MP3/M4A decoding requires `ffmpeg` (`ANTRA_DOWNLOAD_FFMPEG`) and preview fingerprint comparison requires `fpcalc` (`ANTRA_DOWNLOAD_FPCALC`), returning explicit actionable 503 `feature_unavailable` errors when absent.
- **loudness**: native (`REPLAYGAIN_*` measurement and tag writing via `antra.tagger` for FLAC/ID3v2.4/MP4, plus batch album ReplayGain).
- **multi-worker scaling**: the service has no multi-worker mode. Rate limiter state is in-process, jobs run in one in-process manager (with optional snapshot files under `ANTRA_JOBS_DIR`), and library/job work is synchronous inside the serving process rather than offloaded.
- **docs/openapi**: `/docs` and `/openapi.json` return 404 even though `/` advertises the paths.
- **tunnel**: `antra tunnel` and `.github/workflows/afterlife-tunnel.yml` replace the workflow logic, but a live GitHub `workflow_dispatch` dry run remains an operational check.
