#!/usr/bin/env bash
# shellcheck source=linux/common.sh
source "$(dirname "${BASH_SOURCE[0]}")/common.sh"

[[ "$(uname -s)-$(uname -m)" == Linux-x86_64 ]] || fail "only Linux x86_64 is supported"
for tool in curl tar sha256sum systemctl; do
  command -v "$tool" >/dev/null || fail "$tool is required"
done
systemctl --user show-environment >/dev/null 2>&1 || fail "systemd user session is not running"

UV_FILE="$(expect uv.file "$(json_field linux-x86_64 file)" '^uv-[a-z0-9_-]+\.tar\.gz$')"
UV_SHA="$(expect uv.sha256 "$(json_field linux-x86_64 sha256)" '^[0-9a-f]{64}$')"

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

if [[ ! -x "$UV" ]]; then
  curl -fsSL -o "$WORK/$UV_FILE" "https://github.com/astral-sh/uv/releases/download/$UV_VERSION/$UV_FILE"
  echo "$UV_SHA  $WORK/$UV_FILE" | sha256sum -c --quiet - || fail "uv checksum mismatch"
  tar -xzf "$WORK/$UV_FILE" -C "$WORK"
  install -D -m 0755 "$WORK/${UV_FILE%.tar.gz}/uv" "$UV"
fi

export UV_PYTHON_INSTALL_DIR="$DATA/python"
export UV_PYTHON_PREFERENCE=only-managed
export UV_CACHE_DIR="$WORK/cache"
export UV_NO_CONFIG=1

"$UV" python install --quiet "$PY_VERSION"
for project in "$REPO"/servers/*/; do
  name="$(basename "$project")"
  UV_PROJECT_ENVIRONMENT="$DATA/venvs/$name" \
    "$UV" sync --quiet --frozen --no-dev --project "$project" --python "$PY_VERSION"
done

configure install --import-home "${PERSONAL_MCP_IMPORT_HOME:-$HOME}"
