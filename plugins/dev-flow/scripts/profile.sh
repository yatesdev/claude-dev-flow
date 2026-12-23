#!/bin/sh
[ $# -ge 1 ] || { echo "usage: profile.sh <ROOT>|key=<KEY> [<USER_PROFILES_DIR> [<PACK_PROFILES_DIR>...]]" >&2; exit 2; }
root=$1 key=''
case $root in key=*) key=${root#key=} ;; esac
user=${2:-${XDG_CONFIG_HOME:-$HOME/.config}/dev-flow/profiles}
case $user in \~/*) user=$HOME/${user#??} ;; esac
plugin=$(cd "$(dirname "$0")/../profiles" && pwd)
shift $(($# < 2 ? $# : 2))
set -- "$user" "$@" "$plugin"

globs() {
  awk '
    /^---$/ { n++; next }
    n == 1 && /^paths:/ { p = 1; next }
    n == 1 && p && /^ *- / { sub(/^ *- */, ""); gsub(/"/, ""); print; next }
    n == 1 && p { p = 0 }
  ' "$1"
}

has_match() {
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

seen=' ' fallback=''
for d; do
  for f in "$d"/*.md; do
    [ -f "$f" ] || continue
    name=$(basename "$f" .md)
    case $seen in *" $name "*) continue ;; esac
    seen="$seen$name "
    [ "$name" = dev-personal ] && { fallback=$f; continue; }
    if [ -n "$key" ]; then
      pat=$(sed -n "s/^- Key pattern: \`\([^\`]*\)\`.*/\1/p" "$f" | head -1)
      if [ -n "$pat" ] && printf %s "$key" | grep -Eqx -- "$pat"; then echo "$f"; exit 0; fi
    elif globs "$f" | has_match; then
      echo "$f"
      exit 0
    fi
  done
done
echo "$fallback"
