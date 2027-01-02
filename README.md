# antra-blood

[![CI](https://github.com/Utkarshchaudhary009/antra-blood/actions/workflows/ci.yml/badge.svg)](https://github.com/Utkarshchaudhary009/antra-blood/actions/workflows/ci.yml)

Blood-native rewrite of the Antra API (TubeLens `afterlife/`) and its tunnel workflow. The service, scripts, and tests are Blood; no Python or Node runtime is used.

## Install

```sh
curl -fsSL https://raw.githubusercontent.com/Utkarshchaudhary009/antra-blood/main/scripts/install.sh | sh
```

The installer downloads the SHA-256-verified prebuilt `linux-x86_64` archive from [GitHub Releases](https://github.com/Utkarshchaudhary009/antra-blood/releases/latest) and installs `antra` into `$HOME/.local/bin`. On other platforms, build from source below.

| Variable | Default | Description |
| --- | --- | --- |
| `ANTRA_BLOOD_VERSION` | `latest` | Release tag to install (e.g. `vX.Y.Z`). |
| `ANTRA_BLOOD_INSTALL_DIR` | `$HOME/.local/bin` | Destination directory for the `antra` binary. |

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
| `antra serve [--port N]` | Bind `127.0.0.1`, log `antra: listening on http://127.0.0.1:<port>` to stderr, and serve HTTP. `--help`/`-h` prints usage and exits 0. Port precedence: `--port N`, then `PORT`, then `ANTRA_API_PORT`, then `8080`. Invalid or out-of-range values fall through; a trailing `--port` without a value exits 2. Bind failure prints one stderr line and exits 1. |
| `antra tunnel` | Read tunnel config, wait for local health, spawn cloudflared, extract and verify the public URL, write `tunnel-url.txt`, publish once to `POST {API_BASE}/api/v1/tunnel-url`, run keepalive, and request the next workflow run. `--help`/`-h` prints usage and required env vars; missing required env exits 2 with an actionable message. |
| `antra search [--source apple\|spotify] [--kind song\|album\|artist] [--limit 1..100] [--format table\|json] [--json] <query>` | Query Apple iTunes or Spotify Web API (with client-credentials credentials and Apple fallback; warns on stderr when Spotify falls back to Apple), print a table or JSON, and exit 2 on usage/validation errors or 1 on runtime/upstream errors. |
| `antra metadata [--format table\|json] [--json] <url>` | Resolve track/album/playlist metadata (Apple Music/iTunes, Spotify, Deezer, MusicBrainz, SoundCloud, YouTube tracks via oEmbed; Tidal, Qobuz, Amazon, and Odesli links require `ODESLI_API_KEY`); exit 2 on unsupported or malformed URLs and 1 on runtime/missing-credential errors. |
| `antra download [--source apple\|qobuz_mirror\|tidal_mirror\|deezer_mirror\|amazon\|jiosaavn\|soulseek\|youtube\|hifi\|qobuz_direct\|tidal_direct] [--format FORMAT] [-o PATH] [--json] <url>` | Resolve metadata, search configured mirror/source URLs, fetch and validate audio, optionally transcode via `ffmpeg` (`ANTRA_DOWNLOAD_FFMPEG`), embed tags, and atomically write into a new file (exclusive create, no overwrite, allows leading `./`, rejects interior `.`/`..` traversal and unresolved `-o` paths). Aliases: `apple_mirror`, `qobuz`, `tidal`, `deezer`, `amazon_mirror`, `jiosaavn_mirror`, `slskd`, `ytdlp`/`yt-dlp`, `hifi_pool`. Unconfigured sources and missing `ffmpeg` for transcoding exit 1 before writing (naming `ANTRA_API_UPSTREAM_HOSTS`); `deezer_mirror` does not perform local Blowfish decryption. `--format` defaults to `source`. |
| `antra version`, `antra --version` | Print `0.1.1` and exit 0. |
| `antra help`, `antra --help`, `antra -h`, no arguments | Print usage and exit 0. |
| unknown command | Print an error and usage to stderr and exit 2. |

## Environment

Service settings (`src/config.blood`). Secrets are shown by name only and are never returned by `/api/v1/system/config` or written to logs.

| Variable | Default |
| --- | --- |
| `ANTRA_ENGINE_PATH` | `/tmp/antra` (legacy compatibility setting checked for `engine_found`; native Blood routes do not shell out to a Python engine and remain healthy when this directory is absent) |
| `ANTRA_LIBRARY_ROOT` | `~/Music` (`~` expanded) |
| `ANTRA_ALLOW_WRITES` | `false` (`1`/`true`/`yes`/`on` enable) |
| `ANTRA_API_CORS_ORIGINS` | `*` (comma-separated allowlist) |
| `ANTRA_API_RATE_LIMIT` | `120` requests per 60-second sliding window per client |
| `ANTRA_API_MAX_ARTWORK_BYTES` | `8388608` |
| `ANTRA_API_REQUEST_TIMEOUT` | `60` |
| `ANTRA_API_UPSTREAM_HOSTS` | `itunes.apple.com,api.spotify.com,accounts.spotify.com,lrclib.net,lrc.red,lyricsplus.binimum.org,lyricsplus.prjktla.my.id,api.deezer.com,musicbrainz.org,api.song.link,open.spotify.com,api-partner.spotify.com,music.apple.com,soundcloud.com,lyrics-api.boidu.dev,api.musixmatch.com,api.genius.com,www.youtube.com` (exact HTTPS host allowlist) |
| `ANTRA_API_UPSTREAM_TIMEOUT` | `20` (positive only) |
| `ANTRA_API_UPSTREAM_MAX_BYTES` | `8388608` (positive only) |
| `ANTRA_API_UPSTREAM_MAX_REDIRECTS` | `3` (non-negative; `0` disables redirects) |
| `SPOTIFY_CLIENT_ID` | empty (optional Spotify catalog search; absent values use Apple fallback) |
| `SPOTIFY_CLIENT_SECRET` | empty (never logged or included in `/api/v1/system/config`) |
| `SPOTIFY_MARKET` | `US` (trimmed; blank falls back to `US`) |
| `ODESLI_API_KEY` | empty (optional Odesli/song.link API key for Amazon, Tidal, Qobuz, and `song.link`/`album.link`/`odesli.co` track metadata, Amazon discography, and availability lookups; public unauthenticated access was deprecated; never logged or included in `/api/v1/system/config`) |
| `APPLE_MIRROR_URL` | empty (optional HTTPS Apple streaming mirror base; add its host to the upstream allowlist) |
| `QOBUZ_MIRROR_URL` | empty (optional HTTPS Qobuz mirror base; add host to `ANTRA_API_UPSTREAM_HOSTS`) |
| `TIDAL_MIRROR_URL` | empty (optional HTTPS Tidal mirror base; add host to `ANTRA_API_UPSTREAM_HOSTS`) |
| `DEEZER_MIRROR_URL` | empty (configured mirror base; add host to `ANTRA_API_UPSTREAM_HOSTS`; local Blowfish decryption remains unported, so mirror must serve plain audio) |
| `ANTRA_AMAZON_MIRROR_URL` | empty (optional HTTPS Amazon mirror base; add host to `ANTRA_API_UPSTREAM_HOSTS`) |
| `ANTRA_JIOSAAVN_MIRROR_URL` | empty (optional HTTPS JioSaavn mirror base; add host to `ANTRA_API_UPSTREAM_HOSTS`) |
| `ANTRA_SOULSEEK_URL` | empty (optional HTTPS Soulseek/slskd mirror base; add host to `ANTRA_API_UPSTREAM_HOSTS`) |
| `ANTRA_YTDLP_URL` | empty (optional HTTPS yt-dlp/YouTube mirror base; add host to `ANTRA_API_UPSTREAM_HOSTS`) |
| `ANTRA_HIFI_POOL_URL` | empty (optional HTTPS HiFi pool mirror base; add host to `ANTRA_API_UPSTREAM_HOSTS`) |
| `ANTRA_QOBUZ_URL` | empty (optional HTTPS direct Qobuz source base; add host to `ANTRA_API_UPSTREAM_HOSTS`) |
| `ANTRA_TIDAL_URL` | empty (optional HTTPS direct Tidal source base; add host to `ANTRA_API_UPSTREAM_HOSTS`) |
| `ANTRA_DOWNLOAD_FORMAT` | `source` (default format for `GET /api/v1/track/download` when `format` query param is omitted; origin Antra defaults to `m4a`) |
| `ANTRA_DOWNLOAD_FFMPEG` | `ffmpeg` (used for transcoding and FLAC decode verification when installed) |
| `ANTRA_DOWNLOAD_FPCALC` | `fpcalc` (used for optional preview fingerprint verification when installed) |
| `ANTRA_MIRROR_API_KEY` | empty (mirror `X-API-Key`; falls back to `ANTRA_API_KEY`; never logged) |
| `OPENCODE_BASE_URL` | `http://127.0.0.1:4096` |
| `OPENCODE_MODEL` | empty (`null` in config snapshot) |
| `OPENCODE_SERVER_USERNAME` | `opencode` |
| `OPENCODE_TIMEOUT` | `90` (positive only) |
| `OLLAMA_BASE_URL` | `http://127.0.0.1:11434/v1` |
| `OLLAMA_MODEL` | empty (must be set explicitly when using Ollama) |
| `OLLAMA_TIMEOUT` | `120` (positive only) |
| `ANTRA_API_ARTWORK_HOSTS` | `mzstatic.com,scdn.co,spotifycdn.com,dzcdn.net,deezer.com,qobuz.com,tidal.com,amazon.com,media-amazon.com,i.ytimg.com` |
| `ANTRA_JOBS_DIR` | unset (in-memory job history; keep 200, 4 workers) |
| `ANTRA_ANALYZER_SPECTROGRAM_WIDTH` | `640` (positive only; clamped to `64..2048`) |
| `ANTRA_ANALYZER_SPECTROGRAM_HEIGHT` | `240` (positive only; clamped to `64..1024`) |
| `ANTRA_ANALYZER_MAX_FILE_BYTES` | `134217728` (128 MiB, positive only) |
| `PORT`, `ANTRA_API_PORT` | `8080` fallback when `--port` is absent |

Tunnel settings (`src/tunnel.blood`). `API_BASE` must be `https://`; tokens are never logged.

| Variable | Default |
| --- | --- |
| `API_BASE` | empty (required; e.g. `https://api.example.com`) |
| `TUNNEL_SLOT` | empty (required; e.g. `primary`) |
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

Credential variables are read only when their feature runs and have no committed value: `SPOTIFY_CLIENT_ID`, `SPOTIFY_CLIENT_SECRET`, `ODESLI_API_KEY`, `ANTRA_MIRROR_API_KEY`, `ANTRA_API_KEY`, `OPENCODE_SERVER_PASSWORD`, `OLLAMA_API_KEY`, `TUNNEL_UPDATE_TOKEN`, `GH_TOKEN`, `GITHUB_TOKEN`.

Optional live network smoke check (skipped unless explicitly enabled):

```sh
ANTRA_LIVE_SMOKE=1 blood test -k "opt-in live Apple"
```

## HTTP contract

- CORS: configured origins, `X-Request-ID` exposed (plus `Retry-After` on responses that include it), all methods and headers allowed, no credentials. `OPTIONS` preflight returns 204 with an empty body.
- Request IDs: a non-blank `X-Request-ID` up to 128 bytes without CR/LF is echoed; otherwise a fresh id is generated. Every response, including errors, carries `X-Request-ID`.
- Rate limits: `/api/v1/*` is limited per client key except health routes; `/health`, `/`, and preflight are unlimited. A limited request returns 429 with `Retry-After` and `details.retry_after_seconds` (matching positive integer seconds, rounded up, at least 1).
- Errors use `{"error":{"code":"code","message":"message","details":null},"request_id":"id"}`. `details` is `null` unless supplied (for example the rate-limit retry seconds).
- Status/code pairs: 400 `bad_request`, 400 `unsafe_request`, 403 `forbidden`, 404 `not_found`, 405 `method_not_allowed`, 429 `rate_limited`, 502 `upstream_error`, 503 `engine_unavailable`, 503 `feature_unavailable`, 500 `internal_error`.
- `/api/v1/system/config` returns exactly `engine_path`, `library_root`, `allow_writes`, `rate_limit_per_minute`, `max_artwork_bytes`, `cors_origins`, and `opencode_model` (or `null`); it never returns credentials.

### Endpoints

| Method | Path | Status | Behavior |
| --- | --- | --- | --- |
| GET | `/` | 200 | Service discovery: `name`, `version`, `health`. |
| GET | `/health` | 200 | Health payload: `status` (`ok` when Blood-native features are registered, else `degraded`), `version`, `engine`, `writes_enabled`, `library_configured` (non-sensitive boolean indicating `ANTRA_LIBRARY_ROOT` is non-empty; does not verify existence/readability or expose host filesystem paths). Unlimited. |
| GET | `/api/v1/system/health` | 200 | Same payload as `/health`. Unlimited. |
| GET | `/api/v1/system/status` | 200 | `engine_path`, `engine_found`, `available`, and 12-key per-feature map. |
| GET | `/api/v1/system/config` | 200 | Non-secret config snapshot. |
| GET | `/api/v1/playlists/formats` | 200 | `{"formats":["csv","m3u8","xspf","json","txt"]}`. |
| POST | `/api/v1/playlists/export` | 200/400/403 | Export CSV/M3U8/XSPF/JSON/TXT inline or to a confined `save_path` when writes are enabled. |
| POST | `/api/v1/playlists/import` | 200/400 | Multipart playlist upload (`file` field), dispatched by file suffix (`.json` expecting a `{"name":...,"tracks":[...]}` object, `.m3u`, `.m3u8`, `.csv`, `.xspf`, `.txt`; missing suffix defaults to JSON; bounded at 1 MiB, 10,000 tracks, 50,000 lines), normalized into the import response. |
| GET | `/api/v1/jobs` | 200 | Bounded job list in creation order. |
| GET | `/api/v1/jobs/{job_id}` | 200/404 | Public job object; malformed ids return 400. |
| GET | `/api/v1/jobs/{job_id}/events` | 200/404 | Server-sent events for job status and terminal event. |
| GET | `/api/v1/library/duplicates/albums` | 200/400 | Deterministic duplicate album groups under the confined root. |
| GET | `/api/v1/library/duplicates/songs` | 200/400 | Deterministic duplicate audio groups under the confined root. |
| GET | `/api/v1/library/cleanup/candidates` | 200/400 | Sorted reclaimable cache/temp candidates. |
| POST | `/api/v1/library/dedupe/albums` | 202/400/403 | Accepted job (dry run by default); non-dry-run requires writes. |
| POST | `/api/v1/library/dedupe/songs` | 202/400/403 | Accepted job (dry run by default); non-dry-run requires writes. |
| POST | `/api/v1/library/cleanup` | 202/400/403 | Accepted job (dry run by default); non-dry-run requires writes. |
| POST | `/api/v1/files/inspect` | 200/400/404 | Accepts `{"path":"..."}`; confined stat plus sidecar and embedded FLAC/ID3/MP4 metadata summary for supported audio files (`.flac`, `.wav`, `.mp3`, `.aac`, `.m4a`, `.mp4`, `.opus`; `taggable_format` is `false` for `.wav`/`.aac`/`.opus`). |
| POST | `/api/v1/files/analyze` | 200/400/403/404/503 | Confined audio analysis: peak/RMS dBFS, true peak dBTP, ITU-R BS.1770-4 integrated LUFS, LRA, FFT dominant frequency, cutoff detection, quality badge (`Fake Lossless`, `Likely Transcode`, `Suspect Quality`), ReplayGain 2.0 measurement and optional `REPLAYGAIN_*` tag writing (403 when writes disabled), pure-Blood spectrogram PNG, container/truncation/FLAC decode verification, and optional `fpcalc` preview comparison (503 actionable error when `fpcalc` or `ffmpeg` is absent). |
| POST | `/api/v1/files/lyrics` | 200/400 | Validates a `{"track":{"title":...,"artists":[...],...}}` JSON wrapper (optional album/duration/ISRC), runs the synced-first lyrics waterfall (LRCLIB, lrc.red, LyricsPlus, boidu, Apple/Deezer mirrors, optional Genius/Musixmatch API keys) with bounded caching and LRC validation, and returns `plain`, `synced`, `has_timing`, and `line_count` (honest empty result when nothing plausible is found). |
| POST | `/api/v1/files/tag` | 200/400/403/502/503 | Validates body, checks `allow_writes` (403 when disabled), and writes embedded tags (FLAC/ID3v2.4/MP4) and optional lyric sidecars within `ANTRA_LIBRARY_ROOT`. |
| GET | `/api/v1/search` | 200/400/502 | Validates required `q`, `kind` (`song`/`album`/`artist`), `source` (`apple`/`spotify`), and `limit` (1–100, default 25); queries Apple iTunes, or Spotify Web API with env-gated client-credentials OAuth when configured, sorts by `match_score`, and reports `source`; missing credentials and upstream 401/403/429 fall back to Apple (`source: "apple"`). Other upstream HTTP/JSON failures return 502 `upstream_error`. |
| GET | `/api/v1/artists/search` | 200/400/502 | Validates required `q` and `source` (`apple`/`spotify`, default `spotify`); queries Spotify or Apple iTunes artists (limit 8), sorts by `match_score`, and reports `source` with the same OAuth caching, Apple fallback, and 502 mapping. |
| GET | `/api/v1/discography` | 200/400/502/503 | Fetches artist discography grouped by release type with paging (Apple, Spotify with `sp_dc` fallback, and Amazon via Odesli when `ODESLI_API_KEY` is configured; returns 503 `feature_unavailable` if absent). |
| GET | `/api/v1/discovery` | 200/400/502 | Returns storefront discovery charts and home feed (Apple, optional Spotify). |
| GET | `/api/v1/discovery/genres` | 200/400/502 | Lists discovery genre facets. |
| GET | `/api/v1/track/metadata` | 200/400/502/503 | Resolves `url` for Apple Music/iTunes, Spotify, Deezer, MusicBrainz, SoundCloud, and YouTube track hosts without Odesli; Amazon, Tidal, Qobuz, and Odesli links require `ODESLI_API_KEY` because Odesli deprecated public unauthenticated access. Unsupported hosts return 400; missing credentials or album/playlist expansion on oEmbed/Odesli return 503 `feature_unavailable`; upstream failures return 502 `upstream_error`. |
| GET | `/api/v1/artwork` | 200/400/502 | Allowlisted HTTPS artwork proxy with Apple thumbnail size rewrite, image content-type check, bounded bytes, timeout, and 24-hour cache. |
| GET | `/api/v1/track/download` | 200/206/400/416/502/503 | Resolves metadata (with optional `fetch_lyrics` / `enrich_album_data`). With `stream=false` (default): runs the full download pipeline (configured mirrors/expanded sources, validation, optional `ffmpeg` transcoding, embedded tagging including resolved metadata/lyrics, optional library organize/sidecars/hook) and serves `200`/`206` Range-capable audio (`Content-Disposition: attachment`). With `stream=true`: tries the raw Range-capable mirror relay (`apple`, `qobuz_mirror`, `tidal_mirror`) with sanitized `inline` filename and safe forwarded headers, and falls back automatically to the download pipeline when the format/source is not natively streamable or the mirror fails. Unconfigured sources or missing `ffmpeg` for required transcoding return 503 `feature_unavailable`; mirror/upstream failures return 502 `upstream_error`. |
| GET | `/api/v1/availability` | 200/400/502/503 | Checks regional album availability (markets, label, UPC, confirmed track counts). Amazon, Tidal, Qobuz, YouTube, and Odesli links require `ODESLI_API_KEY` (503 `feature_unavailable` if absent). |

Unregistered paths return 404 `not_found`; wrong methods on registered paths return 405 `method_not_allowed` with `Allow` and `details: null`. `/docs` and `/openapi.json` are not served (404) and are not advertised by `/`.

## Contract differences from reference Antra

These differences from the Python FastAPI service are intentional and covered by tests:

- **Validation errors**: malformed query/body values return 400 `bad_request` (or `unsafe_request`) in the standard error envelope; FastAPI/Pydantic returns 422 with a `detail` array. Unknown fields still follow the reference models where implemented.
- **Trailing slashes**: paths with an unexpected trailing slash return 404; FastAPI issues a 307 redirect to the canonical route.
- **CORS preflight**: `OPTIONS` preflight returns 204 with an empty body; Starlette's CORS middleware returns 200.
- **Malformed job IDs**: IDs outside 1–128 alphanumerics return 400 before lookup; the reference passes any path segment to job lookup and returns 404 when absent.
- **Synchronous jobs**: library write endpoints execute their work before responding, so `status` in the 202 body is already terminal and the SSE stream replays recorded events and closes. The reference returns `queued` immediately and runs work in a background thread pool.
- **Library writes when disabled**: non-dry-run library writes with `ANTRA_ALLOW_WRITES` unset return immediate 403 `forbidden`; the reference accepts 202 and fails the background job.
- **Engine and feature detection**: `/health` and `/api/v1/system/status` keep `engine_path` and `engine_found` (whether the configured legacy directory exists) for shape compatibility, while reporting `available: true` and all Blood-native features as available regardless of `ANTRA_ENGINE_PATH`; Python feature-module imports are never performed.

## Capabilities & limitations

All 12 registered feature modules are Blood-native: system routes, request context/CORS/rate limiting/error envelope, playlist formats/export/import, jobs and SSE, library organizer/templates/duplicate & cleanup scans and write jobs, file inspection and tagging (FLAC/ID3v2.4/MP4), lyrics waterfall with TTML/LRC parsing and embedding, audio analyzer with pure-Blood spectrogram PNG generation, ReplayGain 2.0 measurement/tag writing, audio verification (`POST /api/v1/files/analyze`), catalog search/discography/discovery/availability/artwork proxy, source resolver + mirror stream relay, and CLI `search`, `metadata`, and `download`.

Unported behavior returns truthful `503 feature_unavailable` instead of guessing or calling a Python engine. All 30 registered routes are Blood-native (30 native routes, 0 stubs, and 2 intentionally omitted doc routes).

- **Spotify user-scoped flows**: client-credentials OAuth and `sp_dc` fallback are supported where wired; missing credentials or upstream 401/403/429 on search fall back to Apple iTunes (`source: "apple"`).
- **stream/download** (`GET /api/v1/track/download`): all download sources require a configured HTTPS mirror/source URL with its host in `ANTRA_API_UPSTREAM_HOSTS` (no unauthenticated/public audio download source exists in origin Antra `afterlife/` either). Both `stream=false` (full pipeline, `ANTRA_DOWNLOAD_FORMAT` default `source` instead of origin Antra's `m4a`) and `stream=true` (raw relay with fallback to the download pipeline) are implemented. Server-side library writes, sidecars, and post-download hooks stay disabled unless both `ANTRA_ALLOW_WRITES=1` and `ANTRA_DOWNLOAD_SAVE_TO_LIBRARY=1` are set (the service binds `127.0.0.1` and has no built-in caller auth, so place it behind an authenticating proxy before exposing it with writes/hooks enabled). Transcoding requires `ffmpeg` (`ANTRA_DOWNLOAD_FFMPEG`), and Deezer Blowfish decryption remains unported.
- **files analyze** (`POST /api/v1/files/analyze`): native for WAV and verbatim FLAC; compressed FLAC/MP3/M4A decoding requires `ffmpeg` (`ANTRA_DOWNLOAD_FFMPEG`) and preview fingerprint comparison requires `fpcalc` (`ANTRA_DOWNLOAD_FPCALC`), returning explicit actionable 503 `feature_unavailable` errors when absent.
- **multi-worker scaling**: single-process service with optional job snapshots under `ANTRA_JOBS_DIR`; library/job work runs synchronously inside the serving process.
- **docs/openapi**: `/docs` and `/openapi.json` return 404.
- **tunnel**: `antra tunnel` and `.github/workflows/afterlife-tunnel.yml` replace the workflow logic; a live GitHub `workflow_dispatch` dry run remains an operational check.
- **TLS backend**: pinned to Blood `0.0.30` using the explicit pure-Blood `tls.Unaudited` layer (no FFI), matching the TLS implementation previously wired implicitly in Blood `0.0.22`. Migrating to `tls.awslc` (`allow_ffi: true`) has not been done yet.

## Releases

`.github/workflows/release.yml` automatically builds, verifies (`blood check`, `blood lint`, `blood test --timeout 120`, release build + `antra version` check), tags, and publishes a stable GitHub Release (`linux-x86_64` binary, `.tar.gz` archive, and `SHA256SUMS.txt`) whenever code changes are pushed or merged to `main`.

- If `package.blood` already has an untagged `X.Y.Z` version (e.g., a release-prep PR), that exact version is released without pushing a bump commit.
- Otherwise, when `v<version>` already exists on an earlier commit, the workflow computes the next semver version from commits since the latest `v*` tag (`feat!:` / `BREAKING CHANGE:` → major, `feat:` → minor, everything else → patch), updates version references across the repo, and atomically pushes `chore(release): vX.Y.Z [skip ci]` and the annotated tag to `main`.
- You can also run the workflow manually via `workflow_dispatch` with an optional `bump` input (`auto`, `patch`, `minor`, `major`).

## Project docs

- Contributing: [`CONTRIBUTING.md`](CONTRIBUTING.md)
- Security: [`SECURITY.md`](SECURITY.md)
- Changelog: [`CHANGELOG.md`](CHANGELOG.md)
- License: [`LICENSE`](LICENSE) (MIT)
