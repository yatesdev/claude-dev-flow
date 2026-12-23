#!/bin/sh
set -eu
here=$(cd "$(dirname "$0")" && pwd)
plugin=$(cd "$here/../profiles" && pwd)
tmp=$(cd "$(mktemp -d)" && pwd -P)
trap 'rm -rf "$tmp"' EXIT
export XDG_CONFIG_HOME="$tmp/config"
export CLAUDE_CONFIG_DIR="$tmp/claude"
up=$tmp/config/dev-flow/profiles
mkdir -p "$up" "$tmp/bin"
cat > "$tmp/bin/claude" <<'EOF'
#!/bin/sh
cat "$FAKE_PLUGINS" 2>/dev/null || echo "[]"
EOF
chmod +x "$tmp/bin/claude"
PATH="$tmp/bin:$PATH"
check() { [ "$2" = "$3" ] || { echo "FAIL $1: got '$2', want '$3'" >&2; exit 1; }; }
g() { git -c user.name=t -c user.email=t@t -c init.defaultBranch=main "$@"; }
val() { echo "$1" | sed -n "s/^$2=//p"; }

printf -- '---\nname: work\npaths:\n  - %s/repo\ntabs: "x=y"\nremote: upstream\n---\n' "$tmp" > "$up/work.md"
check profile-user "$(sh "$here/profile.sh" "$tmp/repo")" "$up/work.md"
check profile-user-arg "$(sh "$here/profile.sh" "$tmp/repo" "$up")" "$up/work.md"
check profile-other "$(sh "$here/profile.sh" /tmp/elsewhere)" "$plugin/dev-personal.md"
check profile-empty "$(sh "$here/profile.sh" "")" "$plugin/dev-personal.md"
printf -- '---\nname: dev-personal\n---\n' > "$up/dev-personal.md"
check profile-user-fallback "$(sh "$here/profile.sh" /tmp/elsewhere)" "$up/dev-personal.md"
rm "$up/dev-personal.md"
check repo-id "$(sh "$here/repo-id.sh" /a/b)" b-a51458f8
check profiles-valid "$(sh "$here/check-profile.sh" "$plugin"/*.md "$here"/../examples/profiles/*.md "$here"/../examples/profile-pack/dev-flow/profiles/*.md 2>&1 && echo ok)" ok
printf -- '---\nname: wrong\n---\n## Tracker\n- Create: x\n- Body format: html\n' > "$tmp/bad.md"
check profile-invalid "$(sh "$here/check-profile.sh" "$tmp/bad.md" 2>&1 | wc -l | tr -d ' ')" 7
printf -- "---\nname: draft\ncontract: 1\n---\n## Tracker\n## Branch\n## Label\n## Base\n## Host\n- Draft: \`gh pr create --title TITLE\`\n" > "$tmp/draft.md"
check check-profile-draft "$(sh "$here/check-profile.sh" "$tmp/draft.md" 2>&1)" "$tmp/draft.md: Draft line has no --draft"

ctx=$(cd "$here" && sh "$here/ctx.sh")
check ctx-root "$(val "$ctx" ROOT)" "$(cd "$here" && git rev-parse --path-format=absolute --git-common-dir | sed 's|/\.git$||')"
check ctx-style "$(val "$ctx" STYLE)" none
check ctx-norepo "$(cd / && sh "$here/ctx.sh" | sed '/^MISSING=/,$d' | tr '\n' ' ')" "ROOT= PROFILE=dev-personal PROFILE_FILE=$plugin/dev-personal.md PROFILES_DIR=$up REPO_ID= STYLE=none SHARED_TERMS= REMOTE=origin MUX= MUX_OK=1 TABS=git=lazygit;hx=hx .;hunk=hunk diff {mb} --watch "
check ctx-root-arg "$(val "$(cd / && sh "$here/ctx.sh" "root=$here")" ROOT)" "$(val "$ctx" ROOT)"
check ctx-mux-unset "$(val "$(sh "$here/ctx.sh" 'mux=${user_config.mux}')" MUX)" ""
check ctx-mux-none "$(val "$(sh "$here/ctx.sh" mux=none)" MUX_OK)" 1
check ctx-mux-herdr-out "$(val "$(HERDR_ENV='' sh "$here/ctx.sh" mux=herdr)" MUX_OK)" 0
check ctx-tabs-user "$(val "$(cd / && sh "$here/ctx.sh" tabs=a=b)" TABS)" a=b
printf -- "---\nname: jira\ncontract: 1\ntickets: ~/t\nknowledge: ~/vault/Work\n---\n## Tracker\n- Key pattern: \`[A-Z]+-[0-9]+\` (example: \`API-1\`).\n" > "$up/jira.md"
out=$(cd / && sh "$here/ctx.sh" key=API-12)
check ctx-key "$(val "$out" PROFILE) $(val "$out" TICKETS)" "jira $HOME/t"
check ctx-knowledge "$(val "$out" KNOWLEDGE)" "$HOME/vault/Work"
out=$(cd / && sh "$here/ctx.sh" key=API-12x)
check ctx-key-nomatch "$(val "$out" PROFILE) $(val "$out" TICKETS)" "dev-personal "
rm "$up/jira.md"
check ctx-missing "$(val "$(cd / && sh "$here/ctx.sh" mux=nomux0 'tabs=x=nocmd0 .;y=git log')" MISSING)" "nomux0 nocmd0"
check setup-herdr "$(HERDR_ENV=1 sh "$here/setup.sh" | jq -r .mux)" herdr
check setup-tmux "$(HERDR_ENV='' TMUX=x sh "$here/setup.sh" | jq -r .mux)" tmux
check setup-zellij "$(HERDR_ENV='' TMUX='' ZELLIJ=0 sh "$here/setup.sh" | jq -r .mux)" zellij

