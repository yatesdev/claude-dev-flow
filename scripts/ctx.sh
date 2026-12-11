#!/bin/sh
here=$(cd "$(dirname "$0")" && pwd)
mux=${1:-}
case $mux in *user_config*) mux= ;; esac
root=$(git rev-parse --path-format=absolute --git-common-dir 2>/dev/null | sed 's|/\.git$||')
profile=$(sh "$here/profile.sh" "$root")
file=$(cd "$here/../profiles" && pwd)/$profile.md
style=$(awk '/^---$/ { n++; next } n == 1 && /^writing-style:/ { print $2 }' "$file")
echo "ROOT=$root"
echo "PROFILE=$profile"
echo "PROFILE_FILE=$file"
echo "REPO_ID=$([ -n "$root" ] && sh "$here/repo-id.sh" "$root")"
echo "STYLE=${style:-none}"
echo "MUX=$mux"
case $mux in
  ''|none) echo "MUX_OK=1" ;;
  *) echo "MUX_OK=$(sh "$here/mux-$mux.sh" check 2>/dev/null && echo 1 || echo 0)" ;;
esac
