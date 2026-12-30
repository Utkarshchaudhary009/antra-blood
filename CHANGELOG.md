# Changelog

All notable changes to `antra-blood` are documented here.

## Unreleased

### Changed
- Aligned reported version across `package.blood`, `antra version`, `/`, `/health`, `lyrics.USER_AGENT`, MusicBrainz default user-agent, and tagger provenance to `0.1.0` (`resolver.MIRROR_USER_AGENT` remains `"Antra/1.0"`).
- Removed dead `"docs"` and `"openapi"` links from `GET /` (both routes return `404`).
- Replaced `"library_root"` with non-sensitive boolean `"library_configured"` on unauthenticated `GET /health` and `GET /api/v1/system/health`.
- Removed hardcoded deployment defaults (`API_BASE`, `TUNNEL_SLOT`, and `OLLAMA_MODEL`) so deployment-specific values must be configured explicitly via environment variables.
- Renamed internal `failed_placeholder()` helper in `src/jobs.blood` to `empty_failed_job()`.
- Added MIT `LICENSE`, `CHANGELOG.md`, and refreshed `AGENTS.md` / `README.md` (Dependabot config and GitHub issue templates added in companion PR #84).

### Fixed (companion PR #84)
- Fixed `.github/workflows/afterlife-tunnel.yml` schema failure caused by referencing `runner.temp` in job-level `env:`.
- Hardened `.github/workflows/ci.yml` with explicit permissions, SHA-pinned actions, Blood installer SHA-256 verification, and simplified test timeout configuration.
- Removed unsafe `pull_request_target` + `secrets.PAT` cross-repo workflow coupling.

## 0.1.0 (Initial Blood-native rewrite)

- **Core API & CLI**: `antra serve`, `antra tunnel`, `antra search`, `antra metadata`, `antra download`, `antra version`, and `antra help` built purely in Blood.
- **System & middleware**: request IDs, CORS, per-client sliding-window rate limiting on `/api/v1/*`, standardized error envelope, health/status/config routes (30 native routes; `GET/POST /api/v1/suggest` return `503 feature_unavailable`).
- **Playlists & jobs**: CSV/M3U8/XSPF/JSON/TXT playlist export, multipart JSON import, job manager, optional snapshots (`ANTRA_JOBS_DIR`), and SSE event streaming.
- **Library & tagging**: root-confined organizer, duplicate/cleanup scans and write jobs, file inspection, FLAC/ID3v2.4/MP4 tag writing, sidecars, stash, and post-download hooks.
- **Lyrics & audio analysis**: synced-first lyrics waterfall (LRCLIB, lrc.red, LyricsPlus, boidu, optional Genius/Musixmatch keys) with TTML/LRC parsing and embedding; pure-Blood spectrogram PNG, ReplayGain 2.0, DSP/LUFS metrics, and audio verification.
- **Catalog, discovery & relay**: Apple iTunes and optional Spotify OAuth catalog search, artist search, discography, discovery charts/genres, regional availability, allowlisted artwork proxy, source resolver, and Range-capable mirror stream relay.
- **Tunnel orchestrator**: `antra tunnel` lifecycle, `cloudflared` supervision, URL extraction/verification, slot publishing, keepalive loop, and handoff workflow.