g init -q "$tmp/origin"
g -C "$tmp/origin" commit -q --allow-empty -m one
g clone -q -o upstream "$tmp/origin" "$tmp/repo" 2>/dev/null
g -C "$tmp/origin" checkout -q -b feature/x
g -C "$tmp/origin" commit -q --allow-empty -m two
g -C "$tmp/repo" fetch -q upstream

out=$(cd "$tmp/repo" && sh "$here/ctx.sh" tabs=a=b "profiles=$up")
printf -- '---\nname: newer\ncontract: 2\npaths:\n  - %s/repo\n---\n' "$tmp" > "$up/newer.md"
check ctx-contract "$(cd "$tmp/repo" && sh "$here/ctx.sh" "profiles=$up" >/dev/null 2>&1 && echo 0 || echo 1)" 1
rm "$up/newer.md"
pack=$tmp/pack/dev-flow
mkdir -p "$pack/profiles" "$pack/dictionaries" "$tmp/u2" "$tmp/none"
printf -- '---\nname: team\ncontract: 1\npaths:\n  - %s/repo\ndictionary: ../dictionaries/team.tsv\n---\n' "$tmp" > "$pack/profiles/team.md"
: > "$pack/dictionaries/team.tsv"
check pack-profile "$(sh "$here/profile.sh" "$tmp/repo" "$tmp/none" "$pack/profiles")" "$pack/profiles/team.md"
printf -- '---\nname: team\npaths:\n  - /nowhere\n---\n' > "$tmp/u2/team.md"
check pack-user-replaces "$(sh "$here/profile.sh" "$tmp/repo" "$tmp/u2" "$pack/profiles")" "$plugin/dev-personal.md"
printf '[{"enabled":false,"projectEnabled":true,"installPath":"%s/pack"},{"enabled":false,"projectEnabled":false,"installPath":"/off"}]' "$tmp" > "$tmp/plugins.json"
mkdir -p "$CLAUDE_CONFIG_DIR/plugins"
echo '{"version":2,"plugins":{}}' > "$CLAUDE_CONFIG_DIR/plugins/installed_plugins.json"
out=$(cd "$tmp/repo" && FAKE_PLUGINS=$tmp/plugins.json sh "$here/ctx.sh" "profiles=$tmp/none")
check pack-skip "$(val "$out" PROFILE)" dev-personal
printf '{"version":2,"plugins":{"team@t":[{"scope":"user","installPath":"%s/pack"}]}}' "$tmp" > "$CLAUDE_CONFIG_DIR/plugins/installed_plugins.json"
out=$(cd "$tmp/repo" && FAKE_PLUGINS=$tmp/plugins.json sh "$here/ctx.sh" "profiles=$tmp/none")
check pack-ctx "$(val "$out" PROFILE) $(val "$out" SHARED_TERMS)" "team $pack/profiles/../dictionaries/team.tsv"
out=$(cd "$tmp/repo" && sh "$here/ctx.sh" tabs=a=b "profiles=$up")
check ctx-profile "$(val "$out" PROFILE) $(val "$out" TABS) $(val "$out" REMOTE)" "work x=y upstream"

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
check start-exists "$(val "$(sh "$here/start.sh" "$tmp/repo" feature/API-1-a main "$tmp/data" 2>&1)" NOTE)" "worktree exists, reused"
mkdir -p "$tmp/repo/.claude/worktrees/feature-API-2-b"
check start-exists-other "$(sh "$here/start.sh" "$tmp/repo" feature/API-2-b main "$tmp/data" 2>&1 || true)" "worktree exists on another branch: $tmp/repo/.claude/worktrees/feature-API-2-b"
rmdir "$tmp/repo/.claude/worktrees/feature-API-2-b"

