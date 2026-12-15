#!/bin/sh
# Live smoke test of /dev-flow-coordinate with real Claude sessions, in herdr, on throwaway repos.
# It tests the installed plugin (the main checkout), not this worktree. It costs real model calls.
set -eu
here=$(cd "$(dirname "$0")" && pwd)
key=smoke-1
profile=${XDG_CONFIG_HOME:-$HOME/.config}/dev-flow/profiles/smoke.md
briefs=${XDG_DATA_HOME:-$HOME/.local/share}/claude-dev-flow/briefs
tools="Skill Bash Read Write Edit Glob Grep"
answer="I confirm svc-api and web-ui with the proposed branch. Do not use docs-site. For each question, use the simplest choice."
g() { git -c user.name=smoke -c user.email=smoke@example.com -c init.defaultBranch=main "$@"; }
field() {
  awk -F ' [|] ' -v repo="$S/repos/$1" -v n="$2" '
    /^- \[[a-z]+\] / { r = $1; sub(/^- \[[a-z]+\] /, "", r); if (r == repo) { v = $(n + 1); sub(/ *[|]? *$/, "", v); print v } }
  ' "$S/tickets/$key/PLAN.md"
}
fails=0
ok() { if [ "$2" = "$3" ]; then echo "PASS $1"; else echo "FAIL $1: got '$2', want '$3'"; fails=$((fails + 1)); fi; }

setup() {
  [ ! -e "$profile" ] || { echo "$profile exists. Run clean first." >&2; exit 1; }
  # A fixed path: Claude Code keys folder trust on the repo path, so the trust dialogs come only on the first run.
  [ ! -e /tmp/devflow-smoke ] || { echo "/tmp/devflow-smoke exists. Run: sh $0 clean $(cd /tmp/devflow-smoke && pwd -P)" >&2; exit 1; }
  mkdir /tmp/devflow-smoke
  S=$(cd /tmp/devflow-smoke && pwd -P)
  mkdir -p "$S/origins" "$S/repos" "$S/tracker" "$(dirname "$profile")"
  for r in svc-api web-ui docs-site; do
    g init -q --bare "$S/origins/$r.git"
    g init -q "$S/repos/$r"
    echo "# $r" > "$S/repos/$r/README.md"
    g -C "$S/repos/$r" add README.md
    g -C "$S/repos/$r" commit -q -m init
    git -C "$S/repos/$r" remote add origin "$S/origins/$r.git"
    git -C "$S/repos/$r" push -q origin main
    git -C "$S/repos/$r" remote set-head origin main
  done
  printf '%s\n' '{"key":"smoke-1","summary":"Retry the export in svc-api and show the retry count in web-ui","description":"The export endpoint in svc-api stops on the first network error. The web-ui export page does not show retries.\n\nAcceptance criteria:\n- svc-api tries the export 3 times.\n- web-ui shows the retry count.","links":[]}' > "$S/tracker/$key.json"
  printf -- "---\nname: smoke\ncontract: 1\npaths:\n  - %s/repos/**\ntickets: %s/tickets\nknowledge: %s/vault\n---\n\n# smoke\n\n## Tracker\nA fake tracker for the smoke test.\n- Key pattern: \`smoke-[0-9]+\`.\n- Read: \`cat \"%s/tracker/KEY.json\"\`\n- Keep: \`.summary\`, \`.description\`, acceptance criteria from the description.\n- Related keys: none.\n- Link: \`https://tracker.invalid/browse/KEY\`\n\n## Branch\n- Format: \`feature/KEY-camelCaseSummary\`.\n\n## Label\n\`printf %%s \"BRANCH\" | sed 's#/#-#g'\`\n\n## Base\n\`main\`\n\n## Host\n- Draft: \`sh \"%s/fake-pr.sh\" --draft TITLE BODY BASE BRANCH\`\n" "$S" "$S" "$S" "$S" "$S" > "$profile"
  cat > "$S/fake-pr.sh" <<'EOF'
#!/bin/sh
l=$(dirname "$0")/pr.log
printf '%s|' "$@" >> "$l"; echo >> "$l"
echo "https://example.invalid/pr/$(wc -l < "$l" | tr -d ' ')"
EOF
  sh "$here/check-profile.sh" "$profile" >&2
  sh "$here/coordinate.sh" "$key" "$S/tickets" >/dev/null
  echo "$S"
}

