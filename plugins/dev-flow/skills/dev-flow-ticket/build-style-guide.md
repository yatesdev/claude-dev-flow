# Make a ticket style guide from your ticket history

These steps make a guide in the format of `style-guide.md`, from the tickets that you wrote.
Do them in a Claude Code session in a repo that uses your profile. The profile must have a Tracker `Search:` line.

1. Get your tickets. Use a temporary folder `DIR` that is not in the repo.
   Do the profile `Search:` step and write the output to `$DIR/tickets.json`.
   Examples: `acli jira workitem search ... --json` for Jira, `gh issue list --author @me ... --json` for GitHub.
2. Remove tickets that a tool or a template made. Keep the tickets that you wrote by hand.
3. Ask Claude to read `$DIR/tickets.json` and write the guide. Give it this prompt:
   "Read the tickets in `$DIR/tickets.json`. Write a ticket style guide in the format of
   `${CLAUDE_PLUGIN_ROOT}/skills/dev-flow-ticket/style-guide.md`. Find the section headings and how frequently each one occurs,
   the summary length and first verbs, the description shape and voice, the acceptance criteria phrasing, and the patterns
   for each ticket type. Give real examples with their ticket keys. Start with a `Required phrases:` line for phrases
   that the drafts must keep. Write it to `~/.config/dev-flow/ticket-styles/<profile name>.md`."
4. Read the guide. Remove what is not correct.
5. In your profile frontmatter, add `ticket-style: ../ticket-styles/<profile name>.md`. The path is relative to the profile file.
6. Remove `$DIR`.
