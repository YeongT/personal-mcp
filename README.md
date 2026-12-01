# personal-mcp

Runs the MCP servers that connect to your personal accounts — mail and calendar — as one long-lived local service per server, so every agent client shares one process instead of spawning its own copy per session.

It wraps upstream servers without modifying them. This repository owns the version set, the service definitions, the filesystem permissions and the client wiring. Requests from clients go straight to each server; nothing here sits in the request path.

| Server | Upstream package | Service | Endpoint |
|---|---|---|---|
| Gmail | `workspace-mcp` | `personal-mcp-gmail` | `http://127.0.0.1:18100/mcp` |
| Google Calendar | `workspace-mcp` | `personal-mcp-calendar` | `http://127.0.0.1:18200/mcp` |
| Naver Mail | `mcp-email-server` | `personal-mcp-naver-mail` | `http://127.0.0.1:9557/mcp` |

Every endpoint listens on `127.0.0.1` only and has no MCP-level authentication. Any process running on the same machine can call it.

## Platforms

| Platform | Runs as | Installed by |
|---|---|---|
| Linux x86_64, including WSL | systemd user units under your account | `linux/install.sh` |
| Windows x64 | Windows services, one virtual account per server | `windows/install.ps1` from an elevated PowerShell |

Both installers download a pinned `uv`, verify its checksum, and install each server from a hash-locked lock file. Nothing else needs to be installed beforehand.

## Quick start

Linux:

```bash
./linux/install.sh
```

Windows, from an elevated PowerShell:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\windows\install.ps1
```

The installer copies existing credentials from `~/.google-mcp` and `~/.naver-mcp` on the first run, then prints one line per server. Rerunning it upgrades in place and keeps the state already imported.

Then point your clients at the endpoints. The runbooks cover that, plus first sign-in and upgrades.

## Documentation

See [docs/README.md](docs/README.md).

## License

MIT. The upstream servers carry their own licenses and are downloaded from PyPI at install time, not redistributed here.
