#!/bin/sh
set -eu
verb=${1:-}; [ $# -gt 0 ] && shift
agent() {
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
  echo "$p"
}
case $verb in
  check) [ "${HERDR_ENV:-}" = 1 ] ;;
  open)
    root=$1 wt=$2 label=$3 focus=$4 cmd=$5
    [ "$focus" = 1 ] && f=--focus || f=--no-focus
    out=$(herdr worktree open --cwd "$root" --path "$wt" --label "$label" "$f")
    herdr tab rename "$(printf %s "$out" | jq -r .result.tab.tab_id)" claude >/dev/null
    herdr pane run "$(printf %s "$out" | jq -r .result.root_pane.pane_id)" "$cmd" >/dev/null
    w=$(printf %s "$out" | jq -r .result.workspace.workspace_id)
    # herdr has no CLI verb to move a workspace. insert_index is the current index of the workspace to insert before.
    i=$(herdr workspace list | jq -r --arg w "$w" '.result.workspaces as $l
      | ($l[] | select(.workspace_id == $w)) as $n
      | [range($l | length) | select($l[.].worktree.repo_root == $n.worktree.repo_root and $l[.].workspace_id != $w)] as $m
      | if ($n.worktree.repo_root == null or ($m | length) == 0) then empty
        else ([$m[] | select($l[.].worktree.is_linked_worktree and $l[.].label > $n.label)] | first) // ($m[-1] + 1) end' 2>/dev/null) || i=
    [ -z "$i" ] || printf '{"id":"sort","method":"workspace.move","params":{"workspace_id":"%s","insert_index":%s}}\n' "$w" "$i" |
      nc -U -w 2 "${HERDR_SOCKET_PATH:-}" >/dev/null 2>&1 || true
    echo "$w" ;;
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
  prompt) p=$(agent "$1"); herdr agent prompt "$p" "$2" >/dev/null ;;
  agent) p=$(agent "$1"); herdr agent focus "$p" >/dev/null ;;
  place)
    wt=$1 mode=$2 pid=$3 label=$4 cmd=$5
    c=$(agent "$wt")
    info=$(herdr pane get "$c")
    ws=$(printf %s "$info" | jq -r .result.pane.workspace_id)
    ct=$(printf %s "$info" | jq -r .result.pane.tab_id)
    h=
    if [ -n "$pid" ]; then
      for p in $(herdr pane list | jq -r --arg wt "$wt" '.result.panes | map(select(.cwd == $wt)) + map(select(.cwd != $wt)) | .[].pane_id'); do
        if herdr pane process-info --pane "$p" | jq -e --argjson pid "$pid" '.result.process_info.foreground_processes | any(.pid == $pid)' >/dev/null; then h=$p; break; fi
      done
    fi
    if [ -n "$h" ] && [ "$mode" = beside ]; then
      herdr pane move "$h" --tab "$ct" --target-pane "$c" --split right --focus >/dev/null
    elif [ -n "$h" ]; then
      herdr pane move "$h" --new-tab --workspace "$ws" --label "$label" --focus >/dev/null
    else
      if [ "$mode" = beside ]; then
        h=$(herdr pane split "$c" --direction right --cwd "$wt" | jq -r .result.pane.pane_id)
      else
        h=$(herdr tab create --workspace "$ws" --cwd "$wt" --label "$label" --focus | jq -r .result.root_pane.pane_id)
      fi
      herdr pane run "$h" "$cmd" >/dev/null
    fi ;;
esac
