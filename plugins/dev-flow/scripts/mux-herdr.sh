#!/bin/sh
set -eu
verb=${1:-}; [ $# -gt 0 ] && shift
case $verb in
  check) [ "${HERDR_ENV:-}" = 1 ] ;;
  open)
    root=$1 wt=$2 label=$3 focus=$4 cmd=$5
    [ "$focus" = 1 ] && f=--focus || f=--no-focus
    out=$(herdr worktree open --cwd "$root" --path "$wt" --label "$label" "$f")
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
  workspace)
    out=$(herdr workspace create --cwd "$1" --label "$2" --no-focus)
    herdr pane run "$(printf %s "$out" | jq -r .result.root_pane.pane_id)" "$3" >/dev/null
    printf %s "$out" | jq -r .result.workspace.workspace_id ;;
  split)
    [ -n "${HERDR_PANE_ID:-}" ] || { echo "split: no current herdr pane" >&2; exit 1; }
    p=$(herdr pane split "$HERDR_PANE_ID" --direction right --cwd "$1" | jq -r .result.pane.pane_id)
    herdr pane run "$p" "$2" >/dev/null
    echo "$p" ;;
  notify) herdr notification show "$1" --body "$2" --sound request >/dev/null ;;
  prompt)
    list=$(herdr agent list)
    p=$(printf %s "$list" | jq -r --arg wt "$1" --arg ws "${HERDR_WORKSPACE_ID:-}" '
      [.result.agents[]? | select(.agent == "claude" and .cwd == $wt)] as $c
      | ($c | map(select(.workspace_id == $ws))) as $s
      | if ($c | length) == 1 then $c[0].pane_id elif ($s | length) == 1 then $s[0].pane_id else empty end')
    if [ -z "$p" ]; then
      printf %s "$list" | jq -r --arg wt "$1" '
        [.result.agents[]? | select(.cwd == $wt)] as $a
        | "found \($a | map(select(.agent == "claude")) | length) Claude agents in herdr with cwd \($wt), want 1. "
          + if ($a | length) == 0 then "No agent has that cwd."
            else "Agents with that cwd: " + ($a | map([.pane_id, .agent, .agent_status] | map(select(. != null)) | join(" ")) | join(", ")) + "." end' >&2
      exit 1
    fi
    herdr agent prompt "$p" "$2" >/dev/null ;;
esac
