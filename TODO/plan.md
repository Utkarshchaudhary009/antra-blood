# Plan

Definition of done: the public repo `Utkarshchaudhary009/antra-blood` contains a Blood package that
builds the `antra` binary and serves the Antra API contract: core system routes with exact JSON
shapes, request context/CORS/rate limiting/error envelope, playlists, jobs, library scans, and
truthful feature status for engine features still being ported. The tunnel workflow logic is Blood
code with unit tests, and a GitHub Actions workflow runs it without Python or Node for the service.
`blood check`, `blood lint`, `blood test`, and `blood build` pass, and a live smoke run proves the
binary answers HTTP requests. Parity gaps are listed explicitly in the README.

## Delivery rules

Every phase below is exactly one PR off up-to-date `main`, small enough to write, review, and merge
inside one hour. Phases are ordered; do not start a phase until its dependencies are merged.

Mandatory gate for every phase PR:

- Branch from latest `main`; change only the files listed in the phase (plus inline Blood tests in
  those listed `.blood` files, the checkbox tick, and one `decisions.tsv` row). Tick the phase
  checkbox in the same PR.
- `blood check`, `blood lint`, `blood test`, and `blood build` all pass. Paste the exact commands
  and test counts in the PR body.
- Every new behavior has a Blood test that asserts observable behavior (CLI exit code, HTTP
  status, headers, exact JSON shape, emitted file bytes), including at least one error or edge
  case. No test asserts private helpers.
- Re-read the diff for: silent error swallowing, unchecked indexes/None, unbounded memory or disk,
  missing timeouts, path traversal, SSRF, CRLF/header injection, secret leakage in responses or
  logs, flaky sleeps, and Python/Node runtime creep.
- No Python or Node runtime is added for the service, scripts, or tests. No secrets in repo,
  fixtures, logs, or responses; `/api/v1/system/config` never returns credentials.
- PR body states Problem, Fix, and `Verification: <exact commands and results>`.
- Target at most ~300 changed lines and ~1 hour. If a phase grows past that, split it into smaller
  PRs and add the split as new phases before implementation.

## Milestones

- [x] M0: Bootstrap docs, plan, ideas, and decision trail on `main`.
- [ ] M1: Blood package scaffold, config, and CLI.
- [ ] M2: HTTP core: JSON, errors, request context, CORS, rate limit, system routes.
- [ ] M3: Playlist formats, export, and import in Blood.
- [ ] M4: Jobs manager and job routes.
- [ ] M5: Native library duplicate/cleanup scans and file inspection.
- [ ] M6: Feature-status table and truthful 503 `feature_unavailable` stubs.
- [ ] M7: Blood tunnel workflow orchestrator (`antra tunnel`), tests, and GitHub Actions workflow.
- [x] M8: README, parity matrix, live smoke verification, and final audit.
- [ ] M9: Native catalog search, track metadata, and download/stream relay (promoted from `TODO/ideas.md`).
- [ ] M10: Working backend parity for the download engine/sources, metadata enrichment/tagging,
  library organizer, catalog/discovery/availability/artwork, lyrics, and analyzer (six phases).

## Phase breakdown (one PR per phase)

### M1 — Package scaffold, config, CLI

- [x] P01: Blood package scaffold.
  - Scope: `package.blood` with `antra.main.main` entry and locked `http` dependency in
    `package.lock`; `.gitignore` entries for `.blood/` and `target/`; stub entrypoint that prints
    usage and exits 0. Files: `package.blood`, `package.lock`, `src/main.blood`, `.gitignore`.
  - Verify: `blood build` produces the `antra` binary; running it with no args and with `--help`
    exits 0 and prints usage; package resolves from the lockfile without network.

- [x] P02: Config module environment parsing.
  - Scope: `Settings` struct and env helpers for engine path, library root (`~` expanded), writes
    flag parsing (`1/true/yes/on`), CORS list, rate limit, artwork bytes, timeouts, payload defaults,
    and artwork host allowlist defaults matching Antra `config.py`. Files: `src/config.blood`.
  - Verify: unit tests for defaults, empty/whitespace env, boolean variants, invalid ints falling
    back, comma-list trimming, and `~` expansion; exact default allowlist and limits asserted.

- [x] P03: CLI command dispatch and port resolution.
  - Scope: dispatch `serve`, `tunnel`, `version`/`--version`, `help`/`--help`/`-h`; unknown command
    prints usage to stderr and exits 2; port precedence `--port N` > `PORT` > `ANTRA_API_PORT` >
    `8080` with range validation and invalid-value fallback. Files: `src/main.blood`.
  - Verify: tests for each command exit code and output, port precedence matrix, and invalid
    `--port` (empty, non-digit, overflow, 0, >65535) fallback. Bind-failure behavior is tested in
    P16.

- [x] P04: Non-secret config snapshot.
  - Scope: one serializer producing the `/api/v1/system/config` field set (engine path, library
    root, allow writes, rate limit, max artwork bytes, CORS origins, opencode model or null) and no
    credential field. Files: `src/config.blood`, `src/jsonutil.blood`.
  - Verify: test sets every secret env var (`OPENCODE_SERVER_PASSWORD`, `OLLAMA_API_KEY`, any
    token/cookie) to sentinel values and asserts output contains none of them and has exactly the
    expected keys.

### M2 — HTTP core and system routes

- [x] P05: JSON utility module.
  - Scope: builders/serializers for object, array, string, integer, boolean, and null values with
    deterministic key order and correct JSON escaping. Files: `src/jsonutil.blood`.
  - Verify: golden-byte tests for nested objects/arrays, empty containers, unicode, control
    characters, quotes, backslashes, and nulls; parse-back round trips.

- [x] P06: Error taxonomy and envelope.
  - Scope: `AppError` variants with exact status/code pairs (`bad_request` 400, `unsafe_request`
    400, `forbidden` 403, `not_found` 404, `method_not_allowed` 405, `rate_limited` 429,
    `upstream_error` 502, `engine_unavailable` 503, `feature_unavailable` 503, `internal_error`
    500) and envelope `{"error":{"code","message","details"},"request_id"}`; `details` is null
    unless supplied. Files: `src/errors.blood`.
  - Verify: table-driven test asserting bytes, status, and `details: null` or supplied value for
    every variant, plus custom code/status override path.

- [x] P07: Request ID handling.
  - Scope: accept incoming `X-Request-ID` only when non-empty, trimmed, <=128 bytes, and free of
    CR/LF; otherwise generate a unique id; echo the id on success and every error response. Files:
    `src/app.blood`.
  - Verify: tests for accepted custom id, rejected blank/overlong/CRLF ids generating a fresh one,
    uniqueness across concurrent requests, and header present on 200/400/404/405/429/500.

