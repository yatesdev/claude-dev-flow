#!/bin/sh
set -eu
[ $# -eq 1 ] || [ $# -eq 2 ] || { echo "usage: coordinate.sh <KEY> [<orchestrator dir>]" >&2; exit 2; }
key=$1 root=${2:-}
case $key in *[!A-Za-z0-9_-]*|'') echo "bad key: $key" >&2; exit 1 ;; esac
case $root in
  *user_config.*|'') root=${XDG_DATA_HOME:-$HOME/.local/share}/claude-dev-flow/tickets ;;
  \~/*) root=$HOME/${root#??} ;;
esac
dir=$root/$key
created=0
# One repo for all tickets: Claude Code trust on the repo root covers each ticket folder, a nested repo would not.
[ -d "$root/.git" ] || { mkdir -p "$root"; git -C "$root" init --quiet; }
if [ ! -e "$dir/PLAN.md" ]; then
  mkdir -p "$dir"
  printf '# Goal\n%s\n\n# Contracts\n\n# Repos\n\n# Slices\n\n# Decisions\n\n# Handoff\n\nInbox read: 0\n' "$key" > "$dir/PLAN.md"
  : > "$dir/inbox.md"
  git -C "$root" add "$key"
  git -C "$root" commit --quiet -m "$key: ticket folder" -- "$key"
  created=1
fi
echo "DIR=$(cd "$dir" && pwd -P)"
echo "CREATED=$created"