out=$(sh "$here/review.sh" "$tmp/repo" upstream feature/x main "$tmp/data")
check review-wt "$(val "$out" WT)" "$tmp/repo/.claude/worktrees/review-feature-x"
check review-created "$(val "$out" CREATED_BRANCH)" feature/x
check review-head "$(git -C "$(val "$out" WT)" rev-parse HEAD)" "$(git -C "$tmp/origin" rev-parse feature/x)"
check review-mb "$(val "$out" MB)" "$(git -C "$tmp/repo" rev-parse upstream/main)"
g -C "$tmp/origin" update-ref refs/merge-requests/7/head feature/x
out=$(sh "$here/review.sh" "$tmp/repo" upstream fork-head main "$tmp/data" 7 refs/merge-requests/7/head)
check review-fork "$(val "$out" CREATED_BRANCH) $(git -C "$(val "$out" WT)" rev-parse HEAD)" "pr-7 $(git -C "$tmp/origin" rev-parse feature/x)"
check review-reuse "$(val "$(sh "$here/review.sh" "$tmp/repo" upstream feature/x main "$tmp/data")" REUSED)" 1
g -C "$tmp/repo/.claude/worktrees/review-feature-x" switch -q -c feature/x-fixes
out=$(sh "$here/review.sh" "$tmp/repo" upstream feature/x main "$tmp/data")
check review-reuse-fixes "$(git -C "$tmp/repo/.claude/worktrees/review-feature-x" branch --show-current) $(val "$out" NOTE)" "feature/x "

wt=$tmp/repo/.claude/worktrees/feature-API-1-a
out=$(sh "$here/open.sh" none start "$tmp/repo" "$wt" L abc --session-id s b 'git=lazygit;;hunk=hunk diff {mb}')
check open-none "$(val "$out" RUN | cut -c1-4)" 'cd "'
check open-none-tabs "$(val "$out" TAB | tr '\n' '|')" 'git=lazygit|hunk=hunk diff abc|'
out=$(sh "$here/open.sh" none coordinated "$tmp/repo" "$wt" L abc --session-id s b 'git=lazygit')
check open-coordinated "$(val "$out" RUN | grep -c "Wait for the coordinator's go.")" 1
echo "r=c" > "$tmp/data/$(sh "$here/repo-id.sh" "$tmp/repo")/tabs"
out=$(cd "$tmp/repo" && sh "$here/ctx.sh" tabs=a=b "profiles=$up" "data=$tmp/data")
check ctx-tabs-repo "$(val "$out" TABS)" r=c

mkdir -p "$tmp/ghbin"
cat > "$tmp/ghbin/gh" <<'EOF'
#!/bin/sh
case "$*" in
  "pr view --json number --jq .number") echo 5 ;;
  "api user --jq .login") echo me ;;
  "api --paginate repos/{owner}/{repo}/pulls/5/comments") cat "$FAKE_COMMENTS" ;;
  "api -X POST repos/{owner}/{repo}/pulls/5/comments/1/replies -f body=Done.") echo posted >> "$FAKE_LOG" ;;
  *) echo "unexpected gh $*" >&2; exit 1 ;;
esac
EOF
chmod +x "$tmp/ghbin/gh"
printf '[{"id":1,"path":"a","line":3,"user":{"login":"rev"},"body":"fix"},{"id":2,"path":"b","line":4,"user":{"login":"rev"},"body":"ok"},{"id":9,"in_reply_to_id":2,"user":{"login":"me"},"body":"Done."}]' > "$tmp/comments.json"
gc() { PATH="$tmp/ghbin:$PATH" FAKE_COMMENTS="$tmp/comments.json" FAKE_LOG="$tmp/gh.log" sh "$here/comments-github.sh" "$@"; }
check github-check "$(gc check && echo 0)" 0
check github-list "$(gc list | jq -c '[.[] | .id]')" "[1]"
gc reply 1 Done.
check github-reply "$(cat "$tmp/gh.log")" posted

mkdir -p "$tmp/hunkbin"
cat > "$tmp/hunkbin/hunk" <<'EOF'
#!/bin/sh
printf '%s|' "$@" >> "$FAKE_LOG"; echo >> "$FAKE_LOG"
EOF
chmod +x "$tmp/hunkbin/hunk"
hk() { PATH="$tmp/hunkbin:$PATH" FAKE_LOG="$tmp/hunk.log" sh "$here/comments-hunk.sh" "$@"; }
hk add src/a.ts 12 "Use a set."
hk add src/b.ts 3 "Remove this." "It is not used."
check comments-hunk-add "$(cat "$tmp/hunk.log")" "session|comment|add|--repo|.|--file|src/a.ts|--new-line|12|--summary|Use a set.|--author|claude|
session|comment|add|--repo|.|--file|src/b.ts|--new-line|3|--summary|Remove this.|--author|claude|--rationale|It is not used.|"

