#!/bin/sh
set -eu
verb=${1:-}; [ $# -gt 0 ] && shift
run() { tmux send-keys -t "$1" -l "$2"; tmux send-keys -t "$1" Enter; }
case $verb in
  check) [ -n "${TMUX:-}" ] ;;
  open)
    wt=$2 cmd=$5
    s=$(printf %s "$3" | tr '.:' '--')
    tmux new-session -d -s "$s" -c "$wt" -n claude
    run "=$s:claude" "$cmd"
    echo "$s" ;;
  tab)
    tmux new-window -d -t "=$1:" -n "$3" -c "$2"
    run "=$1:$3" "$4" ;;
  focus)
    tmux select-window -t "=$1:claude"
    [ -z "${TMUX:-}" ] || tmux switch-client -t "=$1" ;;
  tabs) tmux list-windows -t "=$1" -F '#{window_name}' | tr '\n' ' ' ;;
  remove)
    tmux kill-session -t "=$1"
    git -C "$2" worktree remove "$2" ;;
  prompt|agent|place|workspace|split|notify) echo "$verb: not supported by tmux" >&2; exit 1 ;;
esac
