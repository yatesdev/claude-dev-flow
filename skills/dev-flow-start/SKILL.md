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
model: sonnet
---

# Start a ticket workspace

Run each step in order. Read IDs from command JSON. Do not predict them.

## 1. Check the environment
- `test "${HERDR_ENV:-}" = 1 && sh SCRIPTS/ctx.sh`. `SCRIPTS` is `../../scripts/`, relative to this skill's base directory.
  If the test fails, tell the user you are not in herdr and stop.
- Keep `ROOT`, `PROFILE`, `PROFILE_FILE`, `REPO_ID` from the output. `ROOT` is the primary checkout,
  also when this session is in a linked worktree. If `ROOT` is empty, stop: not a git repo.

## 2. Choose the profile
- Read `PROFILE_FILE`. Tell the user the profile in one line. Its sections (Tracker, Branch, Label, Base) drive
  the steps below.

## 3. Read the ticket
- Ticket key comes from the request and matches the profile's key pattern.
  If none, follow the profile's "no ticket" rule, else ask for it.
- Read it with the profile's Tracker command. Keep what the profile says to keep.
- In the same message, run `git -C "$ROOT" fetch --quiet origin` as a parallel Bash call.
  With no ticket, run the fetch alone. Step 5 needs the fetch to be complete.

## 4. Choose the branch name
- Suggest a name in the profile's Branch format. Ask with AskUserQuestion: the suggestion
  (Recommended), plus one shorter variant. The user can type their own.
- `LABEL` = the profile's Label rule applied to the branch.

**Existing worktree.** If the user names a worktree that already exists, skip steps 3 to 5:
`WT` = that path, `BRANCH` = its branch, `BASE` = the profile's Base, `LABEL` from `BRANCH`.
If the branch has a key that matches the profile, read the ticket for the brief.
If herdr already has a workspace for `WT`, tell the user and stop.

## 5. Choose the base
- `DEFAULT` = the profile's Base.
- Find branches for all related keys (from the Tracker step) in one command, with two patterns for each key K:
  `git -C "$ROOT" branch -a --sort=-committerdate --format='%(refname:short) %(committerdate:relative)' --list "*K1" "*K1-*" "*K2" "*K2-*"`.
  Prefer a local branch over its `origin/` copy. Drop duplicates.
- No matches: use `$DEFAULT`. Tell the user, do not ask.
- Matches: ask with AskUserQuestion. Options: `$DEFAULT` (Recommended), then up to 3
  matches, blockers first. Label each with its ticket key and link type.
  Description: the last commit date from the output.
- `BASE` = the chosen ref.

## 6. Create the worktree
`sh SCRIPTS/start.sh "$ROOT" BRANCH "$BASE" "${CLAUDE_PLUGIN_DATA}"`. For an existing worktree, add `"$WT"` as the last argument.
- Keep `WT`, `BRIEF`, `BRIEF_EXISTS`, `SID`, `SESSION_FLAG`, `MB` from the output.
- If the output has `NOTE=`, tell the user (the branch exists, so the base choice was not used).
- If it fails (the worktree exists, or git refuses), show the error and stop. Do not overwrite a worktree.
New branches get `--no-track`: with `BASE` (for example `main`) as the upstream, `git push` fails.

## 7. Write the brief
Write the brief to `$BRIEF`. It stays outside the repo, so it never gets committed.
If `BRIEF_EXISTS` is 1, keep it and add new user context only. Content:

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
`sh SCRIPTS/open.sh start "$ROOT" "$WT" "$LABEL" "$MB" "$SESSION_FLAG" "$SID" "$BRIEF"`.
It opens the herdr workspace, starts the claude session with the brief, and creates the tabs
`git`, `hx`, and `hunk`. The hunk tab compares to the fork point `MB` from `BASE`, so a stacked branch
shows only its own changes. Keep `W` from the output.
If it prints `TABS=`, tell the user which tab is missing.

## 9. Report
- Report in 4 lines max: profile, branch and base, worktree path, brief path, and:
  If the claude tab shows a different session, run `claude --resume $SID` in it.
  Agents view for this worktree only: `claude agents --cwd "$WT"`.
- Cleanup, when the user asks: `herdr worktree remove --workspace "$W"` (it does not delete the branch).