mkdir -p "$tmp/herdrbin"
cat > "$tmp/herdrbin/herdr" <<'EOF'
#!/bin/sh
case "$1 $2" in
  "agent list") [ -n "${FAKE_AGENTS:-}" ] && { echo "$FAKE_AGENTS"; exit 0; }; echo '{"result":{"agents":[{"agent":"claude","cwd":"/w/a","pane_id":"w1:p1"},{"agent":"codex","cwd":"/w/b","pane_id":"w2:p1"},{"agent":"claude","cwd":"/w/c","pane_id":"w3:p1","workspace_id":"w3","agent_status":"idle"},{"agent":"claude","cwd":"/w/c","pane_id":"w4:p1","workspace_id":"w4","agent_status":"working"}]}}' ;;
  "agent prompt"|"agent focus"|"pane run") shift 2; printf '%s|' "$@" >> "$FAKE_LOG"; echo >> "$FAKE_LOG" ;;
  "workspace create") echo '{"result":{"workspace":{"workspace_id":"w9"},"tab":{"tab_id":"w9:t1"},"root_pane":{"pane_id":"w9:p1"}}}' ;;
  "pane split") shift 2; { printf 'split|'; printf '%s|' "$@"; } >> "$FAKE_LOG"; echo >> "$FAKE_LOG"; echo '{"result":{"pane":{"pane_id":"w9:p2"}}}' ;;
  "pane get") echo '{"result":{"pane":{"workspace_id":"w1","tab_id":"w1:t1"}}}' ;;
  "pane list") echo '{"result":{"panes":[{"pane_id":"w1:p1"},{"pane_id":"w1:p4"}]}}' ;;
  "pane process-info") [ "$4" = w1:p4 ] && pid=77 || pid=1; echo "{\"result\":{\"process_info\":{\"foreground_processes\":[{\"pid\":$pid}]}}}" ;;
  "pane move") shift 2; { printf 'move|'; printf '%s|' "$@"; } >> "$FAKE_LOG"; echo >> "$FAKE_LOG" ;;
  "tab create") shift 2; { printf 'tab|'; printf '%s|' "$@"; } >> "$FAKE_LOG"; echo >> "$FAKE_LOG"; echo '{"result":{"root_pane":{"pane_id":"w1:p9"}}}' ;;
  "notification show") shift 2; { printf 'notify|'; printf '%s|' "$@"; } >> "$FAKE_LOG"; echo >> "$FAKE_LOG" ;;
  *) echo "unexpected herdr $*" >&2; exit 1 ;;
esac
EOF
chmod +x "$tmp/herdrbin/herdr"
hp() { env -u TMUX -u ZELLIJ PATH="$tmp/herdrbin:$PATH" FAKE_LOG="$tmp/herdr.log" "$@"; }
hp sh "$here/mux-herdr.sh" prompt /w/a /dev-flow-feedback
check herdr-prompt "$(cat "$tmp/herdr.log")" "w1:p1|/dev-flow-feedback|"
check herdr-prompt-none "$(hp sh "$here/mux-herdr.sh" prompt /w/b x 2>&1 || echo exit1)" "found 0 Claude agents in herdr with cwd /w/b, want 1. Agents with that cwd: w2:p1 codex.
exit1"
check herdr-prompt-many "$(hp env -u HERDR_WORKSPACE_ID sh "$here/mux-herdr.sh" prompt /w/c x 2>&1 || echo exit1)" "found 2 Claude agents in herdr with cwd /w/c, want 1. Agents with that cwd: w3:p1 claude idle, w4:p1 claude working.
exit1"
check herdr-prompt-nolist "$(hp FAKE_AGENTS='{"result":{}}' sh "$here/mux-herdr.sh" prompt /w/a x 2>&1 || echo exit1)" "found 0 Claude agents in herdr with cwd /w/a, want 1. No agent has that cwd.
exit1"
rm -f "$tmp/herdr.log"
hp HERDR_WORKSPACE_ID=w4 sh "$here/mux-herdr.sh" prompt /w/c y
check herdr-prompt-same-workspace "$(cat "$tmp/herdr.log")" "w4:p1|y|"
rm "$tmp/herdr.log"
hp HERDR_ENV=1 sh "$here/prompt.sh" /w/a /dev-flow-feedback
check prompt-sh "$(cat "$tmp/herdr.log")" "w1:p1|/dev-flow-feedback|"
check prompt-sh-none "$(hp env -u HERDR_ENV sh "$here/prompt.sh" /w/a x 2>&1 || echo exit1)" "no terminal tool found
exit1"
check prompt-sh-tmux "$(env -u HERDR_ENV -u ZELLIJ TMUX=x sh "$here/prompt.sh" /w/a x 2>&1 || echo exit1)" "prompt: not supported by tmux
exit1"

if command -v node >/dev/null && node -e 'process.exit(Number(process.versions.node.split(".")[0]) < 23 ? 1 : 0)'; then
  check devflow-open-notes "$(node "$here/../hunk/devflow/notes.test.ts" 2>/dev/null)" ok
fi

export XDG_DATA_HOME="$tmp/xdgdata"
check install-hunk-none "$(PATH=/usr/bin:/bin sh "$here/install-hunk.sh"; ls "$tmp/xdgdata" 2>/dev/null)" "NOTE=hunk not found, the Hunk extension is not installed"
mkdir -p "$tmp/config/hunk/extensions" && echo old > "$tmp/config/hunk/extensions/devflow.ts"
check install-hunk "$(PATH="$tmp/hunkbin:$PATH" sh "$here/install-hunk.sh" | sed "s|$tmp|T|" | sort | tr '\n' ' ')" "INSTALLED=T/config/hunk/extensions/devflow/index.tsx INSTALLED=T/config/hunk/extensions/devflow/notes.ts INSTALLED=T/xdgdata/claude-dev-flow/bin/coordinate.sh INSTALLED=T/xdgdata/claude-dev-flow/bin/hunk.sh INSTALLED=T/xdgdata/claude-dev-flow/bin/mux-herdr.sh INSTALLED=T/xdgdata/claude-dev-flow/bin/mux-tmux.sh INSTALLED=T/xdgdata/claude-dev-flow/bin/mux-zellij.sh INSTALLED=T/xdgdata/claude-dev-flow/bin/notes-archive.sh INSTALLED=T/xdgdata/claude-dev-flow/bin/prompt.sh INSTALLED=T/xdgdata/claude-dev-flow/bin/repo-id.sh REMOVED=T/config/hunk/extensions/devflow.ts "
check install-hunk-again "$(PATH="$tmp/hunkbin:$PATH" sh "$here/install-hunk.sh")" ""

