#!/bin/sh
set -eu
command -v hunk >/dev/null || exit 0
here=$(cd "$(dirname "$0")" && pwd)
bin=${XDG_DATA_HOME:-$HOME/.local/share}/claude-dev-flow/bin
ext=${XDG_CONFIG_HOME:-$HOME/.config}/hunk/extensions
put() {
  cmp -s "$1" "$2/$(basename "$1")" && return
  mkdir -p "$2"
  cp "$1" "$2/"
  echo "INSTALLED=$2/$(basename "$1")"
}
put "$here/../hunk/devflow.ts" "$ext"
for f in "$here/prompt.sh" "$here"/mux-*.sh; do put "$f" "$bin"; done