- [x] P08: CORS layer.
  - Scope: apply configured origins (default `*`), expose `X-Request-ID`, allow all methods and
    headers, no credentials, and answer `OPTIONS` preflight with an empty body. Files:
    `src/app.blood`.
  - Verify: tests for default wildcard, explicit origin allowlist match/mismatch, preflight status
    and headers, and `X-Request-ID` exposure on error responses.

- [x] P09: Sliding-window rate limiter core.
  - Scope: per-key 60-second sliding window with configurable limit, pruning expired hits, and
    retry-after seconds rounded up to at least 1. Files: `src/app.blood`.
  - Verify: unit tests with injected clock for under-limit pass, exact-limit rejection, expiry
    recovery, retry-after rounding, and cap floor when configured limit <= 0.

- [x] P10: Rate-limit middleware integration.
  - Scope: enforce limiter on `/api/v1/*` except health routes; never limit `/health`; emit 429
    through the error envelope with `retry_after_seconds` details. Files: `src/app.blood`.
  - Verify: integration test sending limit+1 requests returns 429 envelope and `X-Request-ID`;
    health endpoint remains 200 past the limit; limiter state isolated per client key.

- [x] P11: Router skeleton and method dispatch.
  - Scope: method/path registration and dispatch with centralized 404 `not_found` and 405
    `method_not_allowed` envelopes, both `details: null`. Files: `src/app.blood`.
  - Verify: tests for known path wrong method (405 with `method_not_allowed`, `details: null`),
    unknown path (404 `not_found`), trailing-slash behavior, HEAD/OPTIONS handling, and
    `X-Request-ID` on every error.

- [x] P12: Root route.
  - Scope: `GET /` returning `name`, `version`, `docs`, `openapi`, and `health` with exact values
    from config. Files: `src/app.blood`.
  - Verify: exact JSON body assertion plus content-type and request-id header; rate-limit behavior
    recorded and tested.

- [x] P13: Health routes.
  - Scope: shared health payload for `GET /health` and `GET /api/v1/system/health`: status `ok`
    when engine available else `degraded`, version, engine status object, writes enabled, resolved
    library root. Files: `src/app.blood`, `src/features.blood`.
  - Verify: tests with engine path missing (404-free degraded response) and present feature state;
    exact key set and types; no rate limit applied.

- [x] P14: System status route.
  - Scope: `GET /api/v1/system/status` returning `engine_path`, `engine_found`, overall
    `available`, and per-feature map. Files: `src/app.blood`, `src/features.blood`.
  - Verify: exact JSON shape tests for missing engine path, partial feature availability, and all
    unavailable; booleans are real JSON booleans and paths are not rewritten.

- [x] P15: System config route and secret regression test.
  - Scope: `GET /api/v1/system/config` wired to P04 snapshot with rate limiting. Files:
    `src/app.blood`.
  - Verify: live request test asserts exact keys, `opencode_model: null` when unset, configured
    model when set, and absence of sentinel secrets in raw response bytes and logs.

- [x] P16: Server entry lifecycle.
  - Scope: `antra serve [--port]` binds host service, reports bind error as stderr message and exit
    1, and shuts down cleanly on termination without stack traces. Files: `src/main.blood`,
    `src/app.blood`.
  - Verify: test binds occupied port and asserts exit 1/no secret output; integration test starts
    server on ephemeral port, checks `GET /health`, and stops it without orphan process.

- [x] P17: Live HTTP smoke harness in Blood.
  - Scope: Blood integration test that builds/runs the binary and exercises `/`, `/health`,
    `/api/v1/system/health`, `/api/v1/system/status`, `/api/v1/system/config`, a 404, and a 429
    with exact status/JSON/header assertions. Files: test file under `src/` or `tests/` per Blood
    test layout.
  - Verify: the harness passes against the built binary; deliberately breaking one JSON key makes
    it fail (confirmed once, then restored).

### M3 — Playlists

- [x] P18: Playlist formats route.
  - Scope: `GET /api/v1/playlists/formats` returning `{"formats":["csv","m3u8","xspf","json","txt"]}`
    in that exact order. Files: `src/playlist.blood`, `src/app.blood`.
  - Verify: exact body bytes test, rate-limit application, and request-id header.

- [x] P19: Playlist request model and validation.
  - Scope: validated export request (tracks payload, format, optional `save_path`) and helper for
    common track fields; malformed body or unknown format returns 400 `bad_request`. Files:
    `src/playlist.blood`.
  - Verify: tests for empty track list, missing fields, unknown format, non-object body, oversized
    input rejection, and accepted minimal payload.

- [x] P20: CSV exporter.
  - Scope: deterministic header and row order, RFC-style quoting for commas/quotes/newlines/unicode.
    Files: `src/playlist.blood`.
  - Verify: golden-byte tests with empty list, special characters, windows newlines, and unicode;
    parse-back or exact string assertions.

- [x] P21: M3U8 exporter.
  - Scope: `#EXTM3U` header, `#EXTINF` duration/title/artist formatting, path/URL lines with stable
    ordering and safe escaping. Files: `src/playlist.blood`.
  - Verify: golden-byte tests for local paths, remote URLs, missing duration defaults, and special
    characters in metadata.

- [x] P22: XSPF exporter.
  - Scope: valid XML document with namespace, title, track list, location, title/creator fields, and
    XML escaping. Files: `src/playlist.blood`.
  - Verify: golden output parsed with a strict XML check or exact bytes for `&<>"'`, unicode, empty
    playlist, and track ordering.

- [x] P23: JSON and TXT exporters.
  - Scope: stable JSON structure for playlist payload and human-readable TXT lines; empty playlist
    behavior defined. Files: `src/playlist.blood`.
  - Verify: golden-byte tests for both formats, unicode, missing optional fields, and JSON round
    trip of exported bytes.

- [x] P24: Playlist export route and file-safety rules.
  - Scope: `POST /api/v1/playlists/export`: return download with correct content type and
    Content-Disposition filename for inline export; for `save_path`, enforce library-root
    confinement, filename sanitization, and `allow_writes` gate. Files: `src/playlist.blood`,
    `src/app.blood`.
  - Verify: tests for all five formats' content types/filenames, traversal path rejected with 400
    `unsafe_request`, writes disabled returns 403 `forbidden`, writes enabled writes only inside
    root, and failed write does not leave temp file.

