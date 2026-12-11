---
name: dev-flow-feedback
description: >-
  Do the review comments from the Hunk session, then reply in Hunk. Use for "/dev-flow-feedback", "check hunk", or "address the feedback".
allowed-tools: Bash(sh ${CLAUDE_PLUGIN_ROOT}/scripts/*)
---

# Act on review feedback

1. `hunk session comment list --repo . --type user --json`. If `hunk` is not installed, tell the user that this skill reads
   comments from Hunk only. Stop. Do each comment that has no reply from you.
2. For each comment, write one reply summary: what you did. Each summary ends with a period.
3. `sh ${CLAUDE_PLUGIN_ROOT}/scripts/ctx.sh 'profiles=${user_config.profiles_dir}'`. If it gives an error, show the error. Stop. Keep `PROFILE`, `REPO_ID`, `STYLE`, `SHARED_TERMS`.
   If `STYLE` is `ste` and `${CLAUDE_PLUGIN_DATA}/ste100/dictionary.tsv` is available:
   - Write the summaries to a temporary file `TEXT`, one on each line. Do not read `procedure.md`.
   - Start an Agent with `model: haiku` and this prompt, with absolute paths:
     "Read ${CLAUDE_PLUGIN_ROOT}/skills/technical-writing-style/procedure.md and do its steps on TEXT with `DATA=${CLAUDE_PLUGIN_DATA}/ste100`,
     `SHARED_TERMS=$SHARED_TERMS`, `PROFILE_TERMS=${CLAUDE_PLUGIN_DATA}/profile-$PROFILE/profile-dictionary.tsv`,
     `TERMS=${CLAUDE_PLUGIN_DATA}/$REPO_ID/repo-dictionary.tsv`, `MAX=25`.
     Write the corrected text to TEXT, one summary on each line. Return only the results that stay."
   - Use the lines of `TEXT` as the summaries.
4. For each comment: `hunk session comment add --repo . --reply-to <noteId> --summary "<summary>"`.
