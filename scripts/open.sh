#!/bin/sh
set -eu
[ $# -eq 9 ] || { echo "usage: open.sh <MUX> start|review <ROOT> <WT> <LABEL> <MB> <SESSION_FLAG> <SID> <BRIEF>" >&2; exit 2; }
mux=$1 mode=$2 root=$3 wt=$4 label=$5 mb=$6 flag=$7 sid=$8 brief=$9
here=$(cd "$(dirname "$0")" && pwd)
case $mode in
  start) focus=1 prompt="It has the ticket and context for this worktree. Summarize the task and the plan, then wait for my go." ;;
  review) focus=0 prompt="It has the PR and ticket for this review. Do its Review steps." ;;
  *) echo "mode must be start or review" >&2; exit 2 ;;
esac
claude="claude $flag $sid --name \"$label\" \"Read $brief. $prompt\""
if [ "$mux" = none ]; then
  echo "RUN=cd \"$wt\" && $claude"
  exit 0
fi
m=$here/mux-$mux.sh
[ -f "$m" ] || { echo "no adapter for mux: $mux" >&2; exit 2; }
w=$(sh "$m" open "$root" "$wt" "$label" "$focus" "$claude")
for spec in "git|lazygit" "hx|hx ." "hunk|hunk diff $mb --watch"; do
  sh "$m" tab "$w" "$wt" "${spec%%|*}" "${spec#*|}"
done
[ "$mode" = review ] || sh "$m" focus "$w"
echo "W=$w"
tabs=$(sh "$m" tabs "$w")
[ "$tabs" = "claude git hx hunk " ] || { echo "TABS=$tabs(want: claude git hx hunk)"; exit 1; }
