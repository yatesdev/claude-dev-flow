---
name: dev-flow-feedback
description: >-
  Read new review comments from the user's Hunk session and act on them, then reply in
  Hunk. Use when the user runs "/dev-flow-feedback", says "check hunk", "check my review
  comments", "address the feedback", or asks you to act on Hunk comments.
---

# Act on review feedback

1. Run `hunk session comment list --repo . --type user --json`. Act on each comment you have
   not handled yet.
2. Write one reply summary for each comment: what you did.
3. Choose the writing style:
   - `sh SCRIPTS/ctx.sh`. `SCRIPTS` is `../../scripts/`, relative to this skill's base directory.
     Keep `PROFILE`, `REPO_ID`, `STYLE` from the output.
   - If `STYLE` is `ste`: write all summaries to one temporary file,
     one summary on each line, and each summary ends with a period. Read `../technical-writing-style/procedure.md`, relative to this skill's base
     directory, and do its steps with `DATA=${CLAUDE_PLUGIN_DATA}/ste100`,
     `PROFILE_TERMS=${CLAUDE_PLUGIN_DATA}/profile-$PROFILE/profile-dictionary.tsv`,
     `TERMS=${CLAUDE_PLUGIN_DATA}/$REPO_ID/repo-dictionary.tsv`, and `MAX=25`.
     If the STE data is not available, use the summaries without corrections.
4. Reply in Hunk with
   `hunk session comment add --repo . --reply-to <noteId> --summary "<summary>"`.
