---
name: dev-personal
contract: 1
paths:
  - "*"
---

# dev-personal

The fallback profile. It applies when no other profile's `paths` match.

## Tracker
GitHub issues through `gh`, or none.
- Key pattern: `#?[0-9]+` (an issue number).
- Read: `gh issue view N --json number,title,body,labels`
- Keep: `.title`, `.body`, acceptance criteria from the body.
- Related keys: none.
- No issue: ask the user for a one-line description. Use it as the summary.
- Create (dev-flow-ticket only): `gh issue create --title "SUMMARY" --body-file "$BODY"`. It prints the issue URL.
  With a parent, put "Parent: #N" as the first line of `BODY`.
- Body format: markdown
- Types: Task, Bug, Feature, Spike, Epic. The type is not sent.
- Key: `#` and the number at the end of the printed URL. The URL is the printed URL.
- Update: `gh issue edit N --body-file "$BODY"`.
- Search (style guide): `gh issue list --author @me --state all --limit 500 --json number,title,body,labels`.

## Branch
- Format: `<type>/<kebab-summary>`, type is one of `feat`, `fix`, `chore`, `docs`, `experiment`.
  With an issue, put the number first: `feat/42-kebab-summary`.
- Offer the suggestion (Recommended) and one shorter variant.

## Label
`printf %s "BRANCH" | sed 's#/#-#g'`

## Base
`git -C "$ROOT" symbolic-ref --short "refs/remotes/$REMOTE/HEAD" | sed "s|^$REMOTE/||"`, else `main`.
This is the local branch, not its `$REMOTE/` copy.