nwt=$tmp/repo/.claude/worktrees/notes-a
g -C "$tmp/repo" worktree add -q -b notes-a "$nwt"
nbrief=$tmp/xdgdata/claude-dev-flow/briefs/$(sh "$here/repo-id.sh" "$tmp/repo")/notes-a.md
mkdir -p "$(dirname "$nbrief")" && printf '# API-2: Notes\nWorktree: %s\n' "$nwt" > "$nbrief"
sh "$tmp/xdgdata/claude-dev-flow/bin/notes-archive.sh" "$nwt" '{"event":"removed"}'
check notes-archive "$(cat "${nbrief%.md}.notes.jsonl")" '{"event":"removed"}'
check notes-archive-nobrief "$(sh "$tmp/xdgdata/claude-dev-flow/bin/notes-archive.sh" "$tmp/repo" '{}' && echo 0)" 0
mkdir -p "$tmp/hunklist" "$tmp/tickets/API-2"
printf '#!/bin/sh\necho %s\n' "'{\"comments\":[{\"noteId\":\"u1\"}]}'" > "$tmp/hunklist/hunk" && chmod +x "$tmp/hunklist/hunk"
out=$(PATH="$tmp/hunklist:$PATH" sh "$here/cleanup.sh" none "$tmp/repo" "$nwt" "$tmp/xdgdata/claude-dev-flow/briefs" "$tmp/tickets")
check cleanup-notes "$(val "$out" SAVED_NOTES)" "$tmp/tickets/API-2/notes/repo.jsonl"
check cleanup-notes-lines "$(jq -c '[.event, (.notes | length)]' "$tmp/tickets/API-2/notes/repo.jsonl" | tr '\n' ' ')" '["removed",0] ["closed",1] '
check cleanup-notes-moved "$([ -e "${nbrief%.md}.notes.jsonl" ] && echo 1 || echo 0)" 0
check install-hunk-runs "$(hp HERDR_ENV=1 sh "$tmp/xdgdata/claude-dev-flow/bin/prompt.sh" /w/b x 2>&1 || echo exit1)" "found 0 Claude agents in herdr with cwd /w/b, want 1. Agents with that cwd: w2:p1 codex.
exit1"

