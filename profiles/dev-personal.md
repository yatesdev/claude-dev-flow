---
name: dev-personal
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

## Branch
- Format: `<type>/<kebab-summary>`, type is one of `feat`, `fix`, `chore`, `docs`, `experiment`.
  With an issue, put the number first: `feat/42-kebab-summary`.
- Offer the suggestion (Recommended) and one shorter variant.

## Label
`printf %s "BRANCH" | sed 's#/#-#g'`

## Base
`git -C "$ROOT" symbolic-ref --short refs/remotes/origin/HEAD | sed 's|^origin/||'`, else `main`.
This is the local branch, not its `origin/` copy.
