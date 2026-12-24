# antra-blood

Blood-native rewrite of the Antra API (TubeLens `afterlife/`) and its tunnel workflow.

## Rules

- Use Blood for the service, scripts, and tests. Never add a Python or Node runtime for the service.
- Work only on planned work in `TODO/plan.md`. Unplanned ideas go to `TODO/ideas.md`.
- Never push red or unverified work. `blood check`, `blood lint`, `blood test` and `blood build` must pass.
- One task is one PR off up-to-date `main`; tick its checkbox in `TODO/plan.md` in the same PR.
- The PR body states the problem, the fix, and a `Verification:` line with the exact commands run.
- `main` is protected by convention: only bootstrap the empty repository; every later change lands by PR.
- Keep secrets out of the repository and out of logs. `/api/v1/system/config` never returns credentials.
- Record choices and verification evidence in `decisions.tsv` (TSV: step, decision, why, evidence, verdict).

## Toolchain

- Blood toolchain docs: `blood guide`, `blood guide std`, `blood --help`.
- The `.blood` store is local and ignored; `package.lock` pins the `http` dependency.
