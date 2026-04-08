# lex-identity-github

LegionIO identity provider for GitHub App machine identity. Issues GitHub App installation tokens via RS256 JWT exchange. Phase 6 provider — loads at boot, resolves before other extensions.

## What it does

- Resolves a `kind: :machine` identity from a GitHub App ID and private key
- Issues GitHub App installation tokens via the GitHub REST API
- Self-contained: carries its own JWT generation and HTTP call code — no dependency on `lex-github`

## Configuration

```json
{
  "identity": {
    "github": {
      "app_id": "12345",
      "private_key": "/run/secrets/github-app.pem",
      "installation_id": "67890",
      "api_url": "https://api.github.com"
    }
  }
}
```

Or via environment variables:

```bash
GITHUB_APP_ID=12345
GITHUB_PRIVATE_KEY="-----BEGIN RSA PRIVATE KEY-----\n..."
GITHUB_INSTALLATION_ID=67890
```

`private_key` accepts either a PEM string or a file path.

## Provider contract

| Attribute | Value |
|-----------|-------|
| `provider_name` | `:github` |
| `provider_type` | `:service` |
| `facing` | `:machine` |
| `priority` | `70` |
| `trust_weight` | `50` |
| `capabilities` | `[:credentials, :outbound_auth]` |
| `renewable` | `false` — tokens re-issued, not renewed |

## License

MIT
