# Plan

Definition of done: the public repo `Utkarshchaudhary009/antra-blood` contains a Blood package that
builds the `antra` binary and serves the Antra API contract: core system routes with exact JSON
shapes, request context/CORS/rate limiting/error envelope, playlists, jobs, library scans, and
truthful feature status for engine features still being ported. The tunnel workflow logic is Blood
code with unit tests, and a GitHub Actions workflow runs it without Python or Node for the service.
`blood check`, `blood lint`, `blood test`, and `blood build` pass, and a live smoke run proves the
binary answers HTTP requests. Parity gaps are listed explicitly in the README.

## Milestones

- [x] M0: Bootstrap docs, plan, ideas, and decision trail on `main`.
- [x] M1: Blood package scaffold (`package.blood` + locked `http` dependency) and config module.
- [x] M2: Error envelope, request context (request id, CORS, rate limit) and system routes.
- [x] M3: Playlist formats/export/import in Blood.
- [x] M4: Jobs manager and job routes.
- [x] M5: Native library duplicate/cleanup scans and file stat inspection.
- [x] M6: Feature-status engine table + 503 feature_unavailable stubs for ported-later features.
- [x] M7: Blood tunnel workflow orchestrator (`antra tunnel`) with tests + GitHub Actions workflow.
- [ ] M8: README, parity matrix, live smoke verification, PR, and `main` merge.
