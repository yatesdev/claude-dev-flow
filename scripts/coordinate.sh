#!/bin/sh
set -eu
[ $# -eq 1 ] || [ $# -eq 2 ] || { echo "usage: coordinate.sh <KEY> [<orchestrator dir>]" >&2; exit 2; }
key=$1 root=${2:-}
case $key in *[!A-Za-z0-9_-]*|'') echo "bad key: $key" >&2; exit 1 ;; esac
case $root in *user_config.*|'') root=$HOME/dev-flow ;; esac
dir=$root/$key
created=0
if [ ! -d "$dir/.git" ]; then
  mkdir -p "$dir"
  git -C "$dir" init --quiet
  printf '# Goal\n%s\n\n# Contracts\n\n# Repos\n\n# Slices\n\n# Decisions\n\n# Handoff\n\nInbox read: 0\n' "$key" > "$dir/PLAN.md"
  : > "$dir/inbox.md"
  git -C "$dir" add PLAN.md inbox.md
  git -C "$dir" commit --quiet -m "$key: ticket folder"
  created=1
fi
echo "DIR=$(cd "$dir" && pwd -P)"
echo "CREATED=$created"
