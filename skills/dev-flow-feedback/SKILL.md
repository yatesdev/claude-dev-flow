---
name: dev-flow-feedback
description: >-
  Do the review comments from the Hunk session or the GitHub PR, then reply. Use for "/dev-flow-feedback", "check hunk", "check PR comments", or "address the feedback".
allowed-tools: Bash(sh ${CLAUDE_PLUGIN_ROOT}/scripts/*)
---

# Act on review feedback

`C` is `sh ${CLAUDE_PLUGIN_ROOT}/scripts/comments-SRC.sh`. Write the full command each time. Do not put it in a shell variable.

1. **Source.** `SRC` = the first source with no error from `C check`: `hunk`, then `github`.
   No source: tell the user that there is no Hunk session and no GitHub PR for this branch. Stop.
2. **Comments.** `C list`. It gives JSON.
   - `hunk`: the list has all notes, yours and the user's. Do each user note that has no reply from you, and that is:
     - a top-level note: do it.
     - a reply to one of your top-level findings: if it is `fix`, do the finding. If not, answer it.

     A note with the author `fix` is a fix mark from the user (Hunk `alt+f`). Do it as a `fix` reply.

     Do not do other user notes. Reply to the ID of the user note, not to your finding.
   - `github`: the list has only top-level comments with no reply from the user. Do each one.
3. **Summaries.** For each comment, write one reply summary: what you did. Each summary ends with a period.
4. **Style.** `sh ${CLAUDE_PLUGIN_ROOT}/scripts/ctx.sh 'profiles=${user_config.profiles_dir}'`. If it gives an error, show the error. Stop. Keep `PROFILE`, `REPO_ID`, `STYLE`, `SHARED_TERMS`.
   If `STYLE` is `ste` and `${CLAUDE_PLUGIN_DATA}/ste100/dictionary.tsv` is available:
   - Write the summaries to a temporary file `TEXT`, one on each line. Do not read `procedure.md`.
   - Start an Agent with `model: haiku` and this prompt, with absolute paths:
     "Read ${CLAUDE_PLUGIN_ROOT}/skills/technical-writing-style/procedure.md and do its steps on TEXT with `DATA=${CLAUDE_PLUGIN_DATA}/ste100`,
     `SHARED_TERMS=$SHARED_TERMS`, `PROFILE_TERMS=${CLAUDE_PLUGIN_DATA}/profile-$PROFILE/profile-dictionary.tsv`,
     `TERMS=${CLAUDE_PLUGIN_DATA}/$REPO_ID/repo-dictionary.tsv`, `MAX=25`.
     Write the corrected text to TEXT, one summary on each line. Return only the results that stay."
   - Use the lines of `TEXT` as the summaries.
5. **Approval**, `github` only. GitHub replies are public and send notifications. Show each comment and its reply.
   Ask with AskUserQuestion: Post (Recommended), Edit (get the changes, show again, ask again), Do not post (stop).
6. **Reply.** Reply only after the change for that comment is complete. Do not reply first to keep the note available.
   For each comment: `C reply ID 'SUMMARY'`. Write each `'` in the summary as `'\''`.
   If `C reply` says that the note is not available, the code at the note changed. Skip it, and tell the user the comment and what you did.
