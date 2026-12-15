---
name: dev-flow-feedback
description: >-
  Do the review comments from the Hunk session or the GitHub PR, then reply. Use for "/dev-flow-feedback", "check hunk", "check PR comments", or "address the feedback".
allowed-tools: Bash(sh ${CLAUDE_PLUGIN_ROOT}/scripts/*)
---

# Act on review feedback

`C` is `sh ${CLAUDE_PLUGIN_ROOT}/scripts/comments-SRC.sh`. Write the full command each time. Do not put it in a shell variable.
Do the steps in sequence. Do not push.

1. **Context.** `sh ${CLAUDE_PLUGIN_ROOT}/scripts/ctx.sh 'profiles=${user_config.profiles_dir}' "data=${CLAUDE_PLUGIN_DATA}"`. Do not remove the single quotation marks.
   If it gives an error, show the error. Stop. Keep `ROOT`, `PROFILE`, `REPO_ID`, `STYLE`, `SHARED_TERMS`, `BRIEFS`.
   - `WT` = `git rev-parse --show-toplevel`. `BRIEF` = `grep -lxF "Worktree: $WT" "$BRIEFS/$REPO_ID"/*.md`.
   - `MODE`: no `BRIEF` = `none`. A `BRIEF` file name that starts with `review-` = `review` (the PR of another person). Else `own`.
2. **Source.** `SRC` = the first source with no error from `C check`: `hunk`, then `github`.
   If `MODE` is `review`, use only `hunk`. A GitHub reply on the PR of another person is public.
   No source: tell the user that there is no Hunk session (and, if `MODE` is not `review`, no GitHub PR). Stop.
3. **Select.** `C list`. It gives JSON. Select the comments to do. Do not change code in this step.
   If you select no comments, the user completed the review with no comments (Hunk `alt+c` sends this too). Go to step 8.
   For `review`, step 8 adds `## Round <date and time>` with the line "Review complete, no comments.".
   - `hunk`: the list has all notes, yours and the user's. Select each user note that has no reply from you, and that is:
     - a top-level note.
     - a reply to one of your top-level findings. If it is `fix`, the work is that finding. If not, the work is an answer.

     A note with the author `fix` is a fix mark from the user (Hunk `alt+f`). It is the same as a `fix` reply.

     Do not select other user notes. You reply to the ID of the user note, not to your finding.
   - `github`: the list has only top-level comments with no reply from the user. Select each one.
4. **Fix or draft**, only if `MODE` is `review`. Show the selected comments. Ask with AskUserQuestion:
   - Fix locally (Recommended): change the code on a fixes branch. Nothing is pushed.
   - Draft GitHub comments: change no code. Write a comment for the PR author.
   - Choose for each comment: ask the same question for each comment.

   If a comment is to be fixed:
   - `FROM` = the current branch. If its name ends with `-fixes`, `FROM` = the name without `-fixes`. `FIXES` = `FROM-fixes`.
   - If the current branch is not `FIXES` and `FIXES` exists: `git merge-base --is-ancestor FROM FIXES`. If that fails, the
     fixes branch is from an older version of the PR. Ask with AskUserQuestion: Start a new fixes branch (Recommended,
     `git branch -m FIXES FIXES-old-<date>`), or Stop.
   - `git switch FIXES` if it exists, else `git switch -c FIXES`.
5. **Do.** Do each selected comment.
   - `own` or `none`: change the code, or answer.
   - `review`, fix: change the code on `FIXES`, then commit it with a one-line message.
   - `review`, draft: do not change code. Write the comment for the PR author: what to change and why, in 1 to 3 sentences.
6. **Summaries.** For each comment, write one reply summary: what you did. Each summary ends with a period.
   For a draft, the summary is "Draft comment written to the review file.". If `MODE` is `own`, also write the PR summary text (step 8).
7. **Style.** If `STYLE` is `ste` and `${CLAUDE_PLUGIN_DATA}/ste100/dictionary.tsv` is available:
   - Write the summaries, the draft comments, and the PR summary lines to a temporary file `TEXT`, one on each line. Do not read `procedure.md`.
   - Start an Agent with `model: haiku` and this prompt, with absolute paths:
     "Read ${CLAUDE_PLUGIN_ROOT}/skills/technical-writing-style/procedure.md and do its steps on TEXT with `DATA=${CLAUDE_PLUGIN_DATA}/ste100`,
     `SHARED_TERMS=$SHARED_TERMS`, `PROFILE_TERMS=${CLAUDE_PLUGIN_DATA}/profile-$PROFILE/profile-dictionary.tsv`,
     `TERMS=${CLAUDE_PLUGIN_DATA}/$REPO_ID/repo-dictionary.tsv`, `MAX=25`.
     Write the corrected text to TEXT, one line for each line. Return only the results that stay."
   - Use the lines of `TEXT`.
8. **Result file**, before the replies, so that a reply never points to text that is not written. Tell the user the path.
   - `own`: write `${BRIEF%.md}.pr.md`. Replace it each time. The first line is the PR title: the first line of `BRIEF`
     without `# `. Then an empty line, `## Summary` with 3 to 6 bullets about the full change on the branch
     (`git log --oneline MB..HEAD`, with `MB` from the `Diff:` line of `BRIEF`), and `## Ticket` with `KEY`, or `None`.
     If `BRIEF` has a `Coordinator:` line, tell the coordinator:
     `sh ${CLAUDE_PLUGIN_ROOT}/scripts/report.sh "<Coordinator: value>" "$ROOT" summary 'PR summary: <path of the .pr.md file>'`.
   - `review`: add to `${BRIEF%.md}.review.md`. Do not remove earlier text. If the file does not exist, start it with the
     first line of `BRIEF` and the `PR:` line of `BRIEF`. Add `## Round <date and time>`, then:
     - `### Draft comments`: one line for each draft of this round, `` - `path:line`: comment ``.
     - `### Local fixes`, only if `FIXES` exists: `FIXES` and `git log --oneline FROM..FIXES` (all fixes so far).
   - `none`: no file.
9. **Approval**, `github` only. GitHub replies are public and send notifications. Show each comment and its reply.
   Ask with AskUserQuestion: Post (Recommended), Edit (get the changes, show again, ask again), Do not post (stop).
10. **Reply.** Reply only after the work for that comment is complete. Do not reply first to keep the note available.
    For each comment: `C reply ID 'SUMMARY'`. Write each `'` in the summary as `'\''`.
    If `C reply` says that the note is not available, the code at the note changed. Skip it, and tell the user the comment and what you did.
