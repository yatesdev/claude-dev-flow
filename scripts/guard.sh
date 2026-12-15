#!/bin/sh
# PreToolUse hook on Bash. It only denies. Every other case exits 0 with no output, so it never blocks other work.
here=$(cd "$(dirname "$0")" && pwd)
in=$(cat)
cmd=$(printf %s "$in" | jq -r '.tool_input.command // empty' 2>/dev/null) || exit 0
case $cmd in *push*|*create*) ;; *) exit 0 ;; esac
deny() {
  jq -cn --arg r "$1" '{hookSpecificOutput: {hookEventName: "PreToolUse", permissionDecision: "deny", permissionDecisionReason: $r}}'
  exit 0
}
if printf %s "$cmd" | grep -Eq '(^|[;&|[:space:]])(gh[[:space:]]+pr|glab[[:space:]]+mr)[[:space:]]+create'; then
  printf %s "$cmd" | grep -q -- '--draft' || deny "dev-flow: every PR is a draft. Add --draft."
fi
printf %s "$cmd" | grep -Eq '(^|[;&|[:space:]])git([[:space:]]+-C[[:space:]]+[^[:space:]]+)?[[:space:]]+push' || exit 0
p=$(printf %s "$cmd" | sed -n 's/.*git[[:space:]]\{1,\}-C[[:space:]]\{1,\}\([^[:space:]]\{1,\}\)[[:space:]]\{1,\}push.*/\1/p' | head -1)
[ -n "$p" ] || p=$(printf %s "$in" | jq -r '.cwd // empty')
[ -d "$p" ] || exit 0
wt=$(git -C "$p" rev-parse --show-toplevel 2>/dev/null) || exit 0
root=$(git -C "$p" rev-parse --path-format=absolute --git-common-dir 2>/dev/null | sed 's|/\.git$||')
id=$(sh "$here/repo-id.sh" "$root" 2>/dev/null) || exit 0
brief=$(grep -lxF "Worktree: $wt" "${XDG_DATA_HOME:-$HOME/.local/share}/claude-dev-flow/briefs/$id"/*.md 2>/dev/null | head -1)
[ -n "$brief" ] || exit 0
dir=$(sed -n 's/^Coordinator: //p' "$brief" | head -1)
[ -n "$dir" ] && [ -f "$dir/PLAN.md" ] || exit 0
grep -qF -- "- [pr] $root |" "$dir/PLAN.md" && exit 0
deny "dev-flow: this worktree is coordinated. Push only after the user's go for draft PRs, when $dir/PLAN.md marks this repo [pr]."
