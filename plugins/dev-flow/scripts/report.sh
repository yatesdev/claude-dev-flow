#!/bin/sh
set -eu
[ $# -eq 4 ] || { echo "usage: report.sh <DIR> <REPO> <TYPE> <TEXT>" >&2; exit 2; }
dir=$1 repo=$2 type=$3
case $type in ready|question|contract|summary) ;; *) echo "type must be ready, question, contract, or summary" >&2; exit 1 ;; esac
[ -f "$dir/inbox.md" ] || { echo "no inbox: $dir/inbox.md" >&2; exit 1; }
here=$(cd "$(dirname "$0")" && pwd)
key=$(basename "$dir")
text=$(printf %s "$4" | tr '\n\t' '  ' | sed 's/  */ /g; s/ *$//')
printf '%s\t%s\t%s\t%s\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$repo" "$type" "$text" >> "$dir/inbox.md"
# The inbox line is the record. The prompt only wakes the coordinator, so a failed prompt delays the report but does not lose it.
if sh "$here/prompt.sh" "$dir" "/dev-flow-coordinate $key inbox" >/dev/null 2>&1; then
  echo "DELIVERED=1"
else
  for m in herdr tmux zellij; do
    if sh "$here/mux-$m.sh" check 2>/dev/null; then sh "$here/mux-$m.sh" notify "$key: $type" "$repo: $text" 2>/dev/null || true; break; fi
  done
  echo "DELIVERED=0"
fi
