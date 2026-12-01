# Documentation

| Document | Owns |
|---|---|
| [spec/01-service-contract.md](spec/01-service-contract.md) | Manifest fields, ports and binding, filesystem layout and permissions per platform, import and installer behaviour, versioning |
| [runbooks/install.md](runbooks/install.md) | Installing, upgrading and removing on one machine |
| [runbooks/client-setup.md](runbooks/client-setup.md) | Pointing Claude Code, opencode and Codex at the endpoints |
| [runbooks/google-oauth.md](runbooks/google-oauth.md) | The Google OAuth client, redirect URIs and sign-in |
| [runbooks/release.md](runbooks/release.md) | Raising pinned versions and publishing a release |

`servers.json`, `toolchain.json` and the lock files under `servers/` are the source of truth for versions, ports and environments. Documents describe them and do not repeat their values beyond what a procedure needs.
