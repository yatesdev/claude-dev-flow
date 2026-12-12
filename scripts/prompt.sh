#!/bin/sh
set -eu
[ $# -eq 2 ] || { echo "usage: prompt.sh <WT> <TEXT>" >&2; exit 2; }
here=$(cd "$(dirname "$0")" && pwd)
for m in herdr tmux zellij; do
  if sh "$here/mux-$m.sh" check; then exec sh "$here/mux-$m.sh" prompt "$1" "$2"; fi
done
echo "no terminal tool found" >&2
exit 1