- [x] P25a: Playlist import parsing and normalization.
  - Scope: multipart file extraction and Antra JSON playlist normalization. Files:
    `src/playlist.blood`.
  - Verify: tests for valid payload, non-JSON, wrong top-level type, empty tracks, extra fields,
    unicode, and malformed multipart cases.

- [x] P25b: Playlist import route.
  - Scope: `POST /api/v1/playlists/import` returning normalized import response. Files:
    `src/app.blood`.
  - Verify: tests for valid payload, missing file part, non-JSON, wrong top-level type, empty
    tracks, extra fields, unicode, and exact error envelopes.

### M4 — Jobs

- [x] P26: Job model and public representation.
  - Scope: job fields (`id`, `name`, `status`, timestamps, duration seconds rounded to 3 decimals,
    result, error), terminal status set, and snapshot serialization. Files: `src/jobs.blood`.
  - Verify: unit tests for queued/running/succeeded/failed public JSON exact keys, duration
    rounding with injected timestamps, and terminal predicate.

- [x] P27: Bounded job manager.
  - Scope: in-process executor with worker limit, bounded retained history (default 200), FIFO
    eviction order, unique alphanumeric job ids, and failure capture. Files: `src/jobs.blood`.
  - Verify: tests for success/failure result recording, keep limit eviction, order preservation,
    safe id charset, and concurrent submissions not losing jobs.

- [x] P28: Job snapshot persistence.
  - Scope: optional jobs directory writes snapshots atomically via temp file + replace; load
    snapshots for cross-worker reads; ignore corrupt files and reject unsafe ids; eviction is one
    shared `keep` policy derived from the persisted creation order (not per-worker state), so the
    globally oldest snapshot is the only file deleted and a worker never removes a job another
    worker still lists as retained. Files: `src/jobs.blood`.
  - Verify: tests for persist/reload round trip, temp file cleanup, corrupt snapshot skipped,
    traversal-like job id rejected, directory disabled path leaving no files, and a long run past
    `keep` jobs asserting snapshot file count stays <= `keep` with evicted files removed; a
    multi-worker test shares one store directory between two managers, prunes past `keep`, then
    asserts both load the same retained set and no retained job's snapshot disappeared.

- [x] P29: List jobs route.
  - Scope: `GET /api/v1/jobs` returning list payload with stable ordering and public job objects.
    Files: `src/jobs.blood`, `src/app.blood`.
  - Verify: exact JSON shape for empty list, multiple jobs with different statuses, and ordering
    after eviction; rate limit and request id present.

- [x] P30: Get job route.
  - Scope: `GET /api/v1/jobs/{job_id}` returning full job status object, 404 envelope for unknown
    id, and validation for malformed ids. Files: `src/jobs.blood`, `src/app.blood`.
  - Verify: tests for existing job, terminal job, missing id, non-alphanumeric id, and snapshot-only
    job loaded from disk.

- [x] P31: Job events SSE route.
  - Scope: `GET /api/v1/jobs/{job_id}/events` with SSE headers, event frames for status updates,
    terminal event and stream close, and 404 for unknown ids. Files: `src/jobs.blood`,
    `src/app.blood`.
  - Verify: test reads frames for a completed job, checks content type, event name/data JSON, no
    secret/error leakage, and missing-job envelope; timing-free via injected job state.

### M5 — Library scans and file inspection

- [x] P32: Path confinement helper.
  - Scope: accept optional requested root, default to settings library root, expand `~`, resolve
    symlinks, and reject any path outside root or unresolvable path as `unsafe_request`. Files:
    `src/config.blood`, `src/library.blood`.
  - Verify: table tests for default root, subdir, absolute escape, `..` traversal, prefix-sibling
    confusion (e.g. `/music-evil`), symlink pointing outside root, and empty string.

- [x] P33: Duplicate album scan.
  - Scope: `GET /api/v1/library/duplicates/albums` deterministic grouping/report JSON for duplicate
    album folders under confined root. Files: `src/library.blood`, `src/app.blood`.
  - Verify: fixture tree test asserts exact group count, sorted paths matching Antra v2.0.0
    `{artist, album, canonical, duplicates}` (sizes live on `/library/cleanup/candidates`),
    repeated request stability, empty root behavior, and root confinement error.

- [x] P34: Duplicate song scan.
  - Scope: `GET /api/v1/library/duplicates/songs` deterministic duplicate audio report (keyed by
    metadata/signature as defined in Antra) matching Antra v2.0.0 `{identity, title, artist,
    canonical, duplicates}` (sizes live on `/library/cleanup/candidates`). Files:
    `src/library.blood`, `src/app.blood`.
  - Verify: fixture tree golden JSON for duplicates, non-duplicates, nested dirs, and unreadable
    file handling; second call yields identical bytes.

- [x] P35: Cleanup candidates scan.
  - Scope: `GET /api/v1/library/cleanup/candidates` reporting reclaimable cache/temp candidates
    matching Antra v2.0.0 `{"root","count","candidates":[{"path","kind","size_bytes"}]}`
    deterministically (aggregate `reclaimable_bytes` helper ready for P36 dry-run). Files:
    `src/library.blood`, `src/app.blood`.
  - Verify: fixture tree tests for candidate filters, empty tree, nested dirs, size sum, sorted
    output, and confinement error.

- [x] P36: Library write job routes.
  - Scope: `POST /api/v1/library/dedupe/albums`, `/dedupe/songs`, and `/cleanup` returning 202
    JobAccepted with job id, default `dry_run=true`, requiring writes enabled for destructive
    execution. Executes synchronously in-process per P27 because Blood 0.0.22 has no detached
    thread/closure spawn API (`std.thread`); completed jobs are immediately pollable at `poll_url`
    and `events_url`. Files: `src/library.blood`, `src/jobs.blood`, `src/app.blood`.
  - Verify: tests for dry-run default (no files touched), writes disabled non-dry-run returns 403,
    writes enabled executes and job finishes with report, invalid root rejected before enqueue.

- [x] P37: File inspect happy path.
  - Scope: `POST /api/v1/files/inspect` request validation, confined stat, and sidecar/taggable
    summary with the stable Antra key set (embedded tag/art fields added in P37b/P37c). Files:
    `src/library.blood`, `src/app.blood`.
  - Verify: request body validation tests, sidecar present/absent exact key-set tests, route
    relative/absolute path tests, and exact missing-path/non-audio error envelopes.

