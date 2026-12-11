#!/bin/sh
[ $# -ge 1 ] || { echo "usage: profile.sh <ROOT> [<USER_PROFILES_DIR>]" >&2; exit 2; }
root=$1
user=${2:-${XDG_CONFIG_HOME:-$HOME/.config}/dev-flow/profiles}
case $user in \~/*) user=$HOME/${user#??} ;; esac
plugin=$(cd "$(dirname "$0")/../profiles" && pwd)

globs() {
  awk '
    /^---$/ { n++; next }
    n == 1 && /^paths:/ { p = 1; next }
    n == 1 && p && /^ *- / { sub(/^ *- */, ""); gsub(/"/, ""); print; next }
    n == 1 && p { p = 0 }
  ' "$1"
}

matches() {
  while IFS= read -r glob; do
    case $glob in
      \~/*) glob="$HOME/${glob#??}" ;;
    esac
    # shellcheck disable=SC2254 # paths values are globs.
    case $root in
      $glob) return 0 ;;
    esac
  done
  return 1
}

for f in "$user"/*.md "$plugin"/*.md; do
  [ -f "$f" ] || continue
  name=$(basename "$f" .md)
  [ "$name" = dev-personal ] && continue
  [ "${f%/*}" = "$plugin" ] && [ -f "$user/$name.md" ] && continue
  if globs "$f" | matches; then
    echo "$f"
    exit 0
  fi
done
[ -f "$user/dev-personal.md" ] && echo "$user/dev-personal.md" || echo "$plugin/dev-personal.md"
