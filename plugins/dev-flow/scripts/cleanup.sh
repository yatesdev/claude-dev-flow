#!/bin/sh
set -eu
[ $# -eq 4 ] || [ $# -eq 5 ] || { echo "usage: cleanup.sh <MUX> <ROOT> <WT> <DATA> [TICKETS]" >&2; exit 2; }
mux=$1 root=$2 wt=$3 data=$4 tickets=${5:-}
here=$(cd "$(dirname "$0")" && pwd)
[ -d "$wt" ] || { echo "worktree not found: $wt" >&2; exit 1; }
[ -z "$(git -C "$wt" status --porcelain)" ] || { echo "worktree has changes that are not committed: $wt" >&2; exit 1; }
brief=$data/$(sh "$here/repo-id.sh" "$root")/$(basename "$wt").md
w=$(sed -n 's/^Workspace: //p' "$brief" 2>/dev/null | head -1)
branch=$(git -C "$wt" branch --show-current)
notes=${brief%.md}.notes.jsonl
# Removing the workspace stops Hunk, and its open notes are lost with no removed event, so save them first
if [ -f "$brief" ] && command -v hunk >/dev/null; then
  hunk session comment list --repo "$wt" --type all --json 2>/dev/null |
    jq -c --arg at "$(date -u +%Y-%m-%dT%H:%M:%SZ)" '{event: "closed", at: $at, notes: (.comments // .)}' >> "$notes" 2>/dev/null ||
    echo "NOTE=could not save the open Hunk notes"
fi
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
key=$(sed -n '1s/^# \([A-Za-z][A-Za-z0-9]*-[0-9][0-9]*\):.*/\1/p' "$brief" 2>/dev/null)
if [ -s "$notes" ]; then
  if [ -n "$tickets" ] && [ -n "$key" ] && [ -d "$tickets/$key" ]; then
    mkdir -p "$tickets/$key/notes"
    cat "$notes" >> "$tickets/$key/notes/$(basename "$root").jsonl" && rm "$notes"
    echo "SAVED_NOTES=$tickets/$key/notes/$(basename "$root").jsonl"
  else
    echo "NOTE=no ticket folder, the notes stay at $notes"
  fi
fi
rm -f "$brief" "${brief%.md}.pr.md" "${brief%.md}.review.md"
echo "REMOVED_BRIEF=$brief"
