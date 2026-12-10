#!/bin/sh
set -eu
here=$(cd "$(dirname "$0")" && pwd)
check() { [ "$2" = "$3" ] || { echo "FAIL $1: got '$2', want '$3'" >&2; exit 1; }; }
check profile-incremental "$(sh "$here/profile.sh" "$HOME/development/incremental/platform-api")" dev-incremental
check profile-other "$(sh "$here/profile.sh" /tmp/elsewhere)" dev-personal
check profile-empty "$(sh "$here/profile.sh" "")" dev-personal
check repo-id "$(sh "$here/repo-id.sh" /a/b)" "b-$(printf %s /a/b | shasum | cut -c1-8)"
echo ok
