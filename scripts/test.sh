#!/bin/sh
set -eu
here=$(cd "$(dirname "$0")" && pwd)
check() { [ "$2" = "$3" ] || { echo "FAIL $1: got '$2', want '$3'" >&2; exit 1; }; }
check profile-incremental "$(sh "$here/profile.sh" "$HOME/development/incremental/platform-api")" dev-incremental
check profile-other "$(sh "$here/profile.sh" /tmp/elsewhere)" dev-personal
check profile-empty "$(sh "$here/profile.sh" "")" dev-personal
check repo-id "$(sh "$here/repo-id.sh" /a/b)" "b-$(printf %s /a/b | shasum | cut -c1-8)"
ctx=$(cd "$here" && sh "$here/ctx.sh")
check ctx-root "$(echo "$ctx" | sed -n 's/^ROOT=//p')" "$(cd "$here" && git rev-parse --path-format=absolute --git-common-dir | sed 's|/\.git$||')"
check ctx-style "$(echo "$ctx" | sed -n 's/^STYLE=//p')" none
check ctx-norepo "$(cd / && sh "$here/ctx.sh" | tr '\n' ' ')" "ROOT= PROFILE=dev-personal PROFILE_FILE=$(cd "$here/../profiles" && pwd)/dev-personal.md REPO_ID= STYLE=none "
echo ok
