---
name: dev-flow-feedback
description: >-
  Do the review comments from the Hunk session or the GitHub PR, then reply. Use for "/dev-flow-feedback", "check hunk", "check PR comments", or "address the feedback".
allowed-tools: Bash(sh ${CLAUDE_PLUGIN_ROOT}/scripts/*)
---

# Act on review feedback

`C` is `sh ${CLAUDE_PLUGIN_ROOT}/scripts/comments-SRC.sh`. Write the full command each time. Do not put it in a shell variable.

1. **Context.** `sh ${CLAUDE_PLUGIN_ROOT}/scripts/ctx.sh 'profiles=${user_config.profiles_dir}'`. Do not remove the single quotation marks.
   If it gives an error, show the error. Stop. Keep `PROFILE`, `REPO_ID`, `STYLE`, `SHARED_TERMS`.
   - `WT` = `git rev-parse --show-toplevel`. `BRIEF` = `grep -lx "Worktree: $WT" ${CLAUDE_PLUGIN_DATA}/$REPO_ID/*.md`.
   - `MODE`: no `BRIEF` = `none`. A `BRIEF` file name that starts with `review-` = `review` (the PR of another person). Else `own`.
2. **Source.** `SRC` = the first source with no error from `C check`: `hunk`, then `github`.
   No source: tell the user that there is no Hunk session and no GitHub PR for this branch. Stop.
3. **Comments.** `C list`. It gives JSON.
   - `hunk`: the list has all notes, yours and the user's. Do each user note that has no reply from you, and that is:
     - a top-level note: do it.
     - a reply to one of your top-level findings: if it is `fix`, do the finding. If not, answer it.

     A note with the author `fix` is a fix mark from the user (Hunk `alt+f`). Do it as a `fix` reply.

     Do not do other user notes. Reply to the ID of the user note, not to your finding.
   - `github`: the list has only top-level comments with no reply from the user. Do each one.
4. **Fix or draft**, only if `MODE` is `review` and `SRC` is `hunk`. Do this before you change code.
   Show the comments. Ask with AskUserQuestion:
   - Fix locally (Recommended): change the code on the branch `HEAD_REF-fixes`. Nothing is pushed.
   - Draft GitHub comments: change no code. Write a comment for the PR author.
   - Choose for each comment: ask the same question for each comment.

   `HEAD_REF` is the first branch in the `Branch:` line of `BRIEF`.
   - **Fix.** If the current branch is not `HEAD_REF-fixes`: `git switch HEAD_REF-fixes` if it exists, else `git switch -c HEAD_REF-fixes`.
     Do the comment, then commit it with a one-line message. Do not push.
   - **Draft.** Do not change code. Write the comment for the PR author: what to change and why, in 1 to 3 sentences.
5. **Summaries.** For each comment, write one reply summary: what you did. Each summary ends with a period.
   For a draft, the summary is "Draft comment written to the review file.".
   If `MODE` is `own`, also write the PR summary text (step 9).
6. **Style.** If `STYLE` is `ste` and `${CLAUDE_PLUGIN_DATA}/ste100/dictionary.tsv` is available:
   - Write the summaries, the draft comments, and the PR summary lines to a temporary file `TEXT`, one on each line. Do not read `procedure.md`.
   - Start an Agent with `model: haiku` and this prompt, with absolute paths:
     "Read ${CLAUDE_PLUGIN_ROOT}/skills/technical-writing-style/procedure.md and do its steps on TEXT with `DATA=${CLAUDE_PLUGIN_DATA}/ste100`,
     `SHARED_TERMS=$SHARED_TERMS`, `PROFILE_TERMS=${CLAUDE_PLUGIN_DATA}/profile-$PROFILE/profile-dictionary.tsv`,
     `TERMS=${CLAUDE_PLUGIN_DATA}/$REPO_ID/repo-dictionary.tsv`, `MAX=25`.
     Write the corrected text to TEXT, one line for each line. Return only the results that stay."
   - Use the lines of `TEXT`.
7. **Approval**, `github` only. GitHub replies are public and send notifications. Show each comment and its reply.
   Ask with AskUserQuestion: Post (Recommended), Edit (get the changes, show again, ask again), Do not post (stop).
8. **Reply.** Reply only after the change for that comment is complete. Do not reply first to keep the note available.
   For each comment: `C reply ID 'SUMMARY'`. Write each `'` in the summary as `'\''`.
   If `C reply` says that the note is not available, the code at the note changed. Skip it, and tell the user the comment and what you did.
9. **Result file.** Tell the user the path.
   - `own`: write `${BRIEF%.md}.pr.md`. Replace it each time. The first line is the PR title: the brief heading (`KEY: summary`).
     Then an empty line, `## Summary` with 3 to 6 bullets about the full change on the branch (`git log --oneline MB..HEAD`,
     with `MB` from the `Diff:` line of `BRIEF`), and `## Ticket` with `KEY`.
   - `review`: add to `${BRIEF%.md}.review.md`. Do not remove earlier text. If the file does not exist, start it with the
     `# Review:` heading and the `PR:` line of `BRIEF`. Add `## Round <date and time>`, then:
     - `### Draft comments`: one line for each draft, `` - `path:line`: comment ``.
     - `### Local fixes`: the branch name and `git log --oneline HEAD_REF..HEAD_REF-fixes`.
   - `none`: no file.
