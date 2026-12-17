---
name: dev-flow-start
description: >-
  Start work on a ticket in a new git worktree and terminal workspace, herdr, tmux, or zellij (claude, git, hx, hunk tabs). Use for "/dev-flow-start", "start a worktree for API-123", "start work on issue 42", or to open a workspace for an existing worktree.
model: sonnet
allowed-tools: Bash(sh ${CLAUDE_PLUGIN_ROOT}/scripts/*)
---

# Start a ticket workspace

Do the steps in sequence.

1. **Context.** `sh ${CLAUDE_PLUGIN_ROOT}/scripts/ctx.sh 'mux=${user_config.mux}' 'tabs=${user_config.tabs}' 'profiles=${user_config.profiles_dir}' "data=${CLAUDE_PLUGIN_DATA}"`. Do not remove the single quotation marks. If it gives an error, show the error. Stop.
   If the request gives `root=PATH`, add `'root=PATH'` as the last argument. Then `ROOT` is the repo at `PATH`, not the cwd.
   - If `MUX` has no value, this is the first use. `sh ${CLAUDE_PLUGIN_ROOT}/scripts/setup.sh` gives the values that it found, in JSON. Show them.
     Ask with AskUserQuestion: Keep (Recommended), Change (the user gives the values), Only this time.
     Keep or Change: `printf '%s' 'JSON' | claude plugin configure dev-flow@dev-flow --values-stdin`.
     Then do step 1 again with `mux=VALUE` as the first argument.
   - `MUX_OK=0`: tell the user that this session is not in `MUX`. Stop.
   - `MISSING` not empty: give the user the missing tools and one install command for `PKG` (the package manager).
     If `MISSING` has `git`, `jq`, or `MUX`, stop. A missing tab tool gives only a tab that does not start.
   - Keep `MUX`, `TABS`, `ROOT`, `REMOTE`, `PROFILE`, `PROFILE_FILE`, `REPO_ID`, `BRIEFS`. Empty `ROOT`: not a git repo. Stop.
   - Read `PROFILE_FILE`. Its Tracker, Branch, Label, and Base sections control the steps below. Give the profile in one line.
   - `sh ${CLAUDE_PLUGIN_ROOT}/scripts/install-hunk.sh`. It copies the Hunk extension and `prompt.sh` if they changed.
     If it prints `INSTALLED=` lines, tell the user: "Restart Hunk to load `alt+c`. In kitty, set `macos_option_as_alt left`."
     If it prints `NOTE=`, tell the user.
2. **Ticket.** Get the key from the request. It must match the profile key pattern.
   No key: follow the profile "no ticket" rule, or ask for the key.
   In one message, send two parallel Bash calls: the profile Tracker read and `git -C "$ROOT" fetch --quiet "$REMOTE"`.
   Keep the fields that the profile gives.
3. **Branch.** Ask with AskUserQuestion: a name in the profile Branch format (Recommended) and a shorter variant.
   `LABEL` = the profile Label rule on the branch.
4. **Base.** `DEFAULT` = the profile Base. Find the branches of all related keys in one command:
   `git -C "$ROOT" branch -a --sort=-committerdate --format='%(refname:short) %(committerdate:relative)' --list "*K1" "*K1-*" "*K2" "*K2-*"`.
   Use the local branch, not its `$REMOTE/` copy. Remove duplicates.
   - No match: `BASE` = `DEFAULT`. Tell the user. Do not ask.
   - Matches: ask with AskUserQuestion. Options: `DEFAULT` (Recommended), then a maximum of 3 matches, blockers first.
     Label: ticket key and link type. Description: last commit date.
5. **Worktree.** `sh ${CLAUDE_PLUGIN_ROOT}/scripts/start.sh "$ROOT" BRANCH "$BASE" "$BRIEFS"`.
   Keep `WT`, `BRIEF`, `BRIEF_EXISTS`, `SID`, `SESSION_FLAG`, `MB`. Tell the user each `NOTE=`.
   If it fails, show the error and stop. Do not overwrite a worktree.
6. **Brief.** Write `$BRIEF`. If `BRIEF_EXISTS` is 1, keep it and add only new user context.
   ```markdown
   # KEY: summary
   Profile: PROFILE
   Branch: BRANCH (base: BASE)
   Worktree: WT
   Session: SID
   Diff: git diff MB...HEAD

   ## Description
   <ticket description as written, or "None">

   ## Acceptance criteria
   <from the description, or "None given">

   ## Related tickets
   <key, link type, summary for each related key, or "None">

   ## Context from the user
   <all other context the user gave for this task, verbatim>

   ## Next
   When the work is complete, run `/dev-flow-review`.
   ```
7. **Workspace.** `sh ${CLAUDE_PLUGIN_ROOT}/scripts/open.sh "$MUX" start "$ROOT" "$WT" "$LABEL" "$MB" "$SESSION_FLAG" "$SID" "$BRIEF" 'TABS'`.
   Keep `W`. Add the line `Workspace: W` to `$BRIEF`. If it prints `TABS=`, tell the user which tab is missing.
   If it prints `RUN=` and `TAB=`, give the user these commands.
8. **Report** in a maximum of 4 lines: profile, branch and base, `WT`, `BRIEF`, and:
   "If the claude tab shows a different session, run `claude --resume SID` in it. Agents view: `claude agents --cwd WT`."

**Existing worktree.** If the user names a worktree that exists, do not do steps 3 and 4.
`BRANCH` = its branch, `BASE` = the profile Base. Read the ticket only if the branch has a key.
If `MUX` has a workspace for it, tell the user and stop. In step 5, add the worktree path as the last argument.

**Cleanup**: `/dev-flow-done`.

**Repo tabs**, only if the user tells you to set the tabs of this repo: write the value on one line in
`${CLAUDE_PLUGIN_DATA}/$REPO_ID/tabs`. Use the format of `TABS`. To go back to the profile or user tabs, remove the file.
