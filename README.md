# dev-flow

Claude Code plugin marketplace for a ticket workflow in git worktrees. macOS and Linux.

| Plugin | Folder | Use |
|---|---|---|
| `dev-flow` | `plugins/dev-flow/` | Ticket worktrees, review, feedback, and tickets, with per-context profiles |

Skills of `dev-flow`:

| Skill | Use |
|---|---|
| `dev-flow:dev-flow-start` | Ticket worktree and a terminal workspace (claude tab, then your tabs) |
| `dev-flow:dev-flow-pr-review` | PR or ticket review worktree and a terminal workspace |
| `dev-flow:dev-flow-review` | Review the current worktree and put the findings into Hunk |
| `dev-flow:dev-flow-done` | When the work is completed, remove the worktree, its workspace, its merged branch, and its brief |
| `dev-flow:dev-flow-coordinate` | One coordinator session for a ticket in more than one repo, in `<tickets root>/<KEY>/`, for example `~/development/incremental/tickets/API-1998` (herdr only, in progress) |
| `dev-flow:dev-flow-feedback` | Do the Hunk review comments and reply in Hunk |
| `dev-flow:dev-flow-ticket` | Draft a ticket from a style guide and create it in the profile tracker (Jira, GitHub, or other) |
| `dev-flow:dev-flow-profile` | Make a profile for a group of repos from questions, then make sure that it is correct |
| `dev-flow:technical-writing-style` | Lint and correct text to ASD-STE100 Simplified Technical English |

## Install

In Claude Code:

```
/plugin marketplace add yatesdev/claude-dev-flow
/plugin install dev-flow@dev-flow
```

The install dialog asks for the terminal tool (`herdr`, `tmux`, `zellij`, or `none`). To change the values after the install:
`/plugin configure dev-flow@dev-flow`.

From a shell, `claude plugin install` does not show the dialog. Give the values with `--config`:

```sh
claude plugin install dev-flow@dev-flow --config mux=tmux
```

If you do not set `mux`, `/dev-flow-start` finds your tools and asks you to keep the values.

Necessary tools: `git`, `jq`, and the terminal tool. `gh` for GitHub issues and PRs, `acli` for Jira.
The default tabs use `lazygit`, `hx`, and `hunk`. Change the `tabs` value to use different tools.

### Review hand-off in Hunk

`/dev-flow-start` and `/dev-flow-pr-review` copy `plugins/dev-flow/hunk/devflow/` to `~/.config/hunk/extensions/devflow/` and `prompt.sh` to
`~/.local/share/claude-dev-flow/bin/`. After `/dev-flow-review`, comment in Hunk.

| Key | Action |
|---|---|
| `alt+q` | Show or hide the fix queue: each Claude finding, `[x]` if marked. Click a row to go to it. |
| `alt+f` | Mark or unmark the Claude finding on the selected hunk for a fix. |
| `alt+c` | Send your open comments and fix marks to Claude. With none, tell Claude that the review is complete, so it writes the PR summary. |
| `alt+b` | Go back to the Claude session of the worktree. |

In a worktree session, the band above the Claude prompt shows `1: Diff` at the right. In an empty prompt, press `1`.
You can also focus the band (`abovePrompt:focus`, default ctrl+x tab) and press `1`.
Then press `1` to show Hunk beside Claude, `2` to show it in a new tab, or `3` to cancel. The band uses the live Hunk session of the worktree.
If there is no live session, it starts `hunk diff <merge-base> --watch`. herdr only.

You can also reply `fix` to a Claude finding. Hunk asks for approval, then sends `/dev-flow-feedback` to the Claude session of the worktree.
Only herdr can send it now. On macOS, the terminal must send Option as Alt: kitty `macos_option_as_alt left`,
Ghostty `macos-option-as-alt = left` (Ghostty does this by default only for the U.S. keyboard layouts).
If another tool takes an Alt key first (for example a window manager), bind the command to a different key in
`~/.config/hunk/config.toml`:

```toml
[keybindings]
"devflow.complete" = "alt+s"
```

The command names are `devflow.complete`, `devflow.toggleFix`, and `devflow.queue`.

After each feedback round, `/dev-flow-feedback` writes a result file next to the brief:

- Your own work: `<slug>.pr.md`, the PR title and summary. It is replaced each round.
- The PR of another person: it asks first if it must fix the comments locally (branch `<head>-fixes`, not pushed),
  write draft GitHub comments, or ask for each comment. The drafts and the fix commits go to `<slug>.review.md`.

`/dev-flow-done` removes these files with the brief.

## Options

| Option | Values |
|---|---|
| `mux` | `herdr`, `tmux`, `zellij`, `none` (prints the commands) |
| `tabs` | `label=command` pairs, with `;` between them. `{mb}` is the merge-base. Default: `git=lazygit;hx=hx .;hunk=hunk diff {mb} --watch` |
| `profiles_dir` | Your profiles folder. Default: `~/.config/dev-flow/profiles` |
| `backup_sync` | `none`, `chezmoi` (re-adds the dictionary copies) |

Tabs for one repo: ask `/dev-flow-start` to set the repo tabs. A profile can give `tabs:` in its frontmatter.
The sequence is repo, then profile, then the `tabs` option.

## Profiles

A profile gives the rules for a group of repos: tracker, branch format, label, base, and optional review steps.
A repo uses the first profile whose `paths` agree with its root, else `dev-personal` (GitHub issues).
Run `/dev-flow-profile` to make one, or put your profiles in `~/.config/dev-flow/profiles/`. `plugins/dev-flow/examples/profiles/dev-jira.md` is a Jira example.
A team can give profiles, ticket style guides, and dictionaries in a profile pack plugin. See `plugins/dev-flow/examples/profile-pack/`.

`dev-flow-ticket` uses the style guide that the profile gives with `ticket-style:`, else `plugins/dev-flow/skills/dev-flow-ticket/style-guide.md`.
To make a guide from your tickets, do the steps in `plugins/dev-flow/skills/dev-flow-ticket/build-style-guide.md`.

The profile Tracker lines give the tracker commands: `Read:`, `Create:`, `Body format:`, `Payload:`, `Key:`, `Update:`, `Search:`.
A line can give a command (`acli`, `gh`, a different CLI) or an MCP tool. `dev-personal` uses GitHub issues. `plugins/dev-flow/examples/profiles/dev-jira.md` uses `acli`.

## Change the plugin

```sh
git clone https://github.com/yatesdev/claude-dev-flow.git
claude plugin marketplace add ./claude-dev-flow
claude plugin install dev-flow@dev-flow --config mux=tmux
```

Installed from a local path, the plugin loads in place: changes apply at the next session or `/reload-plugins`.
Tests: `sh plugins/dev-flow/scripts/test.sh`, `python3 -I plugins/dev-flow/skills/technical-writing-style/test_lint.py`, and
`shellcheck -s sh plugins/dev-flow/scripts/*.sh plugins/dev-flow/skills/technical-writing-style/build/build.sh`.

## STE data (one time)

`technical-writing-style` needs your copy of the ASD-STE100 PDF and `pdftotext`:
macOS `brew install poppler`, Debian and Ubuntu `sudo apt-get install poppler-utils`, Fedora `sudo dnf install poppler-utils`.
In Claude Code, run:

```
/dev-flow:technical-writing-style setup ~/Downloads/ASD-STE100_ISSUE9.pdf
```

The data goes to the plugin data folder, not to this repo. `claude plugin uninstall` deletes it unless you give `--keep-data`.
