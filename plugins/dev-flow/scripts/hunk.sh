#!/bin/sh
set -eu
usage() { echo "usage: hunk.sh <WT> beside|tab|back" >&2; exit 2; }
[ $# -eq 2 ] || usage
here=$(cd "$(dirname "$0")" && pwd)
wt=$(git -C "$1" rev-parse --show-toplevel)
mux=
for m in herdr tmux zellij; do
  if sh "$here/mux-$m.sh" check; then mux=$here/mux-$m.sh; break; fi
done
[ -n "$mux" ] || { echo "no terminal tool found" >&2; exit 1; }
case $2 in
  back) exec sh "$mux" agent "$wt" ;;
  beside|tab) ;;
  *) usage ;;
esac
pid=$(hunk session list --json | jq -r --arg wt "$wt" 'first(.sessions[]? | select(.repoRoot == $wt) | .pid) // empty')
mb=
if [ -z "$pid" ]; then
  mb=$(cat "$(git -C "$wt" rev-parse --path-format=absolute --git-path devflow-mb)" 2>/dev/null) || mb=$(git -C "$wt" merge-base origin/HEAD HEAD)
fi
exec sh "$mux" place "$wt" "$2" "$pid" hunk "hunk diff $mb --watch"
