#!/bin/sh
[ $# -eq 1 ] || { echo "usage: profile.sh <ROOT>" >&2; exit 2; }
root=$1
dir=$(cd "$(dirname "$0")/../profiles" && pwd)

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
      "~/"*) glob="$HOME/${glob#??}" ;;
    esac
    case $root in
      $glob) return 0 ;;
    esac
  done
  return 1
}

for f in "$dir"/*.md; do
  name=$(basename "$f" .md)
  [ "$name" = dev-personal ] && continue
  if globs "$f" | matches; then
    echo "$name"
    exit 0
  fi
done
echo dev-personal
