#!/bin/sh
[ $# -ge 1 ] || { echo "usage: check-profile.sh <PROFILE_FILE>..." >&2; exit 2; }
bad=0
err() { echo "$f: $1" >&2; bad=1; }
for f; do
  name=$(awk '/^---$/ { n++; next } n == 1 && $1 == "name:" { print $2 }' "$f")
  [ "$name" = "$(basename "$f" .md)" ] || err "name is '$name', file name is '$(basename "$f" .md)'"
  grep -q '^contract: 1$' "$f" || err "no 'contract: 1'"
  for s in Tracker Branch Label Base; do grep -q "^## $s\$" "$f" || err "no '## $s' section"; done
  if grep -q '^- Draft:' "$f"; then
    grep '^- Draft:' "$f" | grep -q -- '--draft' || err "Draft line has no --draft"
  fi
  if grep -q '^- Create' "$f"; then
    for k in "Body format" Key; do grep -q "^- $k:" "$f" || err "has Create but no '- $k:'"; done
    sed -n 's/^- Body format: //p' "$f" | grep -qxE 'markdown|adf|text' || err "Body format is not markdown, adf, or text"
  fi
done
exit $bad
