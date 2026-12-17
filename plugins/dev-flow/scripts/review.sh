#!/bin/sh
set -eu
[ $# -eq 5 ] || [ $# -eq 7 ] || { echo "usage: review.sh <ROOT> <REMOTE> <HEAD_REF> <BASE_REF> <DATA> [<PR number> same|<fork ref>]" >&2; exit 2; }
root=$1 remote=$2 head=$3 base=$4 data=$5 pr=${6:-} kind=${7:-same}
here=$(cd "$(dirname "$0")" && pwd)
slug=review-$(printf %s "$head" | tr / -)
wt=$root/.claude/worktrees/$slug
if [ -e "$wt" ]; then
  echo "REUSED=1"
  cur=$(git -C "$wt" branch --show-current)
  case $cur in *-fixes) git -C "$wt" switch --quiet "${cur%-fixes}" >&2 ;; esac
  git -C "$wt" pull --quiet --ff-only >&2 || echo "NOTE=pull --ff-only failed"
elif [ "$kind" != same ]; then
  git -C "$root" fetch --quiet "$remote" "$kind:pr-$pr" >&2
  git -C "$root" worktree add --quiet "$wt" "pr-$pr" >&2
  echo "CREATED_BRANCH=pr-$pr"
elif git -C "$root" show-ref --verify --quiet "refs/heads/$head"; then
  git -C "$root" worktree add --quiet "$wt" "$head" >&2
  git -C "$wt" merge --quiet --ff-only "$remote/$head" >&2 || echo "NOTE=local branch has diverged from $remote/$head, not reset"
else
  git -C "$root" worktree add --quiet --track -b "$head" "$wt" "$remote/$head" >&2
  echo "CREATED_BRANCH=$head"
fi
brief=$data/$(sh "$here/repo-id.sh" "$root")/$slug.md
mkdir -p "$(dirname "$brief")"
echo "SLUG=$slug"
echo "WT=$wt"
echo "BRIEF=$brief"
echo "SID=$( (uuidgen 2>/dev/null || cat /proc/sys/kernel/random/uuid) | tr '[:upper:]' '[:lower:]')"
mb=$(git -C "$wt" merge-base "$remote/$base" HEAD)
printf '%s\n' "$mb" > "$(git -C "$wt" rev-parse --path-format=absolute --git-path devflow-mb)"
echo "MB=$mb"
