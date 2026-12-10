---
name: dev-incremental
paths:
  - ~/development/incremental/**
writing-style: ste
---

# dev-incremental

## Tracker
Jira, through `acli`. Never use a Jira MCP.
- Key pattern: `[A-Z]+-[0-9]+` (example: `API-1940`).
- Read: `acli jira workitem view KEY --fields summary,description,status,issuetype,issuelinks,parent --json`
- Create (dev-flow-ticket only): `acli jira workitem create --from-json "$TICKET" --json`.
  `$TICKET` has `projectKey`, `type`, `summary`, `description` (ADF), and `additionalAttributes`.
- Required on create: Working group(s), `customfield_10412`, multi-select. JQL name `"Working group(s)"`.
  Set it as `"additionalAttributes": {"customfield_10412": [{"value": "Platform"}]}`.
  Values: `Platform`, `Data & Integrations`, `Intelligence`.
  Default by project: API, UI, DEVOPS → Platform; DATA, RM → Data & Integrations; DS, MLP → Intelligence.
- Keep: `.fields.summary`, `.fields.description`, acceptance criteria from the description,
  `.fields.parent.key`.
- Related keys: every `.fields.issuelinks[] | (.inwardIssue.key // .outwardIssue.key)`, plus the
  parent key. Inward `Blocks` links (`.inwardIssue` with `.type.name == "Blocks"`) block this
  ticket. Rank them first.

## Branch
- Format: `feature/KEY-camelCaseSummary`, summary 3-5 words (example: `feature/API-1359-orgLevelListOfPSUs`).
- Offer the suggestion (Recommended) and one shorter variant.
- `experiment/<kebab-name>` is allowed for work with no ticket.

## Label
`printf %s "BRANCH" | sed -E '/^experiment\//!s#^[^A-Z]*([A-Z]+-[0-9]+)#\1#; s#/#-#g'`
(from the ticket key on; `experiment/` keeps its prefix; no key keeps the full branch).

## Base
`git -C "$ROOT" symbolic-ref --short refs/remotes/origin/HEAD | sed 's|^origin/||'` (`master` in platform-api).
This is the local branch, not its `origin/` copy.
