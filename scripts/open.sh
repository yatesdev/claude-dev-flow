#!/bin/sh
set -eu
[ $# -eq 8 ] || { echo "usage: open.sh start|review <ROOT> <WT> <LABEL> <MB> <SESSION_FLAG> <SID> <BRIEF>" >&2; exit 2; }
mode=$1 root=$2 wt=$3 label=$4 mb=$5 flag=$6 sid=$7 brief=$8
case $mode in
  start) focus=--focus prompt="It has the ticket and context for this worktree. Summarize the task and the plan, then wait for my go." ;;
  review) focus=--no-focus prompt="It has the PR and ticket for this review. Do its Review steps." ;;
  *) echo "mode must be start or review" >&2; exit 2 ;;
esac
out=$(herdr worktree open --cwd "$root" --path "$wt" --label "$label" $focus)
w=$(printf %s "$out" | jq -r .result.workspace.workspace_id)
tab=$(printf %s "$out" | jq -r .result.tab.tab_id)
pane=$(printf %s "$out" | jq -r .result.root_pane.pane_id)
herdr tab rename "$tab" claude >/dev/null
herdr pane run "$pane" "claude $flag $sid --name \"$label\" \"Read $brief. $prompt\"" >/dev/null
for spec in "git|lazygit" "hx|hx ." "hunk|hunk diff $mb --watch"; do
  l=${spec%%|*} cmd=${spec#*|}
  p=$(herdr tab create --workspace "$w" --cwd "$wt" --label "$l" --no-focus | jq -r .result.root_pane.pane_id)
  herdr pane run "$p" "$cmd" >/dev/null
done
[ "$mode" = review ] || herdr tab focus "$tab" >/dev/null
echo "W=$w"
tabs=$(herdr tab list --workspace "$w" | jq -r '.result.tabs[].label' | tr '\n' ' ')
[ "$tabs" = "claude git hx hunk " ] || { echo "TABS=$tabs(want: claude git hx hunk)"; exit 1; }
