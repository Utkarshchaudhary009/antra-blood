# antra-blood

Blood-native rewrite of the Antra API and its Cloudflare quick-tunnel workflow.

## Rules

- Use Blood for the service, scripts, and tests. Never add a Python or Node runtime for the service.
- Keep pull requests focused off up-to-date `main`. Never push directly to `main`.
- Never push red or unverified work. `blood check`, `blood lint`, `blood test`, and `blood build` must pass before pushing.
- Follow `.github/PULL_REQUEST_TEMPLATE.md`: state the problem, the fix, and a `Verification:` line with the exact commands run.
- Update `README.md` when changing API routes, CLI flags, environment variables, or known limitations.
- Keep secrets out of the repository, tests, and logs. `/api/v1/system/config` never returns credentials, and `/health` must not leak host filesystem paths.

## Toolchain & lint notes

- Pinned toolchain: Blood `0.0.22` (matching CI and `package.lock`).
- Toolchain docs: `blood guide`, `blood guide std`, `blood --help`.
- The `.blood` store is local and ignored; `package.lock` pins the `http` dependency graph.
- `blood-lint.json` keeps `{"allow": ["unwired_export"]}` because library/API helpers and inline test fixtures are currently exported in single-file modules (`src/*.blood`). Narrow this suppression only after separating inline tests and test fixtures from production exports.
