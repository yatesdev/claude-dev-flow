---
name: dev-jira
paths:
  - ~/development/work/**
writing-style: none
---

# dev-jira

An example profile for Jira through `acli`. Copy it to your profiles folder (default `~/.config/dev-flow/profiles/`).
Change `name` and the file name together. Change `paths` to the folders that contain your repos.
Optional frontmatter: `tabs: "git=lazygit;nvim=nvim ."` gives the tabs for these repos.
`ticket-style: ../ticket-styles/dev-jira.md` selects a ticket style guide, relative to this file.

## Tracker
Jira, through `acli`.
- Key pattern: `[A-Z]+-[0-9]+` (example: `ABC-123`).
- Read: `acli jira workitem view KEY --fields summary,description,status,issuetype,issuelinks,parent --json`
- Create (dev-flow-ticket only): `acli jira workitem create --from-json "$TICKET" --json`.
  `$TICKET` has `projectKey`, `type`, `summary`, `description` (ADF), and `additionalAttributes`.
- Required on create: none. If your Jira has a required custom field, give its ID, its values, the default for each project,
  and its `additionalAttributes` JSON (example: `{"customfield_10000": [{"value": "Team A"}]}`).
- Keep: `.fields.summary`, `.fields.description`, acceptance criteria from the description, `.fields.parent.key`.
- Related keys: each `.fields.issuelinks[] | (.inwardIssue.key // .outwardIssue.key)`, and the parent key.
  Tickets in inward `Blocks` links (`.inwardIssue` with `.type.name == "Blocks"`) stop this ticket. Put them first.

## Branch
- Format: `feature/KEY-camelCaseSummary`, summary 3 to 5 words (example: `feature/ABC-123-addLoginAudit`).
- Give the suggestion (Recommended) and one shorter alternative.

## Label
`printf %s "BRANCH" | sed -E 's#^[^A-Z]*([A-Z]+-[0-9]+)#\1#; s#/#-#g'`
(the label starts at the ticket key. With no key, the label is the full branch).

## Base
`git -C "$ROOT" symbolic-ref --short refs/remotes/origin/HEAD | sed 's|^origin/||'`.
This is the local branch, not its `origin/` copy.

## Review
Optional. The steps for the review brief, with a number for each step. Remove this section to use the default steps.
1. Run `/code-review medium TARGET`. Do not use `--comment` or `--fix`.
2. Show a short summary of the change, then the results.
