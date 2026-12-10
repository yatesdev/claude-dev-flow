---
name: dev-flow-start
description: >-
  Start work on a ticket: create a git worktree under <repo>/.claude/worktrees/ and open
  it as a herdr workspace with four tabs: claude (seeded with a ticket brief), git
  (lazygit), hx, and hunk (branch diff). Ticket source and branch rules come from the
  dev-flow profile for the repo (dev-incremental: Jira; dev-personal: GitHub issue or
  none). Also opens a workspace for an existing worktree. Use when the user runs
  "/dev-flow-start", asks to "start a worktree for TICKET", "spin up a workspace for
  API-123", "start work on issue 42", or gives a ticket and asks for a new workspace.
---

# Start a ticket workspace

Run each step in order. Read IDs from command JSON. Do not predict them.

## 1. Check the environment
- `test "${HERDR_ENV:-}" = 1`. If it fails, tell the user you are not in herdr and stop.
- `ROOT=$(git rev-parse --path-format=absolute --git-common-dir | sed 's|/\.git$||')`.
  This gives the primary checkout, also when this session is in a linked worktree.
  If it fails, stop: not a git repo.
- `git -C "$ROOT" fetch --quiet origin`.

## 2. Choose the profile
- Profiles are the `*.md` files in `../../profiles/`, relative to this skill's base directory.
- Use the first profile, other than `dev-personal`, whose `paths` glob matches `$ROOT`
  (expand `~`). If none matches, use `dev-personal`.
- Tell the user the profile in one line. Its sections (Tracker, Branch, Label, Base) drive
  the steps below.

## 3. Read the ticket
- Ticket key comes from the request and matches the profile's key pattern.
  If none, follow the profile's "no ticket" rule, else ask for it.
- Read it with the profile's Tracker command. Keep what the profile says to keep.

## 4. Choose the branch name
- Suggest a name in the profile's Branch format. Ask with AskUserQuestion: the suggestion
  (Recommended), plus one shorter variant. The user can type their own.
- `SLUG` = branch with every `/` changed to `-`. `WT="$ROOT/.claude/worktrees/$SLUG"`.
- `LABEL` = the profile's Label rule applied to the branch.
- If `$WT` exists, stop and tell the user. Do not overwrite it.

**Existing worktree.** If the user names a worktree that already exists, skip steps 3 to 6:
`WT` = that path, `BRANCH` = its branch, `BASE` = the profile's Base, `SLUG` and `LABEL`
from `BRANCH`. If the branch has a key that matches the profile, read the ticket for the
brief. If herdr already has a workspace for `WT`, tell the user and stop.

## 5. Choose the base
- `DEFAULT` = the profile's Base.
- For each related key K (from the Tracker step):
  `git -C "$ROOT" branch -a --sort=-committerdate --format='%(refname:short)' --list "*$K" "*$K-*"`.
  Prefer a local branch over its `origin/` copy. Drop duplicates.
- No matches: use `$DEFAULT`. Tell the user, do not ask.
- Matches: ask with AskUserQuestion. Options: `$DEFAULT` (Recommended), then up to 3
  matches, blockers first. Label each with its ticket key and link type.
  Description: last commit date (`git log -1 --format=%cr REF`).
- `BASE` = the chosen ref.

## 6. Create the worktree
- If the branch already exists locally (`git -C "$ROOT" show-ref --verify --quiet refs/heads/BRANCH`):
  `git -C "$ROOT" worktree add "$WT" BRANCH`. Tell the user the base choice was not used.
- Else: `git -C "$ROOT" worktree add --no-track -b BRANCH "$WT" "$BASE"`.
  `--no-track` stops git from setting `BASE` (for example `main`) as the upstream, which makes `git push` fail.
- If git refuses (for example, the branch is checked out somewhere else), show the error and stop.

## 7. Write the brief
`REPO_ID=$(sh SCRIPTS/repo-id.sh "$ROOT")`. `SCRIPTS` is `../../scripts/`, relative to this skill's base directory.
`BRIEF="${CLAUDE_PLUGIN_DATA}/$REPO_ID/$SLUG.md"`. Make its directory if missing.
Write the brief to `$BRIEF`. It stays outside the repo, so it never gets committed. If it exists, keep it and add new user context only.
If the brief has a `Session:` line, set `SID` from it and `SESSION_FLAG=--resume`.
Else `SID=$(uuidgen | tr A-Z a-z)` and `SESSION_FLAG=--session-id`.
Content:

```markdown
# KEY: summary
Profile: PROFILE
Branch: BRANCH (base: BASE)
Worktree: WT
Session: SID

## Description
<ticket description, as written, or "None">

## Acceptance criteria
<from the description, or "None given">

## Related tickets
<key, link type, summary for each related key, or "None">

## Context from the user
<everything else the user gave in this conversation for this task, verbatim>
```

## 8. Open the workspace
```bash
herdr worktree open --cwd "$ROOT" --path "$WT" --label "$LABEL" --focus
```
From the JSON, keep `W=.result.workspace.workspace_id`, `TAB=.result.tab.tab_id`,
`PANE=.result.root_pane.pane_id`.

## 9. Create the tabs
```bash
herdr tab rename "$TAB" claude
herdr pane run "$PANE" "claude $SESSION_FLAG $SID --name \"$LABEL\" \"Read $BRIEF. It has the ticket and context for this worktree. Summarize the task and the plan, then wait for my go.\""

MB=$(git -C "$WT" merge-base "$BASE" HEAD)
for spec in "git|lazygit" "hx|hx ." "hunk|hunk diff $MB --watch"; do
  label=${spec%%|*}; cmd=${spec#*|}
  pane=$(herdr tab create --workspace "$W" --cwd "$WT" --label "$label" --no-focus | jq -r '.result.root_pane.pane_id')
  herdr pane run "$pane" "$cmd"
done
herdr tab focus "$TAB"
```
`$BRIEF` is the absolute brief path. The hunk tab compares the working tree to the fork
point from `BASE`, so a stacked branch shows only its own changes.

## 10. Check and report
- `herdr tab list --workspace "$W" | jq -r '.result.tabs[].label'` must print
  `claude git hx hunk`. If not, tell the user which tab is missing.
- Report in 4 lines max: profile, branch and base, worktree path, brief path, and:
  If the claude tab shows a different session, run `claude --resume $SID` in it.
  Agents view for this worktree only: `claude agents --cwd "$WT"`.
- Cleanup, when the user asks: `herdr worktree remove --workspace "$W"` (it does not delete the branch).