- [x] P37b: Embedded FLAC and ID3 inspect flags.
  - Scope: populate embedded artwork, lyrics, synced lyrics, album, title and artist in the file
    inspect summary for FLAC and MP3 matching Antra. Files: `src/library.blood`.
  - Verify: FLAC/ID3 fixtures assert exact inspect JSON for present/absent artwork, lyrics, synced
    lyrics and metadata; files over 256 KiB still yield tags from the bounded prefix.

- [x] P37c: Embedded MP4/M4A inspect flags.
  - Scope: populate embedded artwork, lyrics, album, title and artist in the file inspect summary
    for M4A and MP4 matching Antra. Files: `src/library.blood`.
  - Verify: MP4 fixture asserts exact inspect JSON for artwork, lyrics and metadata.

- [x] P38: File inspect safety edges.
  - Scope: missing file 404, outside-root/traversal 400 `unsafe_request`, directory instead of
    file 400, oversize/unreadable file handled without panic. Files: `src/library.blood`.
  - Verify: table-driven tests for each case, asserting status, code, and no path leakage outside
    root; large sparse fixture does not get fully loaded.

- [x] P39: Unported file feature stubs.
  - Scope: `POST /api/v1/files/analyze`, `/files/lyrics`, and `/files/tag` return 503
    `feature_unavailable` with truthful reason; tag checks writes-disabled first or matches Antra
    order. Files: `src/features.blood`, `src/app.blood`.
  - Verify: tests assert exact status/envelope for each route, malformed body still rejected as
    400 where Antra does, and no subprocess/engine call occurs.

- [x] P40: Library/files traversal regression suite.
  - Scope: single table-driven regression over every library/file route attempting traversal,
    symlink escape, absolute outside root, and null/empty root. Files: tests only.
  - Verify: every route returns 400 `unsafe_request` (or documented equivalent) with no file
    access side effect; test fails if one route bypasses confinement.

### M6 — Feature status and ported-later stubs

- [x] P41: Feature registry table.
  - Scope: exact 12 feature keys and labels from Antra `_FEATURE_MODULES`, native set (`playlist`,
    `library`, `cleanup`), and unavailable reason logic. Files: `src/features.blood`.
  - Verify: unit tests assert exact key set/order, native predicates per key, and reason strings
    for unported vs partially ported (`files`) vs unknown.

- [x] P42: Feature map and flags JSON.
  - Scope: `feature_map` (`available`, plus `error` only when unavailable) and flat `feature_flags`
    serializers. Files: `src/features.blood`, `src/jsonutil.blood`.
  - Verify: exact JSON shape tests for native, unavailable, and partially ported features; ensure
    no extra keys and deterministic ordering.

- [x] P43: Catalog feature stubs.
  - Scope: 503 `feature_unavailable` responses for `GET /api/v1/search`,
    `/api/v1/artists/search`, `/api/v1/discography`, `/api/v1/discovery`, and
    `/api/v1/discovery/genres`. Files: `src/app.blood`, `src/features.blood`.
  - Verify: tests for each route's exact envelope and reason, rate-limit application, request id,
    and no outbound network call.

- [x] P44: Metadata, download, and suggest stubs.
  - Scope: 503 `feature_unavailable` stubs for `GET /api/v1/track/metadata`, `/api/v1/artwork`,
    `/api/v1/track/download`, `/api/v1/availability`, and `GET/POST /api/v1/suggest`. Files:
    `src/app.blood`, `src/features.blood`.
  - Verify: tests for each route, including input validation order where applicable, exact envelope,
    and no SSRF/network attempt even with crafted URLs.

- [x] P45: Routing precedence and unported surface audit.
  - Scope: verify stubs cover every Antra route not natively ported, wrong methods return 405
    `method_not_allowed`, unknown paths 404, and record intentionally omitted
    `/docs`/`/openapi.json` in the route inventory test (or provide them truthfully). Files:
    `src/app.blood`, `TODO/ideas.md` if deferred.
  - Verify: route inventory test enumerates every method/path from Antra contract and asserts
    native/stub/404 classification and omission list match the checked-in inventory; README parity
    is reconciled separately in P56/P57.

### M7 — Tunnel workflow

- [x] P46: Tunnel config parsing.
  - Scope: env-driven tunnel settings (API base, slot, token, GitHub token/repo/workflow/ref,
    local port, cloudflared path, log/url files, attempt/poll/backoff/keepalive timing) with safe
    defaults matching the workflow. Files: `src/tunnel.blood`.
  - Verify: tests for defaults, env overrides, invalid numeric fallback/bounds, and a redaction
    test proving tokens never appear in debug output or errors.

- [x] P47: Tunnel URL extraction.
  - Scope: parse `https://<subdomain>.trycloudflare.com` from cloudflared logs, rejecting malformed
    hosts and handling multiple occurrences. Files: `src/tunnel.blood`.
  - Verify: edge-case tests for prefix/suffix text, multiple URLs, hyphens/dots rules, lookalike
    domains, missing scheme, and absence returning none.

- [x] P48: Throttle and backoff classification.
  - Scope: detect Cloudflare 429 log variants and classify retryable vs terminal publish/readiness
    outcomes with configured backoff. Files: `src/tunnel.blood`.
  - Verify: tests for `status 429`, `status code: 429`, non-429 errors, and backoff delay sequence
    with injected clock/configuration.

- [x] P49: Slot publisher.
  - Scope: publish tunnel URL once to `POST {api_base}/api/v1/tunnel-url` for configured slot with
    auth header; skip when token absent; retry/backoff on throttle; never republish on keepalive.
    Files: `src/tunnel.blood`.
  - Verify: stub-client tests asserting method/path/body/headers, publish-once across loop
    iterations, skip outcome, retry count on 429, and failure outcome without secret logging.

- [x] P50: Local readiness and tunnel verification.
  - Scope: poll local service health until ready and probe tunnel URL until 2xx, with bounded
    attempts and injectable sleep/client. Files: `src/tunnel.blood`.
  - Verify: tests for immediate ready, delayed ready, timeout exhausted, non-2xx tunnel responses,
    and exact retry count/interval; no real network or wall-clock sleep.

- [x] P51: Keepalive loop.
  - Scope: keep session alive for configured iterations/interval, track consecutive dead checks
    against threshold, and exit with meaningful code without republishing. Files:
    `src/tunnel.blood`.
  - Verify: injected-clock tests for healthy full run, dead-threshold exit, early failure path,
    and zero republish calls; wall-clock independence.

