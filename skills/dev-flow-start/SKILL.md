---
name: dev-flow-start
description: >-
  Start work on a ticket in a new git worktree and terminal workspace, herdr or tmux (claude, git, hx, hunk tabs). Use for "/dev-flow-start", "start a worktree for API-123", "start work on issue 42", or to open a workspace for an existing worktree.
model: sonnet
allowed-tools: Bash(sh ${CLAUDE_PLUGIN_ROOT}/scripts/*)
---

# Start a ticket workspace

Do the steps in sequence.

1. **Context.** `sh ${CLAUDE_PLUGIN_ROOT}/scripts/ctx.sh '${user_config.mux}'`. Keep the single quotes.
   - `MUX` empty: first use. `sh ${CLAUDE_PLUGIN_ROOT}/scripts/setup.sh` gives the values it found as JSON. Show them.
     Ask with AskUserQuestion: Save (Recommended), Change (get the values from the user), This run only.
     Save or Change: `printf '%s' 'JSON' | claude plugin configure dev-flow@dev-flow --values-stdin`.
     Then run `ctx.sh` again with the `mux` value as its argument.
   - `MUX_OK=0`: tell the user that this session is not in `MUX`. Stop.
   - Keep `MUX`, `ROOT`, `PROFILE`, `PROFILE_FILE`. Empty `ROOT`: not a git repo. Stop.
   - Read `PROFILE_FILE`. Its Tracker, Branch, Label, and Base sections control the steps below. Give the profile in one line.
2. **Ticket.** Get the key from the request. It must match the profile key pattern.
   No key: follow the profile "no ticket" rule, or ask for the key.
   In one message, send two parallel Bash calls: the profile Tracker read and `git -C "$ROOT" fetch --quiet origin`.
   Keep the fields that the profile gives.
3. **Branch.** Ask with AskUserQuestion: a name in the profile Branch format (Recommended) and a shorter variant.
   `LABEL` = the profile Label rule on the branch.
4. **Base.** `DEFAULT` = the profile Base. Find the branches of all related keys in one command:
   `git -C "$ROOT" branch -a --sort=-committerdate --format='%(refname:short) %(committerdate:relative)' --list "*K1" "*K1-*" "*K2" "*K2-*"`.
   Use the local branch, not its `origin/` copy. Remove duplicates.
   - No match: `BASE` = `DEFAULT`. Tell the user. Do not ask.
   - Matches: ask with AskUserQuestion. Options: `DEFAULT` (Recommended), then a maximum of 3 matches, blockers first.
     Label: ticket key and link type. Description: last commit date.
5. **Worktree.** `sh ${CLAUDE_PLUGIN_ROOT}/scripts/start.sh "$ROOT" BRANCH "$BASE" "${CLAUDE_PLUGIN_DATA}"`.
   Keep `WT`, `BRIEF`, `BRIEF_EXISTS`, `SID`, `SESSION_FLAG`, `MB`. Tell the user each `NOTE=`.
   If it fails, show the error and stop. Do not overwrite a worktree.
6. **Brief.** Write `$BRIEF`. If `BRIEF_EXISTS` is 1, keep it and add only new user context.
   ```markdown
   # KEY: summary
   Profile: PROFILE
   Branch: BRANCH (base: BASE)
   Worktree: WT
   Session: SID

   ## Description
   <ticket description as written, or "None">

   ## Acceptance criteria
   <from the description, or "None given">

   ## Related tickets
   <key, link type, summary for each related key, or "None">

   ## Context from the user
   <all other context the user gave for this task, verbatim>
   ```
7. **Workspace.** `sh ${CLAUDE_PLUGIN_ROOT}/scripts/open.sh "$MUX" start "$ROOT" "$WT" "$LABEL" "$MB" "$SESSION_FLAG" "$SID" "$BRIEF"`.
   Keep `W`. If it prints `TABS=`, tell the user which tab is missing. If it prints `RUN=`, give the user that command.
8. **Report** in a maximum of 4 lines: profile, branch and base, `WT`, `BRIEF`, and:
   "If the claude tab shows a different session, run `claude --resume SID` in it. Agents view: `claude agents --cwd WT`."

**Existing worktree.** If the user names a worktree that exists, do not do steps 3 and 4.
`BRANCH` = its branch, `BASE` = the profile Base. Read the ticket only if the branch has a key.
If `MUX` has a workspace for it, tell the user and stop. In step 5, add the worktree path as the last argument.

**Cleanup**, only when the user asks: `sh ${CLAUDE_PLUGIN_ROOT}/scripts/mux-$MUX.sh remove "$W" "$WT"`.
With `MUX` none: `git -C "$ROOT" worktree remove "$WT"`. The branch stays.
