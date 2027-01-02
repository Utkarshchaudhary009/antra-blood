# Changelog

All notable changes to `antra-blood` are documented here.

## Unreleased

## 0.1.1 (2027-01-02)

### Changed
- Decoupled `/health`, `/api/v1/system/health`, and `/api/v1/system/status` from the legacy `ANTRA_ENGINE_PATH` directory check so Blood-native features report `status: "ok"` and `available: true` out of the box while keeping `engine_path` and truthful `engine_found`. (#100)
- Added `.wav` to `is_supported_audio()` and the lossless `quality_rank()` tier (`3i32`), extracted `is_taggable_audio_ext()` so taggable formats (e.g. `.flac`) beat untaggable `.wav` on `quality_rank` ties in song and album dedupe, and documented exact JSON request shapes for `playlists/import`, `files/inspect`, and `files/lyrics`. (#99)
- Aligned reported version across `package.blood`, `antra version`, `/`, `/health`, `lyrics.USER_AGENT`, MusicBrainz default user-agent, `tagger.PROVENANCE_VALUE`, docs, and issue templates to `0.1.1`.
- Trimmed two non-blocking lint advice items (`app.blood` and `@derive(Copy)` on `ChildPollState` in `tunnel.blood`). (#98)

### Fixed
- Added `--help`/`-h` handling for `antra serve` and `antra tunnel`, printed `antra: listening on http://127.0.0.1:<port>` to stderr on bind, distinguished unset vs non-HTTPS `API_BASE`, allowed relative leading `./` in `download -o` while rejecting interior `.`/`..` and `/./`, listed valid download formats and `ANTRA_API_UPSTREAM_HOSTS` in error messages, and added `[--json]` to top-level usage. (#97)
- Emitted a stderr warning when CLI `search --source spotify` falls back to `apple` (keeping stdout clean) and populated single-track `metadata` table `url` from `resp.url`. (#98)

## 0.1.0 (2027-01-02)

### Added
- **Core API & CLI**: `antra serve`, `antra tunnel`, `antra search`, `antra metadata`, `antra download`, `antra version`, and `antra help` built purely in Blood.
- **System & middleware**: request IDs, CORS (`X-Request-ID` exposed, plus `Retry-After` on responses that include it), per-client sliding-window rate limiting on `/api/v1/*`, standardized error envelope, and health/status/config routes (30 native routes, 0 stubs).
- **Playlists & jobs**: CSV/M3U8/XSPF/JSON/TXT playlist export, multi-format multipart playlist import (`.json`, `.m3u`, `.m3u8`, `.csv`, `.xspf`, `.txt`; bounded at 1 MiB, 10,000 tracks, 50,000 lines; #93), job manager, optional snapshots (`ANTRA_JOBS_DIR`), and SSE event streaming.
- **Library & tagging**: root-confined organizer, duplicate/cleanup scans and write jobs, file inspection, FLAC/ID3v2.4/MP4 tag writing, sidecars, stash, and post-download hooks.
- **Lyrics & audio analysis**: synced-first lyrics waterfall (LRCLIB, lrc.red, LyricsPlus, boidu, optional Genius/Musixmatch keys) with TTML/LRC parsing and embedding; pure-Blood spectrogram PNG, ReplayGain 2.0, DSP/LUFS metrics, and audio verification.
- **Catalog, discovery & relay**: Apple iTunes and optional Spotify OAuth catalog search, artist search, discography, discovery charts/genres, regional availability, allowlisted artwork proxy (including `i.ytimg.com`), YouTube oEmbed track metadata, source resolver, and Range-capable mirror stream relay.
- **Tunnel orchestrator**: `antra tunnel` lifecycle, `cloudflared` supervision, URL extraction/verification, slot publishing, keepalive loop, and handoff workflow.
- **Repository & docs**: MIT `LICENSE` and `CHANGELOG.md` (#85), Dependabot config and GitHub issue templates (#84), `CONTRIBUTING.md` and `SECURITY.md` (#82), and `AGENTS.md` (#83, refreshed in #85).

### Changed
- Aligned reported version across `package.blood`, `antra version`, `/`, `/health`, `lyrics.USER_AGENT`, MusicBrainz default user-agent, and tagger provenance to `0.1.0` (`resolver.MIRROR_USER_AGENT` remains `"Antra/1.0"`). (#85)
- Removed `GET/POST /api/v1/suggest` completely; both now return `404 not_found`. (#89)
- Removed dead `"docs"` and `"openapi"` links from `GET /` (both routes return `404`). (#85)
- Replaced `"library_root"` with non-sensitive boolean `"library_configured"` on unauthenticated `GET /health` and `GET /api/v1/system/health`. (#85)
- Removed hardcoded deployment defaults (`API_BASE`, `TUNNEL_SLOT`, and `OLLAMA_MODEL`) so deployment-specific values must be configured explicitly via environment variables. (#85)
- Renamed internal `failed_placeholder()` helper in `src/jobs.blood` to `empty_failed_job()`. (#85)
- Upgraded pinned Blood toolchain from `0.0.22` to `0.0.30` with explicit pure-Blood `tls.Unaudited` wiring, updated `package.lock`, and `.NotPermitted` error mapping. (#95)
- Updated `CONTRIBUTING.md` with SHA-256 verification for the Blood `0.0.30` install script (matching CI).

### Fixed
- Set `Retry-After` header matching `details.retry_after_seconds` on `429` rate-limit responses and exposed it in `Access-Control-Expose-Headers` when CORS is active. (#88)
- Parsed Apple Music playlist `serialized-server-data` (`trackLockup`) metadata so `artists`, `artist_string`, `album`, and `artwork_url` are populated. (#90)
- Added public YouTube oEmbed resolution (allowlisting `i.ytimg.com` in artwork proxy) and centralized all Odesli (`api.song.link`) calls behind `ODESLI_API_KEY` with truthful `503 feature_unavailable` errors when unset. (#91)
- Closed `GET /api/v1/track/download` and CLI `download` parity gaps: `stream=true` fallback to `run_pipeline`, preserved enriched metadata/lyrics, `stream=false` HTTP Range `206`/`416`, `tidal_mirror` lossy/MIME fixes, header sanitization, and documented all 11 CLI `--source` values. (#92)
- Eliminated flaky `jobs` capacity test timeout in `src/jobs.blood` using `std.sync.Semaphore` handshake and `std.sync.WaitFlag.wait_timeout`. (#94)
- Fixed `.github/workflows/afterlife-tunnel.yml` schema failure (`runner.temp` in job-level `env:`), hardened `.github/workflows/ci.yml` with explicit permissions, SHA-pinned actions, and Blood installer SHA-256 verification, and removed unsafe `pull_request_target` + `secrets.PAT` coupling. (#84)