- [x] P52: Next-run workflow dispatch.
  - Scope: dispatch `workflow_dispatch` to GitHub API with repo/workflow/ref payload and auth,
    making dispatch failure non-fatal after URL publication. Files: `src/tunnel.blood`.
  - Verify: stub-client tests for exact URL/method/body/headers, missing token/repo skip, API error
    handling that still keeps tunnel alive, and no token in logs.

- [x] P53: Cloudflared process lifecycle.
  - Scope: spawn cloudflared with quick-tunnel args and log capture path, extract URL from log
    file, and tear down process on exit/error. Files: `src/tunnel.blood`.
  - Verify: fake-cloudflared script test (fixture binary, no network) writes URL log and exits;
    assert args, extracted URL, cleanup on success/failure, and no orphan process.

- [x] P54: `antra tunnel` command wiring.
  - Scope: connect config, spawn, readiness, publish, dispatch, and keepalive; allow HTTP/private
    IPs only inside tunnel subcommand via injected client policy while `serve` keeps strict host
    policy; require needed env with clear exit codes. Files: `src/main.blood`, `src/tunnel.blood`.
  - Verify: unit tests use stub client; E2E fake-cloudflared run exits 0, captures URL artifact,
    publishes once, and missing-required-env exits non-zero with actionable message.

- [x] P55: GitHub Actions tunnel workflow rewrite.
  - Scope: replace Python/Node workflow steps with Blood install + build + `antra tunnel`
    background supervision, URL artifact upload, concurrency cancel, timeout, pinned action refs,
    no secrets in logs. Files: `.github/workflows/afterlife-tunnel.yml`.
  - Verify: parse YAML with the runner's pre-installed Ruby (`ruby -ryaml -e ...`, validation
    only) or `actionlint`; do not install or invoke Python/Node. `git grep` proves no
    setup-python/npm/node/opencode steps; manual dry-run job dispatch documented as remaining
    live check.

### M8 — Docs, parity, final audit

- [x] P56: README and parity matrix.
  - Scope: document CLI (`antra serve`, `antra tunnel`, `antra version`), environment table
    (non-secret defaults), endpoint table, error envelope, and explicit parity gaps (search,
    metadata, stream/download, lyrics, tagger, loudness, suggest, multi-worker scaling). Files:
    `README.md`.
  - Verify: read-through against `src/config.blood` defaults and route inventory; secret scan of
    README; every stubbed feature appears in gaps with its 503 behavior.

- [x] P57: Contract diff and final verification PR.
  - Scope: compare every route/method/status/JSON shape against Antra source/tests; fix remaining
    mismatches in small follow-ups or record them in README; run full gate and live smoke; update
    `decisions.tsv` with final evidence and tick M8. Files: `README.md`, `TODO/plan.md`,
    `decisions.tsv`, fixes as needed.
  - Verify: `blood check`, `blood lint`, `blood test`, `blood build`; start `antra serve` and
    curl the full route matrix with assertions; tunnel fake-cloudflared E2E; `git grep` secret
    scan; PR body Verification line lists exact commands and observed results.

### M9 — Search, metadata, and download/stream relay

Upstream reference (`anandprtp/antra` @ `88503658` and `afterlife/app/`):
- **Search** (`service.search_catalog`, `service.search_artists`) tries Spotify only when
  configured (`spotify_sp_dc` Partner GraphQL, then OAuth Web API `client_id`/`client_secret`) and
  always falls back to Apple's unauthenticated iTunes Search API. Every row reports its actual
  `source` and a comparable `match_score`.
- **Metadata** (`service.fetch_playlist_tracks`) in upstream Python dispatches by URL host: Apple
  (`music.apple.com`), Amazon, Tidal/Qobuz/Deezer, YouTube Music, or Spotify (optional metadata
  proxy, OAuth client, then public `SpotFetch`/web page fallback plus iTunes release-year fill).
  M9 below scopes Blood-native metadata to Apple Music/iTunes lookup and Spotify OAuth Web API
  (leaving proxy/`SpotFetch` scraping out of M9).
- **Download/stream** (`SourceResolver` + `afterlife/app/streaming.py`): Spotify is search and
  metadata **only** — it never serves downloadable audio. Audio is resolved through a priority
  waterfall across configured mirror/source adapters (`tidal_mirror`/`qobuz_mirror` →
  `amazon`/`apple`/`hifi` → `deezer_mirror`/`soulseek` → `jiosaavn` → `youtube`, with 30s
  rate-limit cooldown and `FALLBACK_FLOOR = 0.60`). `stream=true` relays plain
  `GET {base}/api/stream/{id}` bytes only for `apple`, `qobuz_mirror`, and `tidal_mirror` with
  native formats and safe forwarded headers (`Range`, `Accept-Ranges`, `Content-Length`,
  `Content-Range`, `ETag`, `Last-Modified`, `Cache-Control`).

- [x] P58: Upstream HTTP client & SSRF-safe outbound policy.
  - Scope: injectable `UpstreamHttp` service, live `ClientFetch` adapter (HTTPS-only by default,
    explicit host allowlist, connect/read timeouts, bounded response bytes, no redirect loops), and
    stub layer for offline tests; no credentials logged. Files: `src/upstream.blood`,
    `src/config.blood`.
  - Verify: unit tests for host allowlist enforcement, scheme rejection (`http://`, `file://`),
    loopback/private-IP refusal, response size cap, timeout mapping to `upstream_error` (502), and
    secret-free error messages.

- [x] P59: Search match scoring and normalized catalog models.
  - Scope: `CatalogItem` and `TrackMetadata` structs matching Antra response fields (`source`,
    `url`, `title`, `artists`, `artist_string`, `album`, `duration_ms`, `artwork_url`, `isrc`,
    `match_score`), plus deterministic `search_match_score` and `duration_close` helpers mirroring
    `antra/utils/matching.py`. Files: `src/catalog.blood`.
  - Verify: table-driven tests for exact/remix/cover/collab scoring, duration gates, JSON golden
    shapes, and deterministic ordering with tie-breakers.

- [x] P60: Apple iTunes public catalog search.
  - Scope: query `https://itunes.apple.com/search` (no auth) for `song`, `album`, and `artist`
    kinds, normalize into `CatalogItem` rows with `source: "apple"`, and wire
    `GET /api/v1/search` and `GET /api/v1/artists/search` for Apple queries (plus honest fallback
    when Spotify is unconfigured). Retires the P43 503 stubs for both routes and updates the P45
    route inventory test (14 → 12 stubs) and P43 assertions in the same PR. Files:
    `src/catalog.blood`, `src/app.blood`, `src/features.blood`.
  - Verify: stub-client tests for song/album/artist JSON decoding, empty/malformed upstream JSON
    → 502 `upstream_error`, `limit` bounds (1..100), `match_score` ordering, and `source` reporting.

