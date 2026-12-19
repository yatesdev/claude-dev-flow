#!/bin/sh
set -eu
command -v hunk >/dev/null || { echo "NOTE=hunk not found, the Hunk extension is not installed"; exit 0; }
here=$(cd "$(dirname "$0")" && pwd)
bin=${XDG_DATA_HOME:-$HOME/.local/share}/claude-dev-flow/bin
ext=${XDG_CONFIG_HOME:-$HOME/.config}/hunk/extensions
put() {
  cmp -s "$1" "$2/$(basename "$1")" && return
  mkdir -p "$2"
  cp "$1" "$2/"
  echo "INSTALLED=$2/$(basename "$1")"
}
for f in index.tsx notes.ts; do put "$here/../hunk/devflow/$f" "$ext/devflow"; done
if [ -e "$ext/devflow.ts" ]; then rm "$ext/devflow.ts" && echo "REMOVED=$ext/devflow.ts"; fi
for f in "$here/prompt.sh" "$here/hunk.sh" "$here/coordinate.sh" "$here/notes-archive.sh" "$here/repo-id.sh" "$here"/mux-*.sh; do put "$f" "$bin"; done