rm -f "$tmp/herdr.log"
check herdr-workspace "$(hp sh "$here/mux-herdr.sh" workspace /d/API-9 API-9 'claude x') $(cat "$tmp/herdr.log")" "w9 w9:p1|claude x|"
rm -f "$tmp/herdr.log"
check herdr-split "$(hp HERDR_PANE_ID=w9:p1 sh "$here/mux-herdr.sh" split /d/K 'hunk diff -- PLAN.md') $(cat "$tmp/herdr.log" | tr '\n' ' ')" "w9:p2 split|w9:p1|--direction|right|--cwd|/d/K| w9:p2|hunk diff -- PLAN.md| "
check herdr-split-nopane "$(hp env -u HERDR_PANE_ID sh "$here/mux-herdr.sh" split /d/K x 2>&1 || echo exit1)" "split: no current herdr pane
exit1"
rm -f "$tmp/herdr.log"
hp sh "$here/mux-herdr.sh" place /w/a beside 77 hunk 'hunk diff m --watch'
hp sh "$here/mux-herdr.sh" place /w/a tab 77 hunk 'hunk diff m --watch'
check herdr-place-found "$(cat "$tmp/herdr.log")" "move|w1:p4|--tab|w1:t1|--target-pane|w1:p1|--split|right|--focus|
move|w1:p4|--new-tab|--workspace|w1|--label|hunk|--focus|"
rm -f "$tmp/herdr.log"
hp sh "$here/mux-herdr.sh" place /w/a beside '' hunk 'hunk diff m --watch'
hp sh "$here/mux-herdr.sh" place /w/a tab 5 hunk 'hunk diff m --watch'
check herdr-place-new "$(cat "$tmp/herdr.log")" "split|w1:p1|--direction|right|--cwd|/w/a|
w9:p2|hunk diff m --watch|
tab|--workspace|w1|--cwd|/w/a|--label|hunk|--focus|
w1:p9|hunk diff m --watch|"
rm -f "$tmp/herdr.log"
hp sh "$here/mux-herdr.sh" agent /w/a
check herdr-agent "$(cat "$tmp/herdr.log")" "w1:p1|"
check herdr-agent-none "$(hp sh "$here/mux-herdr.sh" agent /w/b 2>&1 || echo exit1)" "found 0 Claude agents in herdr with cwd /w/b, want 1. Agents with that cwd: w2:p1 codex.
exit1"
check tmux-split "$(env TMUX=x sh "$here/mux-tmux.sh" split /d c 2>&1 || echo exit1)" "split: not supported by tmux
exit1"
check tmux-workspace "$(env TMUX=x sh "$here/mux-tmux.sh" workspace /d L c 2>&1 || echo exit1)" "workspace: not supported by tmux
exit1"
cz() { env GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t sh "$here/coordinate.sh" "$@"; }
out=$(cz API-9 "$tmp/orch")
check coordinate-new "$(val "$out" DIR) $(val "$out" CREATED) $(git -C "$tmp/orch" rev-list --count HEAD) $(git -C "$tmp/orch" ls-files | tr '\n' ' ')" "$tmp/orch/API-9 1 1 API-9/PLAN.md API-9/inbox.md "
check coordinate-plan "$(grep -c '^# ' "$tmp/orch/API-9/PLAN.md") $(grep -c '^Inbox read: 0$' "$tmp/orch/API-9/PLAN.md") $(head -1 "$tmp/orch/API-9/PLAN.md")" "6 1 # Goal"
out=$(cz API-9 "$tmp/orch")
check coordinate-again "$(val "$out" CREATED) $(git -C "$tmp/orch" rev-list --count HEAD)" "0 1"
cz API-10 "$tmp/orch" >/dev/null
check coordinate-one-repo "$(git -C "$tmp/orch" rev-list --count HEAD) $([ -e "$tmp/orch/API-10/.git" ] && echo nested || echo flat) $(git -C "$tmp/orch/API-10" rev-parse --show-toplevel)" "2 flat $tmp/orch"
check coordinate-badkey "$(cz ../x "$tmp/orch" 2>&1 || echo exit1)" "bad key: ../x
exit1"
check coordinate-default "$(HOME="$tmp/home" cz API-8 "\${user_config.orchestrator_dir}" | sed -n 's/^DIR=//p')" "$XDG_DATA_HOME/claude-dev-flow/tickets/API-8"
tilde=$(printf '\176')
check coordinate-tilde "$(HOME="$tmp/home" cz API-7 "$tilde/tk" | sed -n 's/^DIR=//p')" "$tmp/home/tk/API-7"
ln -s "$tmp/orch" "$tmp/orchlink"
check coordinate-resolved "$(cz API-9 "$tmp/orchlink" | sed -n 's/^DIR=//p')" "$tmp/orch/API-9"

