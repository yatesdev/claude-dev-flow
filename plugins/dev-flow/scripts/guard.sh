#!/bin/sh
# PreToolUse hook on Bash. It only denies. With no python3, or on any error, it allows, so it never blocks other work.
in=$(cat)
case $in in *push*|*create*|*ready*) ;; *) exit 0 ;; esac
command -v python3 >/dev/null 2>&1 || exit 0
printf %s "$in" | python3 -I "$(cd "$(dirname "$0")" && pwd)/guard.py"
