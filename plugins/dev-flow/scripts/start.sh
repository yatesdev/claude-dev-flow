#!/bin/sh
set -eu
[ $# -eq 4 ] || [ $# -eq 5 ] || { echo "usage: start.sh <ROOT> <BRANCH> <BASE> <DATA> [<existing WT>]" >&2; exit 2; }
root=$1 branch=$2 base=$3 data=$4
here=$(cd "$(dirname "$0")" && pwd)
slug=$(printf %s "$branch" | tr / -)
if [ $# -eq 5 ]; then
  wt=$5
  [ -d "$wt" ] || { echo "worktree not found: $wt" >&2; exit 1; }
else
  wt=$root/.claude/worktrees/$slug
  if [ -e "$wt" ]; then
    [ "$(git -C "$wt" branch --show-current 2>/dev/null)" = "$branch" ] || { echo "worktree exists on another branch: $wt" >&2; exit 1; }
    echo "NOTE=worktree exists, reused"
  elif git -C "$root" show-ref --verify --quiet "refs/heads/$branch"; then
    git -C "$root" worktree add --quiet "$wt" "$branch" >&2
    echo "NOTE=branch exists, base not used"
  else
    git -C "$root" worktree add --quiet --no-track -b "$branch" "$wt" "$base" >&2
  fi
fi
brief=$data/$(sh "$here/repo-id.sh" "$root")/$slug.md
mkdir -p "$(dirname "$brief")"
sid=$(sed -n 's/^Session: //p' "$brief" 2>/dev/null | head -1)
if [ -n "$sid" ]; then flag=--resume; else flag=--session-id; sid=$( (uuidgen 2>/dev/null || cat /proc/sys/kernel/random/uuid) | tr '[:upper:]' '[:lower:]'); fi
echo "SLUG=$slug"
echo "WT=$wt"
echo "BRIEF=$brief"
echo "BRIEF_EXISTS=$([ -e "$brief" ] && echo 1 || echo 0)"
echo "SID=$sid"
echo "SESSION_FLAG=$flag"
mb=$(git -C "$wt" merge-base "$base" HEAD)
printf '%s\n' "$mb" > "$(git -C "$wt" rev-parse --path-format=absolute --git-path devflow-mb)"
echo "MB=$mb"
