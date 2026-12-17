---
name: dev-flow-report
description: >-
  Report to the ticket coordinator from a coordinated worktree: ready, question, contract, or summary.
  Use for "/dev-flow-report ready ...", or when the brief's Coordination section says to report.
allowed-tools: Bash(sh ${CLAUDE_PLUGIN_ROOT}/scripts/*)
---

# Report to the coordinator

1. **Arguments.** `TYPE` is the first argument: `ready`, `question`, `contract`, or `summary`. `TEXT` is the rest.
   If one is missing, ask for it. For `contract`, `TEXT` gives the item and its new shape.
2. **Context.** `sh ${CLAUDE_PLUGIN_ROOT}/scripts/ctx.sh 'profiles=${user_config.profiles_dir}' "data=${CLAUDE_PLUGIN_DATA}"`.
   Do not remove the single quotation marks. Keep `ROOT`, `REPO_ID`, `BRIEFS`.
   `WT` = `git rev-parse --show-toplevel`. `BRIEF` = `grep -lxF "Worktree: $WT" "$BRIEFS/$REPO_ID"/*.md`.
   `DIR` = the `Coordinator:` line of `BRIEF`. If there is no `BRIEF` or no `Coordinator:` line, tell the user that
   this worktree has no coordinator. Stop.
3. **Report.** `sh ${CLAUDE_PLUGIN_ROOT}/scripts/report.sh "$DIR" "$ROOT" TYPE 'TEXT'`. Write each `'` in the text as `'\''`.
4. **Tell the user** in one line:
   - `DELIVERED=1`: the coordinator has the report.
   - `DELIVERED=0`: the report is in the inbox, and the coordinator did not wake. The terminal tool showed a notification if it can (herdr can).

   If `TYPE` is `question`, do not continue with the open point. Wait for the coordinator's answer.