rm -f "$tmp/herdr.log"
check herdr-notify "$(hp sh "$here/mux-herdr.sh" notify 'T 1' 'B 2'; cat "$tmp/herdr.log")" "notify|T 1|--body|B 2|--sound|request|"
check tmux-notify "$(env TMUX=x sh "$here/mux-tmux.sh" notify T B 2>&1 || echo exit1)" "notify: not supported by tmux
exit1"
rm -f "$tmp/herdr.log"
d9=$tmp/orch/API-9
out=$(hp HERDR_ENV=1 FAKE_AGENTS="{\"result\":{\"agents\":[{\"agent\":\"claude\",\"cwd\":\"$d9\",\"pane_id\":\"w5:p1\"}]}}" sh "$here/report.sh" "$d9" "/r/my svc" ready 'Slice done.
All tests pass. a\nb \c end')
check report-delivered "$(val "$out" DELIVERED) $(tail -1 "$d9/inbox.md" | cut -f2- | tr '\t' '|') $(cat "$tmp/herdr.log")" '1 /r/my svc|ready|Slice done. All tests pass. a\nb \c end w5:p1|/dev-flow-coordinate API-9 inbox|'
rm -f "$tmp/herdr.log"
out=$(hp HERDR_ENV=1 sh "$here/report.sh" "$d9" /r/svc question "Which field?")
check report-notify "$(val "$out" DELIVERED) $(wc -l < "$d9/inbox.md" | tr -d ' ') $(cat "$tmp/herdr.log")" "0 2 notify|API-9: question|--body|/r/svc: Which field?|--sound|request|"
check report-badtype "$(sh "$here/report.sh" "$d9" /r/svc "done" x 2>&1 || echo exit1)" "type must be ready, question, contract, or summary
exit1"

mkdir -p "$tmp/rp/a/.git" "$tmp/rp/g/b/.git" "$tmp/rp/a/.claude/worktrees/x" "$tmp/rp/tickets/.git" "$tmp/rp/d/e/f/.git"
echo "gitdir: x" > "$tmp/rp/a/.claude/worktrees/x/.git"
printf -- '---\nname: rp\npaths:\n  - %s/rp/**\n---\n' "$tmp" > "$tmp/rp.md"
check repos-list "$(sh "$here/repos.sh" "$tmp/rp.md" "$tmp/rp/tickets" | tr '\n' ' ')" "$tmp/rp/a $tmp/rp/g/b "
check repos-star "$(sh "$here/repos.sh" "$plugin/dev-personal.md")" ""
printf -- '---\nname: rp\npaths:\n  - %s/rp/\n---\n' "$tmp" > "$tmp/rp2.md"
check repos-slash "$(sh "$here/repos.sh" "$tmp/rp2.md" "$tmp/rp/tickets" | tr '\n' ' ')" "$tmp/rp/a $tmp/rp/g/b "

g init -q "$tmp/cc"
ccid=$(sh "$here/repo-id.sh" "$tmp/cc")
mkdir -p "$tmp/ccdata/$ccid"
printf '# API-9: x\nWorktree: %s\n\n## Coordination\nCoordinator: /d/API-9\n' "$tmp/cc" > "$tmp/ccdata/$ccid/x.md"
check coord-context "$(printf '{"cwd":"%s","source":"clear"}' "$tmp/cc" | sh "$here/coord-context.sh" "$tmp/ccdata")" "Coordinator: /d/API-9. Read /d/API-9/PLAN.md."
check coord-context-none "$(printf '{"cwd":"/","source":"clear"}' | sh "$here/coord-context.sh" "$tmp/ccdata"; echo "exit=$?")" "exit=0"
mkdir -p "$XDG_DATA_HOME/claude-dev-flow/briefs/$ccid"
cp "$tmp/ccdata/$ccid/x.md" "$XDG_DATA_HOME/claude-dev-flow/briefs/$ccid/x.md"
check coord-context-default "$(printf '{"cwd":"%s","source":"clear"}' "$tmp/cc" | sh "$here/coord-context.sh")" "Coordinator: /d/API-9. Read /d/API-9/PLAN.md."

mkdir -p "$tmp/olddata/r-12345678" "$tmp/olddata/ste100"
printf 'Worktree: /w\n' > "$tmp/olddata/r-12345678/s.md"
echo pr > "$tmp/olddata/r-12345678/s.pr.md"
echo keep > "$tmp/olddata/r-12345678/repo-dictionary.tsv"
echo keep > "$tmp/olddata/ste100/notes.md"
out=$(cd / && sh "$here/ctx.sh" "data=$tmp/olddata")
check ctx-briefs "$(val "$out" BRIEFS)" "$XDG_DATA_HOME/claude-dev-flow/briefs"
check ctx-briefs-moved "$(cd "$XDG_DATA_HOME/claude-dev-flow/briefs/r-12345678" && find . -type f | sort | tr '\n' ' ')$(cd "$tmp/olddata" && find . -type f | sort | tr '\n' ' ')" "./s.md ./s.pr.md ./r-12345678/repo-dictionary.tsv ./ste100/notes.md "

gd() { o=$(jq -cn --arg c "$1" --arg d "$2" '{tool_input:{command:$c},cwd:$d}' | sh "$here/guard.sh"); if [ -n "$o" ]; then printf %s "$o" | jq -r .hookSpecificOutput.permissionDecision; else echo allow; fi; }
check guard-nondraft "$(gd 'gh pr create --title t --body-file f' /)" deny
check guard-nondraft-chain "$(gd 'git push -u origin b && gh pr create --title t' /)" deny
check guard-draft "$(gd 'gh pr create --draft --title t --body-file f' /)" allow
check guard-glab "$(gd 'glab mr create -t t' /)" deny
check guard-other "$(gd 'git status' /)" allow
check guard-commit-msg "$(gd 'git commit -m "Use gh pr create; then git push"' /)" allow
check guard-echo-text "$(gd 'echo run gh pr create later' /)" allow
check guard-heredoc "$(gd "$(printf 'cat > f <<EOF\ngh pr create --fill\nEOF')" /)" allow
check guard-short-d "$(gd 'gh pr create -d --title t' /)" allow
check guard-draft-false "$(gd 'gh pr create --draft=false --title t' /)" deny
check guard-repo-flag "$(gd 'gh -R o/r pr create --title t' /)" deny
check guard-draft-elsewhere "$(gd 'gh pr create --title t; echo --draft' /)" deny
check guard-newline "$(gd "$(printf 'git status\ngh pr create --title t')" /)" deny
check guard-ready "$(gd 'gh pr ready 5' /)" deny
check guard-unparsable "$(gd 'echo "unclosed' /)" allow
printf '# API-9: x\nWorktree: %s\n\n## Coordination\nCoordinator: %s\n' "$tmp/cc" "$tmp/orch/API-9" > "$XDG_DATA_HOME/claude-dev-flow/briefs/$ccid/x.md"
awk -v l="- [working] $tmp/cc | b | $tmp/cc | x |" '{ print } $0 == "# Repos" { print l }' "$tmp/orch/API-9/PLAN.md" > "$tmp/p" && mv "$tmp/p" "$tmp/orch/API-9/PLAN.md"
check guard-push-early "$(gd 'git push -u origin b' "$tmp/cc")" deny
check guard-push-early-C "$(gd "git -C $tmp/cc push origin b" /)" deny
check guard-push-free "$(gd 'git push' "$tmp/repo")" allow
check guard-push-quoted-C "$(gd "git -C \"$tmp/cc\" push" /)" deny
check guard-push-cd "$(gd "cd $tmp/cc && git push" /)" deny
check guard-push-opts "$(gd 'git -c k=v --no-pager push' "$tmp/cc")" deny
check guard-push-path "$(gd '/usr/bin/git push' "$tmp/cc")" deny
check guard-push-subshell "$(gd '(git push)' "$tmp/cc")" deny
check guard-pr-early "$(gd 'gh pr create --draft --title t' "$tmp/cc")" deny
check guard-commit-in-wt "$(gd 'git commit -m "before git push"' "$tmp/cc")" allow
sed "s|^- \[working\] $tmp/cc |- [pr] $tmp/cc |" "$tmp/orch/API-9/PLAN.md" > "$tmp/p" && mv "$tmp/p" "$tmp/orch/API-9/PLAN.md"
check guard-push-go "$(gd 'git push -u origin b' "$tmp/cc")" allow

