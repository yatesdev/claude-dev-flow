---
name: dev-flow-review
description: >-
  Review the changes in the current worktree and put the findings into the Hunk session. Use when the work on the ticket is complete,
  for "/dev-flow-review", "review my changes", or from a review brief.
allowed-tools: Bash(sh ${CLAUDE_PLUGIN_ROOT}/scripts/*)
---

# Review the current worktree

Do the steps in sequence.
Do not post comments, reviews, or approvals on a PR. Do not change code in this skill.

1. **Context.** `sh ${CLAUDE_PLUGIN_ROOT}/scripts/ctx.sh 'profiles=${user_config.profiles_dir}'`. If it gives an error, show the error. Stop.
   Keep `REMOTE`, `REPO_ID`, `PROFILE_FILE`. Read `PROFILE_FILE`.
2. **Brief.** `WT` = `git rev-parse --show-toplevel`. `BRIEF` = `${CLAUDE_PLUGIN_DATA}/$REPO_ID/` + the last part of `WT` + `.md`.
   If `BRIEF` exists, read it. If not, continue with the profile only.
3. **Diff.**
   - `MB`: the `Diff:` line of the brief. If there is no `Diff:` line: `git merge-base "$REMOTE/BASE" HEAD`.
     `BASE` = the base in the `Branch:` line of the brief, or the profile Base.
   - `TARGET`: the PR number in the `PR:` line of the brief. If there is no PR: the current branch.
   - If `git status --porcelain` is not empty, tell the user that changes that are not committed are not in the review.
4. **Review.** Do the steps of the profile `Review` section. If the profile has no `Review` section:
   1. If the `ponytail:ponytail-review` skill is available, start a background subagent. It uses that skill on
      `git diff MB...HEAD` and returns its findings.
   2. At the same time, run `/code-review medium TARGET`. Do not use `--comment` or `--fix`.
5. **Hunk.** `C` is `sh ${CLAUDE_PLUGIN_ROOT}/scripts/comments-hunk.sh`. Run it in `WT`.
   - `C check`. If it gives an error, there is no Hunk session. Do not do the rest of this step.
   - For each finding with a file and a line on the new side: `C add FILE LINE "SUMMARY" "RATIONALE"`.
     `SUMMARY` is one sentence. `RATIONALE` is the reason and the fix, or empty.
6. **Report.** A short summary of the change, then `## Correctness` and `## Over-engineering` (if ponytail ran).
   Put each finding that did not go into Hunk in the report. Then tell the user:
   "Comment in Hunk, then run `/dev-flow-feedback`." Stop.
