#!/bin/sh
set -eu
verb=${1:-}; [ $# -gt 0 ] && shift
case $verb in
  check) [ "${HERDR_ENV:-}" = 1 ] ;;
  open)
    root=$1 wt=$2 label=$3 focus=$4 cmd=$5
    [ "$focus" = 1 ] && f=--focus || f=--no-focus
    out=$(herdr worktree open --cwd "$root" --path "$wt" --label "$label" $f)
    herdr tab rename "$(printf %s "$out" | jq -r .result.tab.tab_id)" claude >/dev/null
    herdr pane run "$(printf %s "$out" | jq -r .result.root_pane.pane_id)" "$cmd" >/dev/null
    printf %s "$out" | jq -r .result.workspace.workspace_id ;;
  tab)
    w=$1 wt=$2 label=$3 cmd=$4
    p=$(herdr tab create --workspace "$w" --cwd "$wt" --label "$label" --no-focus | jq -r .result.root_pane.pane_id)
    herdr pane run "$p" "$cmd" >/dev/null ;;
  focus)
    herdr tab focus "$(herdr tab list --workspace "$1" | jq -r '.result.tabs[] | select(.label == "claude") | .tab_id')" >/dev/null ;;
  tabs) herdr tab list --workspace "$1" | jq -r '.result.tabs[].label' | tr '\n' ' ' ;;
  remove) herdr worktree remove --workspace "$1" ;;
  *) echo "usage: mux-herdr.sh check|open|tab|focus|tabs|remove ..." >&2; exit 2 ;;
esac
