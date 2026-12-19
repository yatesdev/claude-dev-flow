#!/bin/sh
# Adds one JSON line to the notes archive next to the brief of a worktree. No brief: does nothing.
set -eu
[ $# -eq 2 ] || { echo "usage: notes-archive.sh <WT> <JSON line>" >&2; exit 2; }
here=$(cd "$(dirname "$0")" && pwd)
wt=$(git -C "$1" rev-parse --show-toplevel)
root=$(git -C "$wt" rev-parse --path-format=absolute --git-common-dir | sed 's|/\.git$||')
brief=${XDG_DATA_HOME:-$HOME/.local/share}/claude-dev-flow/briefs/$(sh "$here/repo-id.sh" "$root")/$(basename "$wt").md
[ -f "$brief" ] || exit 0
printf '%s\n' "$2" >> "${brief%.md}.notes.jsonl"
