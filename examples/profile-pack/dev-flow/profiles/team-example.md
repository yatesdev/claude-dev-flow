---
name: team-example
contract: 1
paths:
  - ~/development/team/**
writing-style: ste
ticket-style: ../ticket-styles/team-example.md
dictionary: ../dictionaries/team-example.tsv
---

# team-example

A team profile in a profile pack. Copy `examples/profiles/dev-jira.md` for the Tracker, Branch, Label, and Base sections.

## Tracker
GitHub issues through `gh`.
- Key pattern: `#?[0-9]+`.
- Read: `gh issue view N --json number,title,body,labels`
- Keep: `.title`, `.body`, acceptance criteria from the body.
- Related keys: none.

## Branch
- Format: `<type>/<kebab-summary>`, type is one of `feat`, `fix`, `chore`.
- Give the suggestion (Recommended) and one shorter alternative.

## Label
`printf %s "BRANCH" | sed 's#/#-#g'`

## Base
`git -C "$ROOT" symbolic-ref --short "refs/remotes/$REMOTE/HEAD" | sed "s|^$REMOTE/||"`.
This is the local branch, not its `$REMOTE/` copy.
