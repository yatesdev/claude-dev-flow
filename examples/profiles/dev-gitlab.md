---
name: dev-gitlab
contract: 1
paths:
  - ~/development/gitlab/**
---

# dev-gitlab

An example profile for GitLab issues and merge requests through `glab`. Copy it to your profiles folder.
The `glab` flags are from `glab` v1.40. Other versions can use different flags. Do `glab <command> --help` to make sure.
Nobody did a test of this profile on a GitLab server.

## Tracker
GitLab issues through `glab`.
- Key pattern: `#?[0-9]+` (an issue number).
- Read: `glab issue view N -F json`
- Keep: the title, the description, and acceptance criteria from the description.
- Related keys: none.
- Create (dev-flow-ticket only): `glab issue create --title "SUMMARY" --description "$(cat "$BODY")" --yes`. It prints the issue URL.
- Body format: markdown
- Key: `#` and the number at the end of the printed URL. The URL is the printed URL.
- Update: `glab issue update N --description "$(cat "$BODY")"`.
- Search (style guide): `glab issue list --author USERNAME --all -O json --per-page 100`.

## Host
- List: `glab mr list -F json --per-page 100`. Get the number, title, source branch, and author of each merge request.
- View: `glab mr view N -F json`. Get the title, URL, source branch, target branch, author, description, and if the source project is a fork.
- Fork ref: `refs/merge-requests/N/head`.

## Branch
- Format: `<type>/<number>-<kebab-summary>`, type is one of `feat`, `fix`, `chore`.
- Give the suggestion (Recommended) and one shorter alternative.

## Label
`printf %s "BRANCH" | sed 's#/#-#g'`

## Base
`git -C "$ROOT" symbolic-ref --short "refs/remotes/$REMOTE/HEAD" | sed "s|^$REMOTE/||"`.
This is the local branch, not its `$REMOTE/` copy.
