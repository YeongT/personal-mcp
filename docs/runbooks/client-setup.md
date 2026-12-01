# Client Setup

| Field | Value |
|-------|-------|
| Type | runbook |
| Audience | operators |
| Status | active |
| Source of truth | this document |
| Last reviewed | 2026-12-01 |

## Purpose

Point each agent client at the shared endpoints so it connects to the running services instead of starting its own server processes.

## Preconditions

- The installer reported `ok` for every server on this machine
- Each client runs on the same machine as the services. On WSL with bridged networking, Windows clients cannot reach WSL's `127.0.0.1`; configure each side against its own install

## Inputs And Access

Endpoint per server, from `servers.json`:

| Client name | URL |
|---|---|
| `google-gmail` | `http://127.0.0.1:18100/mcp` |
| `google-calendar` | `http://127.0.0.1:18200/mcp` |
| `naver-mail` | `http://127.0.0.1:9557/mcp` |

Keep the client names exactly as listed. Clients derive tool names from them, and permission allowlists match on those tool names.

## Procedure

Replace any existing `command`-based entry with the same name. Leftover `env` blocks from the old entries hold paths or secrets the client no longer needs; remove them.

### Claude Code

For each server, at user scope:

```bash
claude mcp remove <client-name> -s user
claude mcp add --transport http --scope user <client-name> <url>
```

### opencode

In the global `opencode.json`, under the `mcp` key:

```json
"google-gmail": { "type": "remote", "url": "http://127.0.0.1:18100/mcp" }
```

### Codex

In `config.toml`:

```toml
[mcp_servers.google-gmail]
url = "http://127.0.0.1:18100/mcp"
```

## Verification

- Claude Code: `claude mcp get <client-name>` shows `Connected`
- opencode: `opencode mcp list` shows the server as connected
- Any client: a new session lists the server's tools. Sessions opened before the change keep their old configuration until they restart

## Rollback

Restore the previous entries. If the services stay installed, an old `command`-based entry and the service will compete for the same port at sign-in time; uninstall the services or keep only one of the two.

## Failure Modes

| Symptom | Cause | Action |
|---|---|---|
| Connection refused | Service stopped | Check the service status per [install.md](install.md) |
| Tools missing in an open session | Session predates the change | Start a new session |
| Windows client cannot connect to a WSL install | Bridged WSL networking isolates loopback | Install on Windows as well |
