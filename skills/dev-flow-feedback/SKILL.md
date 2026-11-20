---
name: dev-flow-feedback
description: >-
  Read new review comments from the user's Hunk session and act on them, then reply in
  Hunk. Use when the user runs "/dev-flow-feedback", says "check hunk", "check my review
  comments", "address the feedback", or asks you to act on Hunk comments.
---

# Act on review feedback

Run `hunk session comment list --repo . --type user --json`. Act on each comment you have
not handled yet. Reply in Hunk with
`hunk session comment add --repo . --reply-to <noteId> --summary "<what you did>"`.
