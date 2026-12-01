#!/usr/bin/env bash
# shellcheck source=linux/common.sh
source "$(dirname "${BASH_SOURCE[0]}")/common.sh"

purge=()
[[ "${1:-}" == "--purge" ]] && purge=(--purge)

if [[ -x "$UV" ]]; then
  configure uninstall "${purge[@]}"
fi
rm -rf "$DATA"
