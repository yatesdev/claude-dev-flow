#!/bin/sh
here=$(cd "$(dirname "$0")" && pwd)
root=$(git rev-parse --path-format=absolute --git-common-dir 2>/dev/null | sed 's|/\.git$||')
profile=$(sh "$here/profile.sh" "$root")
file=$(cd "$here/../profiles" && pwd)/$profile.md
style=$(awk '/^---$/ { n++; next } n == 1 && /^writing-style:/ { print $2 }' "$file")
echo "ROOT=$root"
echo "PROFILE=$profile"
echo "PROFILE_FILE=$file"
echo "REPO_ID=$([ -n "$root" ] && sh "$here/repo-id.sh" "$root")"
echo "STYLE=${style:-none}"
