---
name: dev-flow-review
description: >-
  Review a PR or ticket: fetch its branch into a git worktree under
  <repo>/.claude/worktrees/review-* and open it as a herdr workspace with four tabs:
  claude (seeded with a review brief), git (lazygit), hx, and hunk (PR diff). Ticket
  source comes from the dev-flow profile for the repo. Use when the user runs
  "/dev-flow-review", asks to "review PR 123 in a worktree", "check out API-123 for
  review", or gives a PR or ticket and asks for a review workspace.
---

# Start a review workspace

Run each step in order. Read IDs from command JSON. Do not predict them.
Do not post comments, reviews, or approvals on the PR.

## 1. Check the environment
- `test "${HERDR_ENV:-}" = 1`. If it fails, tell the user you are not in herdr and stop.
- `ROOT=$(git rev-parse --path-format=absolute --git-common-dir | sed 's|/\.git$||')`.
  If it fails, stop: not a git repo.
- `git -C "$ROOT" fetch --quiet origin`.

## 2. Choose the profile
- Profiles are the `*.md` files in `../../profiles/`, relative to this skill's base directory.
- Use the first profile, other than `dev-personal`, whose `paths` glob matches `$ROOT`
  (expand `~`). If none matches, use `dev-personal`.
- Tell the user the profile in one line. Its Tracker and Label sections drive the steps below.

## 3. Find the PR
The request gives a PR number, a PR URL, or a ticket key. If none, ask for one.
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
- `SLUG=review-${HEAD_REF//\//-}`. `WT="$ROOT/.claude/worktrees/$SLUG"`.
- `LABEL=review-<the profile's Label rule applied to HEAD_REF>`.
- If `$WT` exists: do not recreate it. Run `git -C "$WT" pull --ff-only`, report the result,
  and go to step 7 (reuse the existing brief, refresh it if the PR changed).
- Same repo PR, or no PR:
  - Local branch exists (`git -C "$ROOT" show-ref --verify --quiet refs/heads/HEAD_REF`):
    `git -C "$ROOT" worktree add "$WT" HEAD_REF`, then `git -C "$WT" merge --ff-only "origin/HEAD_REF"`.
    If the fast-forward fails, tell the user the local branch has diverged. Do not reset it.
  - Else: `git -C "$ROOT" worktree add --track -b HEAD_REF "$WT" "origin/HEAD_REF"`.
- Fork PR (`isCrossRepository` true):
  `git -C "$ROOT" fetch origin "pull/N/head:pr-N"` then `git -C "$ROOT" worktree add "$WT" pr-N`.
- If git refuses (for example, the branch is checked out somewhere else), show the error and stop.
- `MB=$(git -C "$WT" merge-base "origin/BASE_REF" HEAD)`.

## 6. Write the brief
`REPO_ID=$(sh SCRIPTS/repo-id.sh "$ROOT")`. `SCRIPTS` is `../../scripts/`, relative to this skill's base directory.
`BRIEF="${CLAUDE_PLUGIN_DATA}/$REPO_ID/$SLUG.md"`. Make its directory if missing.
Write the brief to `$BRIEF`.
`SID=$(uuidgen | tr A-Z a-z)`. Content:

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
```bash
herdr worktree open --cwd "$ROOT" --path "$WT" --label "$LABEL" --no-focus
```
From the JSON, keep `W=.result.workspace.workspace_id`, `TAB=.result.tab.tab_id`,
`PANE=.result.root_pane.pane_id`.

## 8. Create the tabs
```bash
herdr tab rename "$TAB" claude
herdr pane run "$PANE" "claude --session-id $SID --name \"$LABEL\" \"Read $BRIEF. It has the PR and ticket for this review. Do its Review steps.\""

for spec in "git|lazygit" "hx|hx ." "hunk|hunk diff $MB --watch"; do
  label=${spec%%|*}; cmd=${spec#*|}
  pane=$(herdr tab create --workspace "$W" --cwd "$WT" --label "$label" --no-focus | jq -r '.result.root_pane.pane_id')
  herdr pane run "$pane" "$cmd"
done
```
`$BRIEF` is the absolute brief path. The hunk tab compares against the fork point from
`BASE_REF`, so it shows only the PR's changes.

## 9. Check and report
- `herdr tab list --workspace "$W" | jq -r '.result.tabs[].label'` must print
  `claude git hx hunk`. If not, tell the user which tab is missing.
- Report in 4 lines max: profile, PR and branch, worktree path, brief path, and:
  If the claude tab shows a different session, run `claude --resume $SID` in it.
  Agents view for this worktree only: `claude agents --cwd "$WT"`.
- Cleanup, when the user asks: `herdr worktree remove --workspace "$W"`, then
  `git -C "$ROOT" branch -D HEAD_REF` only if this skill created that local branch.
