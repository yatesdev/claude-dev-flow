#!/bin/sh
# SessionStart hook: it must never stop the session, so every failure exits 0 with no output.
data=${1:-${XDG_DATA_HOME:-$HOME/.local/share}/claude-dev-flow/briefs}
here=$(cd "$(dirname "$0")" && pwd)
cwd=$(jq -r '.cwd // empty' 2>/dev/null) || exit 0
[ -n "$cwd" ] && [ -n "$data" ] || exit 0
wt=$(git -C "$cwd" rev-parse --show-toplevel 2>/dev/null) || exit 0
root=$(git -C "$cwd" rev-parse --path-format=absolute --git-common-dir 2>/dev/null | sed 's|/\.git$||')
id=$(sh "$here/repo-id.sh" "$root" 2>/dev/null) || exit 0
brief=$(grep -lxF "Worktree: $wt" "$data/$id"/*.md 2>/dev/null | head -1)
[ -n "$brief" ] || exit 0
dir=$(sed -n 's/^Coordinator: //p' "$brief" | head -1)
[ -z "$dir" ] || echo "Coordinator: $dir. Read $dir/PLAN.md."
exit 0