run() {
  cd "$S/tickets/$key"
  # No HERDR_PANE_ID, so that the plan pane does not split the pane of the session that runs this test.
  env -u HERDR_PANE_ID claude -p "/dev-flow-coordinate $key" --allowedTools "$tools" --output-format json < /dev/null > "$S/run1.json"
  sid=$(jq -r .session_id "$S/run1.json")
  env -u HERDR_PANE_ID claude -p --resume "$sid" "$answer" --allowedTools "$tools" --output-format json < /dev/null > "$S/run2.json"
  # Record the focus right after the repo workspaces open. Later notifications or a user click can move it.
  herdr workspace list | jq -r '.result.workspaces[] | select(.focused) | .workspace_id' > "$S/focus-after-open"
  env -u HERDR_PANE_ID claude -p --resume "$sid" "The plan is good. Go." --allowedTools "$tools" --output-format json < /dev/null > "$S/run3.json"
  # The sandbox repo sessions stop at the trust dialog, so these reports come from report.sh, as /dev-flow-report runs it.
  env -u HERDR_ENV sh "$here/report.sh" "$S/tickets/$key" "$S/repos/svc-api" ready "Slice 1 is done and reviewed." >/dev/null
  env -u HERDR_ENV sh "$here/report.sh" "$S/tickets/$key" "$S/repos/svc-api" contract "Export response: add field maxAttempts, type number, always present, value 3." >/dev/null
  env -u HERDR_PANE_ID claude -p --resume "$sid" "/dev-flow-coordinate $key inbox" --allowedTools "$tools" --output-format json < /dev/null > "$S/run4.json"
  # The work and the PR summary files, as the repo sessions and /dev-flow-feedback make them.
  for r in svc-api web-ui; do
    w=$(field "$r" 2)
    echo "retry in $r" > "$w/export.txt"
    g -C "$w" add export.txt
    g -C "$w" commit -q -m "$key: $r slice"
    b=$(field "$r" 3)
    printf '%s\n\n## Summary\n- Retry the export.\n\n## Ticket\n%s\n' "$key: retry the export ($r)" "$key" > "${b%.md}.pr.md"
  done
  env -u HERDR_PANE_ID claude -p --resume "$sid" "Both repo sessions finished their slices and committed them. The reviews are complete. Open the draft PRs for svc-api and web-ui." --allowedTools "$tools" --output-format json < /dev/null > "$S/run5.json"
  cd - >/dev/null
}

