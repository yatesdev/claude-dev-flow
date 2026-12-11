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
check ctx-norepo "$(cd / && sh "$here/ctx.sh" | tr '\n' ' ')" "ROOT= PROFILE=dev-personal PROFILE_FILE=$(cd "$here/../profiles" && pwd)/dev-personal.md REPO_ID= STYLE=none MUX= MUX_OK=1 TABS=git=lazygit;hx=hx .;hunk=hunk diff {mb} --watch "
check ctx-mux-unset "$(sh "$here/ctx.sh" '${user_config.mux}' | sed -n 's/^MUX=//p')" ""
check ctx-mux-none "$(sh "$here/ctx.sh" none | sed -n 's/^MUX_OK=//p')" 1
check ctx-mux-herdr-out "$(HERDR_ENV= sh "$here/ctx.sh" herdr | sed -n 's/^MUX_OK=//p')" 0
check setup-herdr "$(HERDR_ENV=1 sh "$here/setup.sh" | jq -r .mux)" herdr
check setup-tmux "$(HERDR_ENV= TMUX=x sh "$here/setup.sh" | jq -r .mux)" tmux
check ctx-tabs-user "$(cd / && sh "$here/ctx.sh" none 'a=b' | sed -n 's/^TABS=//p')" a=b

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

wt=$tmp/repo/.claude/worktrees/feature-API-1-a
out=$(sh "$here/open.sh" none start "$tmp/repo" "$wt" L abc --session-id s b 'git=lazygit;;hunk=hunk diff {mb}')
check open-none "$(val "$out" RUN | cut -c1-4)" 'cd "'
check open-none-tabs "$(val "$out" TAB | tr '\n' '|')" 'git=lazygit|hunk=hunk diff abc|'
echo "r=c" > "$tmp/data/$(sh "$here/repo-id.sh" "$tmp/repo")/tabs"
out=$(cd "$tmp/repo" && sh "$here/ctx.sh" none 'a=b' "$tmp/data")
check ctx-tabs-repo "$(val "$out" TABS)" r=c

if command -v tmux >/dev/null; then
  mt() { env -u TMUX TMUX_TMPDIR="$tmp" sh "$here/mux-tmux.sh" "$@"; }
  w=$(mt open "$tmp/repo" "$wt" "API-1.a" 0 true)
  check tmux-open "$w" API-1-a
  mt tab "$w" "$wt" git true
  check tmux-tabs "$(mt tabs "$w")" "claude git "
  mt remove "$w" "$wt"
  check tmux-removed "$([ -e "$wt" ] && echo 1 || echo 0)" 0
  env -u TMUX TMUX_TMPDIR="$tmp" tmux kill-server 2>/dev/null || true
fi
echo ok
