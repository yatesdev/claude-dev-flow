# Make a ticket style guide from your ticket history

These steps make a guide in the format of `style-guide.md`, from the tickets that you wrote.
Do them in a Claude Code session in a repo that uses your Jira profile.

1. Count your tickets:
   `acli jira workitem search --jql "reporter = currentUser() ORDER BY created DESC" --count`.
2. Get them. Use a temporary folder `DIR` that is not in the repo:
   `acli jira workitem search --jql "reporter = currentUser() ORDER BY created DESC" --fields "key,issuetype,summary,description" --paginate --json > "$DIR/tickets.json"`.
   With many tickets, use `--limit 500`, not `--paginate`.
3. Remove tickets that a tool or a template made. Keep the tickets that you wrote by hand.
4. Ask Claude to read `$DIR/tickets.json` and write the guide. Give it this prompt:
   "Read the tickets in `$DIR/tickets.json`. Write a ticket style guide in the format of
   `${CLAUDE_PLUGIN_ROOT}/skills/dev-flow-ticket/style-guide.md`. Find the section headings and how frequently each one occurs,
   the summary length and first verbs, the description shape and voice, the acceptance criteria phrasing, and the patterns
   for each ticket type. Give real examples with their ticket keys. Start with a `Required phrases:` line for phrases
   that the drafts must keep. Write it to `~/.config/dev-flow/ticket-styles/<profile name>.md`."
5. Read the guide. Remove what is not correct.
6. In your profile frontmatter, add `ticket-style: ../ticket-styles/<profile name>.md`. The path is relative to the profile file.
7. Remove `$DIR`.
