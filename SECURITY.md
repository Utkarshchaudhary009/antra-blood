# Security Policy

## Reporting a vulnerability

Please do **not** open a public GitHub issue for security vulnerabilities.
Report vulnerabilities privately through GitHub Security Advisories for
`Utkarshchaudhary009/antra-blood`, including steps to reproduce and potential
impact.

## Security boundaries

- `/api/v1/system/config` never returns credential values; secrets are exposed
  by name/presence only.
- Outbound HTTP requests enforce exact HTTPS host allowlists, redirect caps,
  response-size limits, and timeouts.
- Library file access and writes are confined to `ANTRA_LIBRARY_ROOT`, and
  mutating endpoints require `ANTRA_ALLOW_WRITES` to be explicitly enabled.
- Blood `pkg/http` TLS support is experimental; terminate production TLS at a
  trusted reverse proxy or tunnel rather than exposing raw service credentials
  directly.
- Never commit API keys, tokens, credentials, or logs containing secrets.
