# Install, Upgrade And Remove

| Field | Value |
|-------|-------|
| Type | runbook |
| Audience | operators |
| Status | active |
| Source of truth | this document |
| Last reviewed | 2026-12-01 |

## Purpose

Install the personal MCP services on one machine, upgrade them to a newer release, or remove them. Upgrading is the install procedure run from the newer release.

## Preconditions

- Linux x86_64 with a running systemd user session, or Windows x64
- Network access to `github.com` and `pypi.org`
- Linux: `curl`, `tar`, `sha256sum`, `systemctl`
- Windows: an elevated PowerShell. Windows PowerShell 5.1 is enough
- No other process listens on the manifest ports. Stop any older copy of these servers first, including per-session copies that clients start themselves
- On WSL, the Windows host and WSL are separate machines for this purpose. Each runs its own install

## Inputs And Access

| Input | Default | Override |
|---|---|---|
| Google OAuth client | `~/.google-mcp/client_secret.json` | Import home |
| Gmail tokens | `~/.google-mcp/creds-gmail` | Import home |
| Calendar tokens | `~/.google-mcp/creds-calendar` | Import home |
| Naver account | `~/.naver-mcp/config.toml` | Import home |
| Import home | invoking user's home | `PERSONAL_MCP_IMPORT_HOME` on Linux, `-ImportHome` on Windows |
| Windows root | `%ProgramData%\personal-mcp` | `-Root` |

Inputs are read only on the first install of each server. Later runs keep the state the server already has.

## Procedure

### Linux

1. Download `personal-mcp-<version>.tar.gz` and `SHA256SUMS` from the release, then check the archive: `sha256sum -c --ignore-missing SHA256SUMS`
2. Extract it and run `./linux/install.sh` from the extracted directory as your normal user, without `sudo`
3. Read the final lines. Each server prints `ok` with its endpoint, or `FAIL` with the reason

### Windows

1. Download `personal-mcp-<version>.zip` and `SHA256SUMS`, then compare `Get-FileHash .\personal-mcp-<version>.zip` with the matching line
2. Extract it and open an elevated PowerShell in the extracted directory
3. Run `powershell -NoProfile -ExecutionPolicy Bypass -File .\windows\install.ps1`
4. Read the final lines as on Linux

### After the first install

1. Point clients at the endpoints: [client-setup.md](client-setup.md)
2. Sign in to any server that reported missing state: [google-oauth.md](google-oauth.md) for Google. For Naver, place `config.toml` in the reported state directory and rerun the installer
3. Once every client works through the endpoints, delete the original credential copies under the import home. The installer copied them and never reads them again

## Verification

- Linux: `systemctl --user status 'personal-mcp-*'` shows every unit `active (running)`
- Windows: `Get-Service personal-mcp-*` shows every service `Running`
- A client lists the server's tools and can call a read-only tool such as listing mail folders or calendars

## Rollback

To return to the previous release, run the installer from the previous release archive. State is kept across versions.

To remove the services:

1. Linux: `./linux/uninstall.sh`. Windows, elevated: `.\windows\uninstall.ps1`
2. Revert the client entries to whatever they used before
3. **Destructive:** adding `--purge` on Linux or `-Purge` on Windows also deletes the state directories, which hold the only refreshed copy of each token and the Naver password. Confirm the originals still exist before purging

## Failure Modes

| Symptom | Cause | Action |
|---|---|---|
| `FAIL ... not listening` | The server crashed at start, or another process holds the port | Read the server log in the log directory. Find the port holder with `ss -ltnp` or `Get-NetTCPConnection -LocalPort <port>` |
| `FAIL ... listening beyond 127.0.0.1` | A changed upstream default or a manual override in `env` | Restore the bind host in `servers.json` and rerun |
| `uv checksum mismatch` | Corrupted download or a tampered asset | Rerun. If it repeats, do not edit the checksum; report it |
| `systemd user session is not running` | Non-login shell on a host without lingering | `loginctl enable-linger $USER`, then log in again |
| Naver server exits with a DACL or ownership error on Windows | State files were edited or replaced from a non-elevated session | Rerun the installer; it resets ownership and ACLs |
| Google tools answer with an auth URL | No token or a revoked token | [google-oauth.md](google-oauth.md) |