out=$(sh "$here/start.sh" "$tmp/repo" feature/API-3-c main "$tmp/data")
cwt=$(val "$out" WT)
cbrief=$(val "$out" BRIEF)
printf 'Session: s\nWorkspace: w1\n' > "$cbrief"
echo pr > "${cbrief%.md}.pr.md"
echo review > "${cbrief%.md}.review.md"
echo x > "$cwt/new.txt"
check cleanup-dirty "$(sh "$here/cleanup.sh" none "$tmp/repo" "$cwt" "$tmp/data" 2>&1 >/dev/null || true)" "worktree has changes that are not committed: $cwt"
rm "$cwt/new.txt"
out=$(sh "$here/cleanup.sh" none "$tmp/repo" "$cwt" "$tmp/data")
check cleanup-branch "$(val "$out" REMOVED_BRANCH) $([ -e "$cwt" ] && echo wt || echo nowt) $([ -e "$(val "$out" REMOVED_BRIEF)" ] && echo brief || echo nobrief)" "feature/API-3-c nowt nobrief"
check cleanup-results "$(ls "${cbrief%.md}".pr.md "${cbrief%.md}".review.md 2>/dev/null)" ""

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
if command -v zellij >/dev/null; then
  g -C "$tmp/repo" worktree add -q "$tmp/zwt" -b zj
  mz() { env -u ZELLIJ sh "$here/mux-zellij.sh" "$@"; }
  w=$(mz open "$tmp/repo" "$tmp/zwt" "API-2.b" 0 "pwd > $tmp/zc")
  mz tab "$w" "$tmp/zwt" git true
  mz start "$w"
  check zellij-tabs "$(mz tabs "$w")" "claude git "
  i=0; until [ -s "$tmp/zc" ] || [ $i -ge 50 ]; do sleep 0.1; i=$((i + 1)); done
  check zellij-cwd "$(cat "$tmp/zc")" "$tmp/zwt"
  mz remove "$w" "$tmp/zwt"
  check zellij-removed "$([ -e "$tmp/zwt" ] && echo 1 || echo 0)" 0
fi
mkdir "$tmp/hb"
cat > "$tmp/hb/herdr" <<'EOF'
#!/bin/sh
case "$1 $2" in
  "worktree open") echo '{"result":{"workspace":{"workspace_id":"wN"},"tab":{"tab_id":"t"},"root_pane":{"pane_id":"p"}}}' ;;
  "workspace list") cat "$FAKE_LIST" ;;
esac
EOF
cat > "$tmp/hb/nc" <<'EOF'
#!/bin/sh
cat > "$FAKE_NC"
EOF
chmod +x "$tmp/hb/herdr" "$tmp/hb/nc"
hsort() {
  printf '%s' "$1" | jq -c '{result:{workspaces:map({workspace_id:.[0],label:.[1],worktree:(if .[2] == "" then null else {repo_root:.[2],is_linked_worktree:.[3]} end)})}}' > "$tmp/hl"
  rm -f "$tmp/hnc"
  w=$(PATH="$tmp/hb:$PATH" FAKE_LIST="$tmp/hl" FAKE_NC="$tmp/hnc" sh "$here/mux-herdr.sh" open r wt "$2" 0 true)
  echo "$w $(jq -r .params.insert_index "$tmp/hnc" 2>/dev/null || echo none)"
}
check herdr-sort-mid "$(hsort '[["w1","a","/a",false],["w2","x","",false],["w3","a-1","/a",true],["w4","a-3","/a",true],["wN","a-2","/a",true]]' a-2)" "wN 3"
check herdr-sort-last "$(hsort '[["w1","a","/a",false],["wN","a-9","/a",true],["w3","a-1","/a",true],["w2","x","",false]]' a-9)" "wN 3"
check herdr-sort-primary "$(hsort '[["w1","a","/a",false],["w2","x","",false],["wN","a-1","/a",true]]' a-1)" "wN 1"
check herdr-sort-alone "$(hsort '[["w2","x","",false],["wN","a-1","/a",true]]' a-1)" "wN none"
echo ok
