---
name: dev-jira
contract: 1
paths:
  - ~/development/work/**
writing-style: none
---

# dev-jira

An example profile for Jira through `acli`. Copy it to your profiles folder (default `~/.config/dev-flow/profiles/`).
Change `name` and the file name together. Change `paths` to the folders that contain your repos.
Optional frontmatter: `tabs: "git=lazygit;nvim=nvim ."` gives the tabs for these repos.
`ticket-style: ../ticket-styles/dev-jira.md` selects a ticket style guide, relative to this file.
`remote: upstream` gives the git remote. The default is `origin`.
With a different tool, change the Tracker lines. A line can give an MCP tool, for example
`Create: use the MCP tool that makes a Jira issue, with the project, type, summary, and BODY`.

## Tracker
Jira, through `acli`.
- Key pattern: `[A-Z]+-[0-9]+` (example: `ABC-123`).
- Read: `acli jira workitem view KEY --fields summary,description,status,issuetype,issuelinks,parent --json`
- Create (dev-flow-ticket only): `acli jira workitem create --from-json "$TICKET" --json`. With a parent, add `--parent PARENT`.
- Body format: adf
- Types: Story, Task, Bug, Epic.
- Payload: `ATTRS` = the `additionalAttributes` JSON for the necessary fields, else `{}`. `TICKET="$DIR/ticket.json"`:
  `jq -n --arg p PROJECT --arg t TYPE --arg s "SUMMARY" --slurpfile d "$BODY" --argjson a 'ATTRS' '{projectKey:$p, type:$t, summary:$s, description:$d[0]} + if $a == {} then {} else {additionalAttributes:$a} end' > "$TICKET"`.
- Key: the new key and its browse URL, from the JSON output.
- Update: `acli jira workitem edit --key KEY --description-file "$BODY" --yes`.
- Search (style guide): `acli jira workitem search --jql "reporter = currentUser() ORDER BY created DESC" --fields "key,issuetype,summary,description" --paginate --json`.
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
`git -C "$ROOT" symbolic-ref --short "refs/remotes/$REMOTE/HEAD" | sed "s|^$REMOTE/||"`.
This is the local branch, not its `$REMOTE/` copy.

## Review
Optional. The steps for the review brief, with a number for each step. Remove this section to use the default steps.
1. Run `/code-review medium TARGET`. Do not use `--comment` or `--fix`.
2. Show a short summary of the change, then the results.
