---
name: dev-flow-pr-review
description: >-
  Open the PR of another person, or a ticket, for review in a git worktree and terminal workspace, herdr, tmux, or zellij (claude, git, hx, hunk tabs). The new session then runs /dev-flow-review. Use for "/dev-flow-pr-review", "review PR 123 in a worktree", or "check out API-123 for review".
model: sonnet
allowed-tools: Bash(sh ${CLAUDE_PLUGIN_ROOT}/scripts/*)
---

# Start a PR review workspace

Do the steps in sequence.
Do not post comments, reviews, or approvals on the PR.

1. **Context.** `sh ${CLAUDE_PLUGIN_ROOT}/scripts/ctx.sh 'mux=${user_config.mux}' 'tabs=${user_config.tabs}' 'profiles=${user_config.profiles_dir}' "data=${CLAUDE_PLUGIN_DATA}"`. Do not remove the single quotation marks. If it gives an error, show the error. Stop.
   If the request gives `root=PATH`, add `'root=PATH'` as the last argument. Then `ROOT` is the repo at `PATH`, not the cwd. Run the Host commands of step 2 as `cd "$ROOT" && COMMAND`.
   - If `MUX` has no value, this is the first use. `sh ${CLAUDE_PLUGIN_ROOT}/scripts/setup.sh` gives the values that it found, in JSON. Show them.
     Ask with AskUserQuestion: Keep (Recommended), Change (the user gives the values), Only this time.
     Keep or Change: `printf '%s' 'JSON' | claude plugin configure dev-flow@dev-flow --values-stdin`.
     Then do step 1 again with `mux=VALUE` as the first argument.
   - `MUX_OK=0`: tell the user that this session is not in `MUX`. Stop.
   - `MISSING` not empty: give the user the missing tools and one install command for `PKG` (the package manager).
     If `MISSING` has `git`, `jq`, or `MUX`, stop. A missing tab tool gives only a tab that does not start.
   - Keep `MUX`, `TABS`, `ROOT`, `REMOTE`, `PROFILE`, `PROFILE_FILE`, `BRIEFS`. Empty `ROOT`: not a git repo. Stop.
   - Read `PROFILE_FILE`. Give the profile in one line.
   - `sh ${CLAUDE_PLUGIN_ROOT}/scripts/install-hunk.sh`. It copies the Hunk extension and `prompt.sh` if they changed.
     If it prints `INSTALLED=` lines, tell the user: "Restart Hunk to load `alt+c`. In kitty, set `macos_option_as_alt left`."
     If it prints `NOTE=`, tell the user.
2. **PR.** The request gives a PR number, a PR URL, or a ticket key. If not, ask.
   The profile `Host` section gives the `List:`, `View:`, and `Fork ref:` lines. With no `Host` section, use GitHub:
   - List: `gh pr list --state open --limit 200 --json number,title,headRefName,author`. Do not use `--search`.
     It does not find keys like `API-2025`.
   - View: `gh pr view N --json number,title,url,headRefName,baseRefName,isCrossRepository,author,body`.
   - Fork ref: `pull/N/head`.

   Send `git -C "$ROOT" fetch --quiet "$REMOTE"` as a parallel Bash call with the first Host call.
   - PR number or URL: `N` = that value.
   - Ticket key: do the `List:` step. Keep the PRs that have `KEY` in the title or the head branch.
     One match: use it. More: ask with AskUserQuestion (number, title, author).
     No match: `git -C "$ROOT" branch -r --sort=-committerdate --format='%(refname:short)' --list "$REMOTE/*KEY*"`.
     A branch: continue with no PR. `HEAD_REF` = the branch, `BASE_REF` = the profile Base, both without `$REMOTE/`.
     No branch: tell the user and stop.
   - With a PR: do the `View:` step. `HEAD_REF` = the head branch, `BASE_REF` = the base branch.
     Keep the title, URL, author, body, and if the PR comes from a fork.
   - `KEY` = the key from the request, or the first profile key match in the title or `HEAD_REF`.
3. **Ticket.** If there is a `KEY`, read it with the profile Tracker command. Keep summary, description, and acceptance criteria.
4. **Worktree.** `LABEL` = `review-` + the profile Label rule on `HEAD_REF`.
   If there is a `KEY` and that rule output does not contain it, `LABEL` = `review-KEY-` + the rule output.
   `sh ${CLAUDE_PLUGIN_ROOT}/scripts/review.sh "$ROOT" "$REMOTE" HEAD_REF BASE_REF "$BRIEFS" N same`.
   Fork PR: the `Fork ref:` value with `N`, not `same`. No PR: no `N same`.
   - Keep `WT`, `BRIEF`, `SID`, `MB`, `CREATED_BRANCH`. Tell the user each `NOTE=`.
   - `REUSED=1`: the worktree exists. Change the brief only if the PR changed.
     If the brief has a `## Review steps` section, replace it with the `## Next` section of step 5.
   - If it fails, show the error and stop.
5. **Brief.** Write `$BRIEF`.
   ```markdown
   # Review: <PR title, or KEY: summary>
   Profile: PROFILE
   PR: <url, or "None"> (author: <login>)
   Branch: HEAD_REF -> BASE_REF
   Worktree: WT
   Session: SID
   Diff: git diff MB...HEAD (commits: git log --oneline MB..HEAD)

   ## PR description
   <PR body as written, or "None">

   ## Ticket KEY: summary
   <ticket description as written, or "None">

   ## Acceptance criteria
   <from the ticket description, or "None given">

   ## Context from the user
   <all other context the user gave for this review, verbatim>

   ## Next
   Run `/dev-flow-review`. Do not post to the PR.
   ```
6. **Workspace.** `sh ${CLAUDE_PLUGIN_ROOT}/scripts/open.sh "$MUX" review "$ROOT" "$WT" "$LABEL" "$MB" --session-id "$SID" "$BRIEF" 'TABS'`.
   Keep `W`. Add the line `Workspace: W` to `$BRIEF`. If it prints `TABS=`, tell the user which tab is missing.
   If it prints `RUN=` and `TAB=`, give the user these commands.
7. **Report** in a maximum of 4 lines: profile, PR and branch, `WT`, `BRIEF`, and:
   "If the claude tab shows a different session, run `claude --resume SID` in it. Agents view: `claude agents --cwd WT`."

**Cleanup**: `/dev-flow-done`.
