---
name: dev-flow-review
description: >-
  Review a PR or ticket: fetch its branch into a git worktree under
  <repo>/.claude/worktrees/review-* and open it as a herdr workspace with four tabs:
  claude (seeded with a review brief), git (lazygit), hx, and hunk (PR diff). Ticket
  source comes from the dev-flow profile for the repo. Use when the user runs
  "/dev-flow-review", asks to "review PR 123 in a worktree", "check out API-123 for
  review", or gives a PR or ticket and asks for a review workspace.
model: sonnet
---

# Start a review workspace

Run each step in order. Read IDs from command JSON. Do not predict them.
Do not post comments, reviews, or approvals on the PR.

## 1. Check the environment
- `test "${HERDR_ENV:-}" = 1 && sh SCRIPTS/ctx.sh`. `SCRIPTS` is `../../scripts/`, relative to this skill's base directory.
  If the test fails, tell the user you are not in herdr and stop.
- Keep `ROOT`, `PROFILE`, `PROFILE_FILE`, `REPO_ID` from the output. If `ROOT` is empty, stop: not a git repo.

## 2. Choose the profile
- Read `PROFILE_FILE`. Tell the user the profile in one line. Its Tracker and Label sections drive the steps below.

## 3. Find the PR
The request gives a PR number, a PR URL, or a ticket key. If none, ask for one.
- Run `git -C "$ROOT" fetch --quiet origin` as a parallel Bash call in the same message as the first `gh` command.
  The branch search below and step 5 need the fetch to be complete.
- PR number or URL: `N` = that value.
- Ticket key: `gh pr list --state open --limit 200 --json number,title,headRefName,author | jq --arg k KEY '[.[] | select((.title + " " + .headRefName) | test($k))]'`.
  Do not use `--search KEY`: GitHub search does not match keys like `API-2025`.
  - One match: use it.
  - More than one: ask with AskUserQuestion (number, title, author).
  - None: look for a branch, `git -C "$ROOT" branch -r --sort=-committerdate --format='%(refname:short)' --list "origin/*KEY*"`.
    If one exists, continue with no PR (`HEAD_REF` = that branch without `origin/`,
    `BASE_REF` = the profile's Base without `origin/`). If none, tell the user and stop.
- With a PR: `gh pr view N --json number,title,url,headRefName,baseRefName,isCrossRepository,author,body`.
  Keep `HEAD_REF=.headRefName`, `BASE_REF=.baseRefName`.
- `KEY` = the ticket key from the request, else the first match of the profile's key
  pattern in the title or `HEAD_REF`.

## 4. Read the ticket
Skip if there is no `KEY`. Read it with the profile's Tracker command. Keep the summary,
description, and acceptance criteria.

## 5. Create the worktree
- `LABEL=review-<the profile's Label rule applied to HEAD_REF>`.
- `sh SCRIPTS/review.sh "$ROOT" HEAD_REF BASE_REF "${CLAUDE_PLUGIN_DATA}" N same`.
  For a fork PR (`isCrossRepository` true), use `fork` in place of `same`. With no PR, leave out `N same`.
- Keep `WT`, `BRIEF`, `SID`, `MB`, and `CREATED_BRANCH` (if given) from the output.
- If the output has `NOTE=`, tell the user. A diverged local branch is not reset.
- If the output has `REUSED=1`, the worktree exists and was pulled. Keep the brief and refresh it only if the PR changed.
- If it fails (for example, the branch is checked out somewhere else), show the error and stop.

## 6. Write the brief
Write the brief to `$BRIEF`. Content:

```markdown
# Review: <PR title, or KEY: summary>
Profile: PROFILE
PR: <url, or "None"> (author: <login>)
Branch: HEAD_REF -> BASE_REF
Worktree: WT
Session: SID
Diff: git diff MB...HEAD (commits: git log --oneline MB..HEAD)

## PR description
<PR body, as written, or "None">

## Ticket KEY: summary
<ticket description, as written, or "None">

## Acceptance criteria
<from the ticket description, or "None given">

## Context from the user
<everything else the user gave in this conversation for this review, verbatim>

## Review steps
1. Start a background subagent. It invokes the `ponytail:ponytail-review` skill on
   `git diff MB...HEAD` and returns its findings as text.
2. While it runs, run `/code-review medium TARGET` yourself. Do not pass `--comment` or `--fix`.
3. When both finish, show one report: a short summary of the change, then
   `## Correctness` (code-review findings), then `## Over-engineering` (ponytail findings).
4. Wait for my go. Do not post anything to the PR.
```
`TARGET` is the PR number, or `HEAD_REF` if there is no PR.

## 7. Open the workspace
`sh SCRIPTS/open.sh review "$ROOT" "$WT" "$LABEL" "$MB" --session-id "$SID" "$BRIEF"`.
It opens the herdr workspace without focus, starts the claude session with the brief, and creates the tabs
`git`, `hx`, and `hunk`. The hunk tab compares against the fork point `MB` from `BASE_REF`, so it shows only
the PR's changes. Keep `W` from the output. If it prints `TABS=`, tell the user which tab is missing.

## 8. Report
- Report in 4 lines max: profile, PR and branch, worktree path, brief path, and:
  If the claude tab shows a different session, run `claude --resume $SID` in it.
  Agents view for this worktree only: `claude agents --cwd "$WT"`.
- Cleanup, when the user asks: `herdr worktree remove --workspace "$W"`, then
  `git -C "$ROOT" branch -D CREATED_BRANCH` only if the script gave `CREATED_BRANCH`.
