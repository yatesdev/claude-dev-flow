#!/bin/sh
set -eu
[ $# -eq 4 ] || { echo "usage: cleanup.sh <MUX> <ROOT> <WT> <DATA>" >&2; exit 2; }
mux=$1 root=$2 wt=$3 data=$4
here=$(cd "$(dirname "$0")" && pwd)
[ -d "$wt" ] || { echo "worktree not found: $wt" >&2; exit 1; }
[ -z "$(git -C "$wt" status --porcelain)" ] || { echo "worktree has changes that are not committed: $wt" >&2; exit 1; }
brief=$data/$(sh "$here/repo-id.sh" "$root")/$(basename "$wt").md
w=$(sed -n 's/^Workspace: //p' "$brief" 2>/dev/null | head -1)
branch=$(git -C "$wt" branch --show-current)
if [ -n "$w" ] && [ "$mux" != none ]; then
  sh "$here/mux-$mux.sh" remove "$w" "$wt" >/dev/null 2>&1 || echo "NOTE=could not remove workspace $w"
fi
[ ! -e "$wt" ] || git -C "$root" worktree remove "$wt"
echo "REMOVED_WORKTREE=$wt"
if [ -n "$branch" ]; then
  if git -C "$root" branch -d "$branch" >/dev/null 2>&1; then echo "REMOVED_BRANCH=$branch"
  else echo "NOTE=branch $branch is not merged. It stays."
  fi
fi
rm -f "$brief" "${brief%.md}.pr.md" "${brief%.md}.review.md"
echo "REMOVED_BRIEF=$brief"
