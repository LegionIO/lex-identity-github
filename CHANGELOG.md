# Changelog

## [0.1.0] - 2026-04-07

### Added
- Initial release: GitHub App identity provider for LegionIO
- `resolve` — returns machine identity from GitHub App ID when credentials are present
- `provide_token` — issues GitHub App installation token via RS256 JWT exchange
- `normalize` — canonical name normalization (lowercase, replace invalid chars with underscore)
- Self-contained JWT generation (RS256) and HTTP token exchange — no dependency on lex-github
- `renewable: false` — installation tokens re-issued on each call, not renewed
- Settings: `app_id`, `private_key` (PEM string or file path), `installation_id`, `api_url`
- ENV fallbacks: `GITHUB_APP_ID`, `GITHUB_PRIVATE_KEY`, `GITHUB_INSTALLATION_ID`
- Top-level delegation methods (`provider_name`, `provider_type`, `facing`) for extension registration
