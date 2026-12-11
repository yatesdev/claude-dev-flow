# dev-flow

Claude Code plugin for my ticket workflow.

| Skill | Use |
|---|---|
| `dev-flow:dev-flow-start` | Ticket worktree + herdr workspace (claude, git, hx, hunk tabs) |
| `dev-flow:dev-flow-review` | PR/ticket review worktree + herdr workspace |
| `dev-flow:dev-flow-feedback` | Act on Hunk review comments |
| `dev-flow:technical-writing-style` | Lint and correct prose to ASD-STE100 Simplified Technical English |

Profiles hold the per-context rules (tracker, branch format, label, base). Put your profiles in
`~/.config/dev-flow/profiles/`. `examples/profiles/` has a Jira example.
A repo uses the first profile whose `paths` match its root, else `dev-personal`.

## Install

```sh
git clone git@github.com:yatesdev/claude-dev-flow.git ~/development/personal/claude-dev-flow
claude plugin marketplace add ~/development/personal/claude-dev-flow
claude plugin install dev-flow@dev-flow
```

Installed from a local path, the plugin loads in place: edits apply at the next session or `/reload-plugins`.

### STE data (one time)

`technical-writing-style` needs your copy of the ASD-STE100 PDF and `pdftotext`:
macOS `brew install poppler`, Debian and Ubuntu `sudo apt-get install poppler-utils`, Fedora `sudo dnf install poppler-utils`.
In Claude Code, run:

```
/dev-flow:technical-writing-style setup ~/Downloads/ASD-STE100_ISSUE9.pdf
```

The data goes to the plugin data directory, not to this repo. `claude plugin uninstall` deletes it unless you give `--keep-data`.
