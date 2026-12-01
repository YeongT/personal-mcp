# shellcheck shell=bash
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DATA="${PERSONAL_MCP_DATA:-${XDG_DATA_HOME:-$HOME/.local/share}/personal-mcp}"
STATE="${PERSONAL_MCP_STATE:-${XDG_STATE_HOME:-$HOME/.local/state}/personal-mcp}"
UNITS="${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user"
TOOLCHAIN="$REPO/toolchain.json"

fail() { echo "personal-mcp: $*" >&2; exit 1; }

json_field() {
  awk -v blk="\"$1\"" -v fld="\"$2\"" '
    index($0, blk) { inside = 1 }
    inside && index($0, fld) { sub(/.*: *"/, ""); sub(/".*/, ""); print; exit }
  ' "$TOOLCHAIN"
}

expect() {
  [[ "$2" =~ $3 ]] || fail "toolchain.json $1 has unexpected value '$2'"
  printf '%s' "$2"
}

PY_VERSION="$(expect python "$(json_field python python)" '^[0-9]+\.[0-9]+$')"
UV_VERSION="$(expect uv.version "$(json_field uv version)" '^[0-9]+\.[0-9]+\.[0-9]+$')"
UV="$DATA/uv/$UV_VERSION/uv"

configure() {
  local python
  python="$(UV_PYTHON_INSTALL_DIR="$DATA/python" UV_PYTHON_PREFERENCE=only-managed "$UV" python find "$PY_VERSION")"
  "$python" -I "$REPO/linux/configure.py" "$@" \
    --repo "$REPO" --data "$DATA" --state "$STATE" --units "$UNITS"
}
