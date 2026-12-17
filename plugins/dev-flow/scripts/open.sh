#!/bin/sh
set -eu
[ $# -eq 10 ] || { echo "usage: open.sh <MUX> start|review|coordinated <ROOT> <WT> <LABEL> <MB> <SESSION_FLAG> <SID> <BRIEF> <TABS>" >&2; exit 2; }
mux=$1 mode=$2 root=$3 wt=$4 label=$5 mb=$6 flag=$7 sid=$8 brief=$9
tabs=${10}
here=$(cd "$(dirname "$0")" && pwd)
case $mode in
  start) focus=1 prompt="It has the ticket and context for this worktree. Summarize the task and the plan, then wait for my go." ;;
  review) focus=0 prompt="It has the PR and ticket for this review. Run /dev-flow-review." ;;
  coordinated) focus=0 prompt="It has the ticket and context for this worktree. Summarize the task. Wait for the coordinator's go." ;;
  *) echo "mode must be start, review, or coordinated" >&2; exit 2 ;;
esac
claude="claude $flag $sid --name \"$label\" \"Read $brief. $prompt\""
specs=$(printf %s "$tabs" | tr ';' '\n' | sed "/^$/d; s/{mb}/$mb/g")
if [ "$mux" = none ]; then
  echo "RUN=cd \"$wt\" && $claude"
  printf '%s\n' "$specs" | sed 's/^/TAB=/'
  exit 0
fi
m=$here/mux-$mux.sh
w=$(sh "$m" open "$root" "$wt" "$label" "$focus" "$claude")
want="claude "
while IFS= read -r spec; do
  sh "$m" tab "$w" "$wt" "${spec%%=*}" "${spec#*=}" </dev/null
  want="$want${spec%%=*} "
done <<EOF
$specs
EOF
sh "$m" start "$w"
[ "$focus" = 0 ] || sh "$m" focus "$w"
echo "W=$w"
got=$(sh "$m" tabs "$w")
[ "$got" = "$want" ] || { echo "TABS=$got(want: $want)"; exit 1; }
