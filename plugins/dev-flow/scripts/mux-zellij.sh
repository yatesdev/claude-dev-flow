#!/bin/sh
set -eu
verb=${1:-}; [ $# -gt 0 ] && shift
kdl() { printf '%s' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g'; }
tab() { printf '  tab name="%s" {\n    pane command="sh" cwd="%s" {\n      args "-c" "%s; exec \\"%s\\""\n    }\n  }\n' "$(kdl "$1")" "$(kdl "$2")" "$(kdl "$3")" "\${SHELL:-sh}"; }
file() { echo "${TMPDIR:-/tmp}/dev-flow-zellij-$1.kdl"; }
case $verb in
  check) [ -n "${ZELLIJ:-}" ] ;;
  open)
    s=$(printf %s "$3" | tr '.:/ ' '----')
    { echo 'layout {'; tab claude "$2" "$5"; } > "$(file "$s")"
    echo "$s" ;;
  tab) tab "$3" "$2" "$4" >> "$(file "$1")" ;;
  start)
    echo '}' >> "$(file "$1")"
    zellij attach --create-background "$1" options --default-layout "$(file "$1")"
    i=0
    until [ -n "$(zellij --session "$1" action query-tab-names 2>/dev/null)" ] || [ $i -ge 50 ]; do sleep 0.1; i=$((i + 1)); done ;;
  focus)
    [ -z "${ZELLIJ:-}" ] || zellij action switch-session "$1"
    zellij --session "$1" action go-to-tab-name claude ;;
  tabs) zellij --session "$1" action query-tab-names | tr '\n' ' ' ;;
  remove)
    zellij kill-session "$1"
    rm -f "$(file "$1")"
    git -C "$2" worktree remove "$2" ;;
  prompt|agent|place|workspace|split|notify) echo "$verb: not supported by zellij" >&2; exit 1 ;;
esac
