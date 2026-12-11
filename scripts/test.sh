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

tmp=$(cd "$(mktemp -d)" && pwd -P)
trap 'rm -rf "$tmp"' EXIT
g() { git -c user.name=t -c user.email=t@t -c init.defaultBranch=main "$@"; }
val() { echo "$1" | sed -n "s/^$2=//p"; }
g init -q "$tmp/origin"
g -C "$tmp/origin" commit -q --allow-empty -m one
g clone -q "$tmp/origin" "$tmp/repo" 2>/dev/null
g -C "$tmp/origin" checkout -q -b feature/x
g -C "$tmp/origin" commit -q --allow-empty -m two
g -C "$tmp/repo" fetch -q origin

out=$(sh "$here/start.sh" "$tmp/repo" feature/API-1-a main "$tmp/data")
check start-wt "$(val "$out" WT)" "$tmp/repo/.claude/worktrees/feature-API-1-a"
check start-branch "$(git -C "$(val "$out" WT)" branch --show-current)" feature/API-1-a
check start-flag "$(val "$out" SESSION_FLAG)" --session-id
check start-mb "$(val "$out" MB)" "$(git -C "$tmp/repo" rev-parse main)"
brief=$(val "$out" BRIEF)
check start-brief "$brief" "$tmp/data/$(sh "$here/repo-id.sh" "$tmp/repo")/feature-API-1-a.md"
echo "Session: abc" > "$brief"
out=$(sh "$here/start.sh" "$tmp/repo" feature/API-1-a main "$tmp/data" "$(val "$out" WT)")
check start-resume "$(val "$out" SESSION_FLAG) $(val "$out" SID)" "--resume abc"
check start-exists "$(sh "$here/start.sh" "$tmp/repo" feature/API-1-a main "$tmp/data" 2>&1 || true)" "worktree exists: $tmp/repo/.claude/worktrees/feature-API-1-a"

out=$(sh "$here/review.sh" "$tmp/repo" feature/x main "$tmp/data")
check review-wt "$(val "$out" WT)" "$tmp/repo/.claude/worktrees/review-feature-x"
check review-created "$(val "$out" CREATED_BRANCH)" feature/x
check review-head "$(git -C "$(val "$out" WT)" rev-parse HEAD)" "$(git -C "$tmp/origin" rev-parse feature/x)"
check review-mb "$(val "$out" MB)" "$(git -C "$tmp/repo" rev-parse origin/main)"
check review-reuse "$(val "$(sh "$here/review.sh" "$tmp/repo" feature/x main "$tmp/data")" REUSED)" 1
echo ok
