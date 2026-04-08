# lex-identity-github

**Parent**: `/Users/miverso2/rubymine/legion/CLAUDE.md`

## Purpose

Phase 6 LegionIO identity provider for GitHub App machine identity. Issues GitHub App installation tokens via RS256 JWT exchange at boot. Self-contained — no dependency on `lex-github`.

**GitHub**: https://github.com/LegionIO/lex-identity-github
**Gem**: `lex-identity-github`
**Version**: 0.1.0
**License**: MIT

## File Map

| Path | Purpose |
|------|---------|
| `lib/legion/extensions/identity/github.rb` | Entrypoint — requires version/settings/identity, declares extension flags and delegation methods |
| `lib/legion/extensions/identity/github/identity.rb` | Provider contract: `resolve`, `provide_token`, `normalize` + private JWT/HTTP helpers |
| `lib/legion/extensions/identity/github/settings.rb` | Default settings with ENV fallbacks |
| `lib/legion/extensions/identity/github/version.rb` | VERSION constant |

## Key Design Decisions

- `renewable: false` — GitHub installation tokens must be re-issued, not renewed. LeaseRenewer skips this provider.
- `private_key` accepts PEM string or file path (resolved in `resolve_private_key`)
- JWT payload: `iat - 60` (backdate 60s for clock skew), `exp = iat + 600` (10min)
- `canonical_name` = `normalize("github-app-#{app_id}")` — uses underscore substitution
- Top-level module delegates `provider_name`/`provider_type`/`facing` to `Identity` — satisfies extension registration without duplicating `resolve`