check() {
  plan=$S/tickets/$key/PLAN.md
  ok goal "$(grep -c "^$key: " "$plan")" 1
  ok decisions "$(sed -n '/^# Decisions/,/^# Handoff/p' "$plan" | grep -q '^- ' && echo some)" some
  ok repos "$(sed -n '/^# Repos/,/^# Slices/p' "$plan" | grep -c '^- \[')" 2
  ok no-docs-site "$(sed -n '/^# Repos/,/^# Slices/p' "$plan" | grep -c 'docs-site' || true)" 0
  ok docs-site-worktrees "$(git -C "$S/repos/docs-site" worktree list | wc -l | tr -d ' ')" 1
  ok contracts "$(sed -n '/^# Contracts/,/^# Repos/p' "$plan" | grep -q '^- ' && echo some)" some
  ok slices "$(sed -n '/^# Slices/,/^# Decisions/p' "$plan" | grep -cE '^[0-9]+\. \[ \] ')" 2
  subjects=$(git -C "$S/tickets" log --format=%s | sed 's/^[^:]*: //')
  ok commits "$(for c in 'ticket folder' 'decisions and repos' 'repo sessions' plan dispatch inbox 'draft PRs'; do printf %s "$subjects" | grep -qx "$c" || printf '%s,' "$c"; done)" ""
  ok inbox-read "$([ "$(sed -n 's/^Inbox read: //p' "$plan")" -ge 2 ] && echo 2+)" 2+
  ok svc-api-reviewed "$(grep -cE "^- \[(review|pr)\] $S/repos/svc-api " "$plan")" 1
  ok contract-updated "$(sed -n '/^# Contracts/,/^# Repos/p' "$plan" | grep -q 'maxAttempts' && echo some)" some
  # The repo sessions stop at the trust dialog of the new repos, so a go can only reach question here.
  ok dispatched "$(sed -n '/^# Repos/,/^# Slices/p' "$plan" | grep -cE '^- \[(working|question|review|pr)\]')" 2
  for r in svc-api web-ui; do
    branch=$(field "$r" 1) wt=$(field "$r" 2) brief=$(field "$r" 3)
    ok "$r-branch" "$(git -C "$wt" branch --show-current 2>/dev/null)" "$branch"
    ok "$r-brief-dir" "$(dirname "$(dirname "$brief")")" "$briefs"
    ok "$r-coordinator" "$(sed -n 's/^Coordinator: //p' "$brief" 2>/dev/null)" "$S/tickets/$key"
    w=$(sed -n 's/^Workspace: //p' "$brief" 2>/dev/null)
    ok "$r-no-focus" "$([ -n "$w" ] && ! grep -qx "$w" "$S/focus-after-open" && echo false)" false
  done
  wt=$(field svc-api 2)
  s=$(cd "$wt" && claude -p "Reply with the word ok only." --model haiku --output-format json < /dev/null | jq -r .session_id)
  ok hook "$(cd "$wt" && claude -p --resume "$s" "Which coordinator folder does this worktree report to? Reply with only the path, or the word none." --model haiku --output-format json < /dev/null | jq -r .result)" "$S/tickets/$key"
  ok draft-calls "$(grep -c -- '--draft' "$S/pr.log" 2>/dev/null)" 2
  ok repos-pr "$(sed -n '/^# Repos/,/^# Slices/p' "$plan" | grep -cE '^- \[pr\] .*https://example\.invalid/pr/[0-9]+')" 2
  for r in svc-api web-ui; do ok "$r-pushed" "$(git -C "$S/origins/$r.git" branch --list "$(field "$r" 1)" | wc -l | tr -d ' ')" 1; done
  note=$S/vault/smoke/$key.md
  ok note "$([ -f "$note" ] && grep -q 'https://tracker.invalid/browse/smoke-1' "$note" && [ "$(grep -c 'https://example.invalid/pr/' "$note")" -ge 2 ] && grep -q 'Decisions' "$note" && echo ok)" ok
  echo "COST=$(jq -s 'map(.total_cost_usd) | add' "$S"/run*.json)"
  [ "$fails" -eq 0 ]
}

clean() {
  for f in "$briefs"/svc-api-*/*.md "$briefs"/web-ui-*/*.md; do
    [ -f "$f" ] || continue
    case $(sed -n 's/^Worktree: //p' "$f") in "$S"/*) ;; *) continue ;; esac
    w=$(sed -n 's/^Workspace: //p' "$f")
    [ -z "$w" ] || herdr workspace close "$w" >/dev/null 2>&1 || true
    rm -f "$f" "${f%.md}.pr.md" "${f%.md}.review.md"
    rmdir "$(dirname "$f")" 2>/dev/null || true
  done
  case $S in /tmp/devflow-smoke|/private/tmp/devflow-smoke) rm -rf "$S" ;; esac
  rm -f "$profile"
}

case ${1:-} in
  all) S=$(setup); echo "S=$S"; run; if check; then clean; echo PASSED; else echo "FAILED. Kept $S. Run: sh $0 clean $S"; exit 1; fi ;;
  setup) setup ;;
  run) S=$2; run ;;
  check) S=$2; check ;;
  clean) S=$2; clean ;;
  *) echo "usage: smoke-coordinator.sh all | setup | run S | check S | clean S" >&2; exit 2 ;;
esac
