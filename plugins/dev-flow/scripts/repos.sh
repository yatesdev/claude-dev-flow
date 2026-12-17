#!/bin/sh
set -eu
[ $# -ge 1 ] || { echo "usage: repos.sh <PROFILE_FILE> [<EXCLUDE>]" >&2; exit 2; }
file=$1 exclude=${2:-}
awk '
  /^---$/ { n++; next }
  n == 1 && /^paths:/ { p = 1; next }
  n == 1 && p && /^ *- / { sub(/^ *- */, ""); gsub(/"/, ""); print; next }
  n == 1 && p { p = 0 }
' "$file" | while IFS= read -r glob; do
  case $glob in \~/*) glob=$HOME/${glob#??} ;; esac
  base=${glob%/\*\*}
  base=${base%/\*}
  base=${base%/}
  case $base in *[*?[]*) continue ;; esac
  base=$(cd "$base" 2>/dev/null && pwd -P) || continue
  find "$base" -maxdepth 3 -type d -name .git -prune | sed 's|/\.git$||'
done | { if [ -n "$exclude" ]; then grep -vxF -- "$exclude"; else cat; fi; } | sort -u
