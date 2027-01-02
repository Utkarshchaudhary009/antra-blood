# Contributing to antra-blood

Thank you for contributing. Keep changes focused, minimal, and verified locally.

## Stack and rules

- **Blood only** for the service, scripts, and tests. Do not add a Python or
  Node runtime for the service.
- Keep pull requests focused and scoped off up-to-date `main`.
- Update `README.md` if you change API routes, CLI flags, environment variables,
  or known limitations.
- Never commit secrets, API keys, tokens, or credentials. `/api/v1/system/config`
  must never return credential values.

## Local verification

Install the pinned Blood toolchain (`0.0.30`, matching CI and `package.lock`):

```sh
curl -fsSLO https://raw.githubusercontent.com/anomalyco/blood/v0.0.30/tools/install/install.sh
sh install.sh --version 0.0.30
export PATH="$HOME/.blood/bin:$PATH"
```

Run the full gate before pushing:

```sh
blood pkg fetch
blood check
blood lint
blood test
blood build --release -o ./antra
git diff --check origin/main...HEAD
```

## Pull requests

Use `.github/PULL_REQUEST_TEMPLATE.md`: state the problem, the fix, and a
`Verification:` line with the exact commands run.
