# Service Contract

| Field | Value |
|-------|-------|
| Type | technical-design |
| Audience | maintainers / operators / reviewers |
| Status | active |
| Source of truth | this document |
| Last reviewed | 2026-12-01 |

## Requirement

A person who uses several agent clients — Claude Code, opencode, Codex — on one machine needs their mail and calendar MCP servers available to all of them, without each client session starting its own copy of every server. Each server must run once, start with the machine or the login session, restart when it fails, and be reachable only from the same machine.

The same server set must be installable on Linux and on Windows from a release archive by running one script, and upgradable by running the script from a newer release.

## Contract

### Manifest

`servers.json` defines the server set. Each entry has these fields:

| Field | Meaning |
|---|---|
| `id` | Short name. Names the state and log directories |
| `service` | Service name on both platforms. On Windows it is also the virtual account `NT SERVICE\<service>` |
| `display_name` | Human-readable service name |
| `client_name` | MCP server name that client configs use. Tool names derive from it, so it does not change across releases |
| `project` | Directory under `servers/` whose `pyproject.toml` and `uv.lock` define the environment |
| `command` | Console script inside that environment |
| `args` | Command arguments |
| `port` | TCP port on `127.0.0.1` |
| `env` | Environment for the process |
| `import` | State to copy on first install. Keys are names inside the state directory, values are source paths where `~` is the import home |

`args` and `env` values expand three placeholders: `{port}`, `{state}` and `{logs}`. Values use `/`; the Windows installer converts expanded paths to `\`.

`toolchain.json` pins the Python minor version, the `uv` version with a SHA-256 per platform asset, and the WinSW version with its SHA-256.

`VERSION` holds the release version as `X.Y.Z`. A release tag is `vX.Y.Z`, optionally with a prerelease suffix, and its numeric part equals `VERSION`.

### Environments

Each directory under `servers/` is a uv virtual project with `package = false`. Its `pyproject.toml` pins the upstream server to one exact version and `requires-python` to one minor version. `uv.lock` pins every transitive dependency with file hashes. Installers run `uv sync --frozen`, so an install either reproduces the lock exactly or fails.

Servers that share a `project` share one environment.

### Network

- Every server binds `127.0.0.1` on its manifest port. Binding any other address is a contract violation, and the installers fail verification if they observe one
- Ports are fixed. There is no fallback to a neighbouring port
- Google OAuth redirects to `http://localhost:<port>/oauth2callback`. The OAuth client must list that URI for every Google server port
- The endpoint is `/mcp` over streamable HTTP. There is no MCP-level authentication; the boundary is the loopback interface

### Linux layout

| Path | Contents | Mode |
|---|---|---|
| `$XDG_DATA_HOME/personal-mcp` | `uv`, managed Python, environments | user |
| `$XDG_STATE_HOME/personal-mcp/<id>` | Imported credentials, tokens, attachments | `0700`, files `0600` |
| `$XDG_STATE_HOME/personal-mcp/logs/<id>` | Server logs | `0700` |
| `$XDG_CONFIG_HOME/systemd/user/<service>.service` | Generated unit | user |

`PERSONAL_MCP_DATA` and `PERSONAL_MCP_STATE` override the first two roots. Units run with `Restart=on-failure`, `UMask=0077` and `NoNewPrivileges=yes`, and are enabled for `default.target`.

### Windows layout

The Windows installer has not completed a run on any machine yet. Everything below is its intended contract until the install smoke workflow passes.

Everything lives under one root, `%ProgramData%\personal-mcp` by default.

| Path | Owner | Access |
|---|---|---|
| root | Administrators | Inheritance removed. Administrators and SYSTEM full control. Every service account gets read attributes, read permissions and synchronize on this folder only |
| `app` | Administrators | Adds read and execute for every service account. Holds `uv`, Python, environments, WinSW |
| `logs\<id>` | Administrators | Adds modify for that server's account only |
| `state` | Administrators | Inherits from root. Every service account gets read attributes, read permissions and synchronize on this folder only |
| `state\<id>` and every item under it | that server's account | Inheritance removed on every item. That account, Administrators and SYSTEM full control |

- No path under `app` grants write access to Everyone, Authenticated Users or Users. The installer reads the ACLs back and fails if one does
- Each service runs as `NT SERVICE\<service>` with an unrestricted service SID. It has no password and no access to user profiles
- `state\<id>` is owned by the service account with a protected DACL on every item. `mcp-email-server` refuses to read its configuration otherwise, because it rejects files that another principal owns or can write
- `mcp-email-server` opens every directory on the path to its configuration to read its owner and DACL, so each service account needs those rights on the root and on `state`. `CreateFile` always requests synchronize, so read attributes and read permissions alone are denied
- `TEMP` and `TMP` point at `state\<id>\tmp`
- WinSW wraps each server, restarts it 10 seconds after a failure and starts it automatically at boot

### Import

On install, each `import` entry is copied into the state directory if the target does not exist yet. An existing target is never overwritten, so tokens refreshed by a running server survive reinstalls. A missing source is reported and skipped; the server then starts without that state and asks for sign-in.

The import home is the invoking user's home by default. `PERSONAL_MCP_IMPORT_HOME` on Linux and `-ImportHome` on Windows override it.

The original files are left in place.

### Installer behaviour

- Installing is idempotent. Rerunning applies the current manifest, replaces generated unit or service definitions, and restarts every server
- Windows services are stopped before environments are synced, because running executables lock their files
- Downloads are checked against `toolchain.json` before use. A mismatch aborts the install
- The installer ends by checking that every manifest port listens on `127.0.0.1` only and answers an MCP `initialize` request with HTTP 200, and exits non-zero otherwise
- Uninstalling removes services and environments and keeps state. `--purge` on Linux and `-Purge` on Windows also remove state

### Versioning

The release version follows SemVer from the point of view of someone who installed a previous release.

| Change | Part |
|---|---|
| Upstream patch release, dependency security update | PATCH |
| New server, new installer parameter, new upstream tools | MINOR |
| Changed port, service name, `client_name`, parameter name, or removed upstream tool | MAJOR |

Before `1.0.0`, breaking changes raise MINOR.

## Boundary

- Installing, upgrading and removing on a machine → [runbooks/install.md](../runbooks/install.md)
- Client configuration → [runbooks/client-setup.md](../runbooks/client-setup.md)
- Google OAuth client and first sign-in → [runbooks/google-oauth.md](../runbooks/google-oauth.md)
- Raising pinned versions and cutting a release → [runbooks/release.md](../runbooks/release.md)
- Tool behaviour and account semantics belong to the upstream servers
