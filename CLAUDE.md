# personal-mcp

Packages upstream MCP servers that reach personal accounts as one local service per server, on Linux through systemd user units and on Windows through WinSW services under per-service virtual accounts. Start with `README.md`, then `docs/README.md`, then `TODO.md`.

## Repository rules

- `servers.json` and `toolchain.json` are the source of truth. Installers render everything else from them. Never hand-edit generated units or service XML on a machine
- Never edit `uv.lock` by hand. Change `pyproject.toml` and re-lock
- Nothing secret enters the repository. Fixtures under `dev/fixtures` hold fake values only
- `README.md` and everything under `docs/` are written in Korean. Code, comments, commit messages and this file stay English
- Windows behaviour counts as verified only after the install smoke workflow passes or someone runs it on a Windows machine. Reading the script is not verification
- The maintainer's Windows host uses the WSL install through WSL localhost forwarding. Do not install on that host; the ports collide
- Keep `client_name` values stable. Changing one is a MAJOR change because tool names and permission allowlists derive from it