- [x] P61: Optional Spotify OAuth catalog search.
  - Scope: env-gated `SPOTIFY_CLIENT_ID` / `SPOTIFY_CLIENT_SECRET` / `SPOTIFY_MARKET` token cache
    (client-credentials flow; never logged or exposed in `/system/config`), Spotify track/album/
    artist search, and automatic fallback to Apple iTunes when credentials are absent, 401/403, or
    429 (honestly returning `source: "apple"`). Files: `src/catalog.blood`, `src/config.blood`,
    `src/app.blood`.
  - Verify: stub-client tests for token fetch/caching/expiry, Spotify song/album/artist parsing,
    401/429 fallback to Apple with `source: "apple"`, and sentinel-secret absence from responses
    and logs.

- [x] P62: Track metadata resolver (Apple & Spotify URLs).
  - Scope: URL host router supporting Apple Music/iTunes lookup (`music.apple.com`) and Spotify
    track/album/playlist URLs via OAuth Web API when configured; when Spotify credentials are unset,
    return truthful 503 `feature_unavailable` (metadata proxy and `SpotFetch`/web-page scraping are
    explicitly out of M9 scope). Include iTunes release-year fill for missing years, normalize to
    `MetadataResponse`, retire P44's `/api/v1/track/metadata` stub, and update the P45 route
    inventory test (12 → 11 stubs). Files: `src/catalog.blood`, `src/app.blood`.
  - Verify: stub-client tests for Apple single/album lookup, Spotify track/album/playlist
    normalization, missing-year iTunes fill, unsupported host 400 `bad_request`, and missing Spotify
    creds returning a truthful error envelope.

- [x] P62b: Synced-first lyrics provider waterfall (`POST /api/v1/files/lyrics`).
  - Scope: Blood-native lyrics fetcher mirroring `antra/utils/lyrics.py` free providers via
    `UpstreamHttp` — LRCLIB exact (with/without album), search, and simplified title, `lrc.red`
    ISRC lookup, and LyricsPlus fallback (`lyricsplus.binimum.org`, `lyricsplus.prjktla.my.id`).
    Word-level tag flattening, synced-first selection, plausibility checks (min 3 timed lines,
    30s overrun gate, 15s duration tolerance), safe ISRC validation, and exact `LyricsResponse`
    (`plain`, `synced`, `has_timing`, `line_count`). Adds free lyrics hosts to default
    `ANTRA_API_UPSTREAM_HOSTS`, retires the P39 `/api/v1/files/lyrics` stub, and updates the P45
    route inventory test (11 → 10 stubs). Files: `src/lyrics.blood`, `src/config.blood`,
    `src/app.blood`.
  - Verify: unit/stub tests for request parsing, word-tag stripping, synced-first fallback past
    plain-only LRCLIB, transport-error host skip to LyricsPlus, overrun rejection, and live local
    `antra serve` curl checks against real providers before PR creation.

- [x] P63: Source resolver waterfall and mirror configuration.
  - Scope: env-driven mirror/endpoint configuration (no hardcoded third-party credentials or
    private hosts in repo), `SourceAdapter` registry, priority tiers matching `resolver.py`,
    `FALLBACK_FLOOR = 0.60`, per-adapter 30s 429 cooldown with injected clock, and
    `can_stream_source(source, format)` format matrix matching `afterlife/app/streaming.py`.
    Files: `src/resolver.blood`, `src/config.blood`.
  - Verify: stub-adapter tests for tier priority ordering, floor rejection of wrong covers/remixes,
    429 cooldown rotation and recovery, and exact streamable source/format matrix (Apple ALAC/AAC,
    Qobuz FLAC, Tidal FLAC/AAC; Deezer/MP3 rejected for raw relay).

- [x] P64: Stream target builder and `/api/v1/track/download` relay.
  - Scope: map resolved `(TrackMetadata, adapter, result)` to a validated upstream
    `GET {base}/api/stream/{id}` target gated by P63's `can_stream_source(source, format)` matrix
    (strict mirror host allowlist, no SSRF, only `X-API-Key`/`User-Agent`/`Accept` sent upstream).
    Wire `GET /api/v1/track/download` with the `stream` query flag (`true` relays 200/206 bytes
    with `Range` and safe headers `Accept-Ranges`, `Content-Length`, `Content-Range`, `ETag`,
    `Last-Modified`, `Cache-Control`, plus sanitized `Content-Disposition`; `stream=false` or any
    non-relayable source/format returns truthful 503 `feature_unavailable` until local `ffmpeg`
    transcoding/tagging is ported). Retire P44's `/api/v1/track/download` stub and update the P45
    route inventory test (10 → 9 stubs; plan text originally said 11 → 10). Files:
    `src/resolver.blood`, `src/app.blood`.
  - Verify: stub-client tests for `stream=true` 200/206 relay headers, filename sanitization,
    stripped cookies/caller headers, host-allowlist rejection on crafted mirror URLs, non-relayable
    source/format and `stream=false` returning truthful 503, and 502/503 when no mirror is
    configured or all fail.

- [x] P65: CLI commands for search, metadata, and download.
  - Scope: add `antra search <query>`, `antra metadata <url>`, and `antra download <url>`
    subcommands reusing the Blood catalog/resolver modules with clear exit codes, `--source`,
    `--kind`, `--format`, `--limit`, and `-o` output path safety checks. Files: `src/main.blood`,
    `src/catalog.blood`, `src/resolver.blood`.
  - Verify: CLI tests with stub upstream layer for JSON/table output, safe `-o` path handling (no
    overwrite/traversal surprises), missing-argument exit 2, and unconfigured-source exit 1.

- [x] P66: Live opt-in smoke test & parity update for search/metadata/download.
  - Scope: flip `native: true` on the **existing** `search` and `metadata` entries in the fixed
    12-key `src/features.blood` registry (do not add, remove, or reorder keys; update P41/P42
    assertions in the same PR), update README parity matrix and `decisions.tsv`, and verify an
    opt-in network smoke check against Apple iTunes public search (skipped in offline default tests).
    Files: `src/features.blood`, `README.md`, `TODO/plan.md`, `decisions.tsv`.
  - Verify: `blood check`, `blood lint`, `blood test`, `blood build`; documented live Apple
    search probe output and explicit remaining gaps (Deezer decryption, YouTube/yt-dlp,
    ffmpeg transcode/tag embedding, Spotify `sp_dc` Partner GraphQL).

