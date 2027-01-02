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
(
  tmp="$(mktemp)" &&
  trap 'rm -f "$tmp"' EXIT &&
  curl -fsSL --retry 3 --max-time 120 \
    https://raw.githubusercontent.com/anomalyco/blood/v0.0.30/tools/install/install.sh \
    -o "$tmp" &&
  printf '%s  %s\n' "aa370ee4ec5204e7c76273840e27af55ca55a72f8171f29de323aae0ad6a2a6e" "$tmp" |
    { if command -v sha256sum >/dev/null 2>&1; then sha256sum -c -; else shasum -a 256 -c -; fi; } &&
  sh "$tmp" --version 0.0.30
) && export PATH="$HOME/.blood/bin:$PATH"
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
