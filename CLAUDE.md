# personal-mcp

Packages upstream MCP servers that reach personal accounts as one local service per server, on Linux through systemd user units and on Windows through WinSW services under per-service virtual accounts. Start with `README.md`, then `docs/README.md`, then `TODO.md`.

## Repository rules

- `servers.json` and `toolchain.json` are the source of truth. Installers render everything else from them. Never hand-edit generated units or service XML on a machine
- Never edit `uv.lock` by hand. Change `pyproject.toml` and re-lock
- Nothing secret enters the repository. Fixtures under `dev/fixtures` hold fake values only
- Documents are English because the release is public-facing
- WSL on the maintainer's machine has Windows interop disabled. Windows behaviour is verified by the install smoke workflow or by the maintainer on the host, never assumed from reading the script
- Keep `client_name` values stable. Changing one is a MAJOR change because tool names and permission allowlists derive from it