### M10 — Working backend parity (six capability phases)

Upstream reference: `anandprtp/antra` @ `88503658` (backend engine, sources, organizer, tagger,
lyrics, analyzer) and `afterlife/app/` (HTTP contract). Desktop UI, themes, player, account
screens, queue UI, podcast/My Library app flows, packaging, and AI `suggest` are explicitly out
of scope; only backend capabilities usable through the HTTP API, CLI, and library files are kept.

**M10 definition of done (applies to every phase below):**

- Each phase lands a **working** implementation of its capability, not a no-op, mock, or
  `503 feature_unavailable` placeholder for its target surface. Every target stub is retired in
  the phase that implements it, relevant keys in the fixed 12-key `src/features.blood` registry
  are flipped to `native: true` (updating P41/P42 assertions in the same PR), and the P45 route
  inventory test is updated in the same PR.
- No phase adds Python, Node, or any other service runtime. Pure Blood implementations are
  preferred; if a phase requires an optional external tool (e.g. `ffmpeg`/`ffprobe`, `fpcalc`)
  or credentials, it must detect availability explicitly, return an actionable truthful error
  when absent, and never fabricate analysis, transcoding, or tag results.
- Every phase has Blood tests asserting observable behavior on real or synthetic fixtures
  (emitted bytes, file headers, tag round-trips, JSON shapes, status codes, error paths), plus
  an opt-in live smoke check for network-facing behavior. Follow the delivery rules above:
  if a phase would exceed ~300 changed lines or ~1 hour, split it into sub-phases (e.g. P67a,
  P67b) **before** implementation while keeping these six capability areas intact.

- [x] P67: Download engine and source adapters (working end-to-end non-streaming pipeline).
  - Scope: extend `src/resolver.blood` and add `src/download.blood` implementing
    resolve → download → validate → transcode → tag → organize with retries, bounded disk/memory,
    atomic writes, cross-source fallback, and per-adapter reliability stats. Expand env-gated
    allowlisted source adapters beyond `apple`/`qobuz_mirror`/`tidal_mirror` to cover Amazon,
    Deezer mirror, JioSaavn, YouTube/yt-dlp, Soulseek/slskd, direct Qobuz/Tidal, and `hifi`
    pool where credentials/endpoints are configured (no bundled secrets or private hosts).
    Implement priority tiers, same-tier rotation, 30s 429 cooldown, `FALLBACK_FLOOR = 0.60`,
    highest bit-depth/sample-rate selection, strict Qobuz 24-bit mode, explicit-version
    preference, output formats (`source`, `flac`, `alac`, `m4a`, `aac`, `mp3`, `lossless-16`,
    `lossless-24`, `alac-16`, `alac-24`), lossless-chain protection against fake lossless,
    and post-download verification (duration/size/container/truncation checks, FLAC decode
    probe, Chromaprint/`fpcalc` preview fingerprint comparison when available). Wire
    `GET /api/v1/track/download` with `stream=false`/absent to produce a real file and
    `antra download` to use the same pipeline; stream relay from P64 stays intact.
    Files: `src/resolver.blood`, `src/download.blood`, `src/config.blood`, `src/app.blood`,
    `src/main.blood`.
  - Verify: fixture/stub tests for each output format and adapter tier (exact emitted bytes or
    probed codec/sample rate, fallback on 429/failure, floor rejection, strict-format refusal),
    validation failure and truncation detection, bounded/temporary-file cleanup, secret-free
    errors, and an opt-in live configured-mirror download smoke test.

- P68 split into three ordered PRs before implementation so each sub-phase stays focused and
  independently reviewable:

- [x] P68a: Core auto-tagger, real FLAC/ID3/MP4 tag writing, text transforms, and `POST /api/v1/files/tag`.
  - Scope: add `src/tagger.blood` with full `TagData`, `TagOptions` (per-tag toggles, date
    rendering, legacy ID3v1 option, cover max-byte/size guard, text transforms: casing,
    album-version stripping, dedupe artists, featured artists, separator, Various Artists,
    provenance toggle), and `TagResult` (tagged flag, fields written/skipped, failures, container).
    Write real tags into FLAC/Vorbis (all comments + `PICTURE` type 6 + `LYRICS`/`SYNCEDLYRICS` +
    provenance), ID3v2.4 (replacing existing ID3v2/ID3v1 tags, full frames + `APIC` + `USLT` +
    `SYLT` parsed from LRC + `TXXX` provenance + optional ID3v1 128-byte footer), and MP4/M4A
    (`moov/udta/meta/ilst` with `©nam`, `©ART`, `©alb`, `aART`, `trkn`, `disk`, `©day`, `©gen`,
    `©wrt`, freeform `----` atoms for label/ISRC/barcode/ISWC/provenance, `covr`, `©lyr`, and
    `stco`/`co64` chunk-offset adjustment when `moov` precedes `mdat`). Support confined atomic
    retagging of existing files without redownloading, wire `POST /api/v1/files/tag` (keeping
    `ANTRA_ALLOW_WRITES` and library-root confinement enforced), integrate `antra.tagger` into
    P67's `src/download.blood`, flip `tagger` to `native: true` in `src/features.blood` (keeping
    the fixed 12-key order and updating P41/P42 assertions), and retire the `/api/v1/files/tag`
    503 stub (updating P45 route inventory: 23 → 24 native, 9 → 8 stubs).
    Files: `src/tagger.blood`, `src/library.blood`, `src/download.blood`, `src/app.blood`,
    `src/features.blood`.
  - Verify: synthetic FLAC/MP3/MP4 fixture round-trips read back through `/api/v1/files/inspect`
    and binary tag verification asserting every written tag, cover and plain/synced lyric bytes,
    ID3v1 footer, MP4 `stco`/`co64` adjustment, retag replacement (no duplicate tags), per-tag
    toggles, text transforms, 403 writes-disabled, traversal/symlink/missing/non-audio errors, and
    P67 download pipeline integration.

- [ ] P68b: Overwrite recovery stash, sidecar generation, and safe post-download hook.
  - Scope: extend `src/tagger.blood` (and wire into `src/app.blood` / `src/download.blood`) with
    bounded overwrite recovery stash (backup + restore on write/tag failure + cleanup), sidecar
    generation (`.lrc`, `.txt`, `.cue`, `.nfo`, `.json`, cover art, `.m3u`) using confined atomic
    writes, and safe post-download hook argv templating (no shell interpolation, allowlisted
    placeholder tokens, explicit timeout).
    Files: `src/tagger.blood`, `src/download.blood`, `src/config.blood`, `src/app.blood`.
  - Verify: unit and route tests for stash backup/rollback on injected write failure, exact sidecar
    bytes and confinement, and hook argv expansion/rejection/timeout safety.

