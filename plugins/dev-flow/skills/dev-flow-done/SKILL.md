---
name: dev-flow-done
description: >-
  When the work is completed, remove a worktree: its terminal workspace, the worktree, the merged local branch, and the brief. Use for "/dev-flow-done", "clean up API-123", or "remove this worktree".
allowed-tools: Bash(sh ${CLAUDE_PLUGIN_ROOT}/scripts/*)
---

# Remove a worktree when the work is completed

1. **Context.** `sh ${CLAUDE_PLUGIN_ROOT}/scripts/ctx.sh 'mux=${user_config.mux}' 'profiles=${user_config.profiles_dir}' "data=${CLAUDE_PLUGIN_DATA}"`. Do not remove the single quotation marks.
   If it gives an error, show the error. Stop. Keep `ROOT`, `MUX`, `BRIEFS`, `TICKETS`. With no `MUX`, use `none`.
2. **Worktree.** The request gives a ticket key, a branch, or a worktree path. With none, use the current worktree
   if the current folder is in `$ROOT/.claude/worktrees/`. Else ask.
   `git -C "$ROOT" worktree list --porcelain` gives each worktree and its branch. `WT` = the one that agrees with the request.
   No match: tell the user. Stop.
3. **Approval.** Ask with AskUserQuestion: "Remove WT, its workspace, its brief, and branch BRANCH (only if merged)?"
   Options: Remove (Recommended), Do not remove.
4. **Remove.** `sh ${CLAUDE_PLUGIN_ROOT}/scripts/cleanup.sh "$MUX" "$ROOT" "$WT" "$BRIEFS" "$TICKETS"`.
   If it gives an error, show the error. Stop. The script does not remove a worktree with changes that are not committed.
5. **Report** the `REMOVED_` lines, the `SAVED_NOTES=` line, and each `NOTE=` line. For a branch that stays, give `git -C "$ROOT" branch -D BRANCH`.
   Do not run it.