- [ ] P68c: Metadata enrichment (broader URL extraction, paging, ISRC/genre/disc-total, query flags).
  - Scope: extend `src/catalog.blood`, `src/config.blood`, and `src/app.blood` with broader URL
    extraction (Apple playlists, Amazon, Tidal, Qobuz, Deezer, YouTube Music, SoundCloud, Odesli,
    MusicBrainz, Spotify `sp_dc` Partner GraphQL / web-page fallback), large playlist/album
    paging, ISRC cache/enrichment, Deezer/MusicBrainz genre fill, album/disc-total enrichment,
    and actually apply `fetch_lyrics` / `enrich_album_data` query flags on
    `/api/v1/track/metadata` and `/api/v1/track/download`.
    Files: `src/catalog.blood`, `src/config.blood`, `src/app.blood`, `src/resolver.blood`.
  - Verify: stub tests for each URL host/parser, playlist/album paging, ISRC/genre/disc-total
    enrichment, `fetch_lyrics`/`enrich_album_data` flag application, secret-free Spotify `sp_dc`
    handling, and opt-in live metadata probe.

- [ ] P69: Library organizer and maintenance (working naming, identity index, state).
  - Scope: extend `src/library.blood` with template-based single-track, album-track, and folder
    naming across all 13 tokens (`{title}`, `{artist}`, `{album_artist}`, `{album}`, `{year}`,
    `{track}`, `{disc}`, `{genre}`, `{composer}`, `{isrc}`, `{codec}`, `{bitrate}`, `{quality}`),
    multi-disc modes (prefix, 101/201 offset, track-only, disc folders), track padding,
    illegal-character/whitespace policies, flat-library root, conflict modes (`skip`,
    `overwrite`, `tag_only`, rename), persistent identity index keyed by ISRC/track ID/title+artist
    for pre-download duplicate prevention and smart-dedup vs full-albums mode, `.antra_state.json`
    state tracking, playlist folder storage/renumbering/orphan pruning, `.m3u` manifest rewriting,
    and sidecar move/delete lifecycle during dedupe and organize operations. Use P67/P68's
    download and tag results as the organizer's inputs while preserving root confinement.
    Files: `src/library.blood`, `src/config.blood`, `src/app.blood`.
  - Verify: deterministic template rendering tests for all tokens and disc/conflict modes,
    identity-index rebuild and smart-dedup moving sidecars and rewriting `.m3u`, path traversal
    and symlink escape rejection, dry-run vs write behavior, and restart persistence tests.

- [ ] P70: Catalog, discovery, availability, and artwork proxy (working HTTP surfaces).
  - Scope: add `src/discovery.blood` and extend `src/catalog.blood` to implement artist
    discography grouped by release type with paging (Apple, Amazon, Spotify with `sp_dc`
    fallback), discovery charts/home feed and genre facets (Apple plus optional Spotify),
    regional album availability lookup (markets, label, UPC, confirmed track counts), and
    `GET /api/v1/artwork` proxy with size rewrite for Apple thumbnails, host allowlist,
    image content-type validation, bounded bytes, timeout, and 24h cache. Extend URL metadata
    extraction to Amazon/Tidal/Qobuz/Deezer/YouTube hosts; retire the `discography`,
    `discovery`, `availability`, and artwork stubs and flip those three feature keys to
    `native: true`.
    Files: `src/discovery.blood`, `src/catalog.blood`, `src/config.blood`, `src/app.blood`,
    `src/features.blood`.
  - Verify: stub/live tests for discography grouping and paging, discovery genres/charts,
    availability market counts, artwork exact JPEG/PNG bytes and size rewrite, cache hit/miss,
    and rejection of disallowed hosts, non-image content types, oversized responses, and malformed
    upstream JSON (502 `upstream_error`); update P45 route inventory (9 → 4 stubs).

- [ ] P71: Complete lyrics waterfall and lyric embedding (working provider chain).
  - Scope: extend `src/lyrics.blood` beyond the free P62b chain with boidu, Apple mirror lyrics
    (TTML → LRC), Deezer mirror lyrics, optional Genius/Musixmatch API keys, and a bounded
    lyrics cache; add LRC lint/validation/stripping, embedded and sidecar lyric reading,
    synced-first plausibility checks, and integration with P68 tag embedding and `.lrc`/`.txt`
    sidecar writing. Flip `lyrics` to `native: true` and keep `POST /api/v1/files/lyrics`
    returning the exact `LyricsResponse` shape with truthful empty results.
    Files: `src/lyrics.blood`, `src/config.blood`, `src/app.blood`, `src/features.blood`,
    `src/tagger.blood`.
  - Verify: fixture/stub tests for TTML conversion, word-tag flattening, overrun rejection,
    provider failover, cache hit/miss, credential gating and secret-free errors, embedded/sidecar
    lyric round-trip into tagged fixtures, plus an opt-in live provider smoke check.

- [ ] P72: Analyzer, ReplayGain, and audio verification (working measurements).
  - Scope: add `src/analyzer.blood` implementing real spectrogram PNG generation, peak/RMS dBFS,
    true peak dBTP, integrated LUFS, loudness range (LRA), frequency cutoff detection, quality
    badges (`Fake Lossless`, `Likely Transcode`, `Suspect Quality`), and batch analysis; add
    ReplayGain 2.0 track/album measurement and `REPLAYGAIN_*` tag writing through P68's tagger;
    wire Chromaprint/`fpcalc` fingerprint comparison against 30s store previews and FLAC decode
    probe/truncation/size/duration checks. Wire `POST /api/v1/files/analyze`, flip `files` and
    `loudness` to `native: true`, and retire the last analyzer stub (leaving only `suggest`).
    Files: `src/analyzer.blood`, `src/tagger.blood`, `src/config.blood`, `src/app.blood`,
    `src/features.blood`.
  - Verify: synthetic sine/sweep/noise fixture tests asserting deterministic dominant frequency,
    bounded RMS/LUFS values, PNG header/dimensions, cutoff and quality-badge decisions,
    ReplayGain tag round-trips, and pass/fail verification on truncated or corrupt files;
    explicit actionable error when optional external tools are absent; update P45 route inventory
    (4 → 2 stubs) and README parity matrix.
