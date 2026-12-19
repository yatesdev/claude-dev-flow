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

## Dev loop

devboard is a separate Jira board TUI. It is the entry point: it shows your tickets and reviews, starts the coordinator, and jumps between the sessions.

```mermaid
flowchart TD
  J[("Jira and GitHub")] -->|"acli, gh"| B
  subgraph devboard["devboard"]
    B["Board: my tickets and reviews"]
  end
  B -->|"s: start, c: go to"| C
  B -->|"v: review a PR"| V["/dev-flow-pr-review"]
  B -->|"e: edit the plan"| P
  subgraph ticket["Ticket folder: tickets/KEY"]
    C["Coordinator: /dev-flow-coordinate KEY"]
    P[("PLAN.md, inbox.md")]
  end
  C <-->|"writes, reads"| P
  P -.->|"markers, notifications"| B
  C -->|"go: one session for each repo"| W
  subgraph repo["Repo session: git worktree"]
    W["Do the slice"] --> R["/dev-flow-review: findings in Hunk"]
    R -->|"comments, alt+c"| F["/dev-flow-feedback"]
    F --> W
  end
  F -->|"/dev-flow-report"| P
  C -->|"go for PRs: [pr], push"| PR["Draft PR"]
  PR -->|"merged"| D["/dev-flow-done"]
```

1. Press `s` on a ticket in devboard. `coordinate.sh` makes `tickets/KEY/`, and a coordinator session starts there.
2. The coordinator writes the plan to `PLAN.md` and shows it in Hunk. Comment in Hunk, or edit it with `e` in devboard. Then give the go.
3. The coordinator starts one session for each repo, each in its own worktree. Each session does its slice.
4. In each repo session, `/dev-flow-review` puts the findings into Hunk. Comment, then push `alt+c` to run `/dev-flow-feedback`.
5. Repo sessions report to `inbox.md` with `/dev-flow-report`. devboard reads `PLAN.md`, `inbox.md`, and the herdr agents. It marks the cards and sends a notification when a session waits for you.
6. On your go for PRs, the coordinator pushes each branch and opens a draft PR. After the merge, `/dev-flow-done` removes the worktree.

To review the PR of another person, press `v` in devboard. It runs `/dev-flow-pr-review`.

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

### Leader menu

Press `;` in an empty Claude prompt, or `alt+;` when the prompt has text. A box opens at the right, above the prompt. `x` or Escape closes it.

| Session | Key | Action |
|---|---|---|
| Worktree | `d` | Diff: then `d` shows Hunk beside Claude, `t` shows it in a new tab |
| Worktree | `r` | Run `/dev-flow-review` |
| Worktree | `f` | Run `/dev-flow-feedback` |
| Worktree | `q` | Put `/dev-flow-done` in the prompt |
| Coordinated worktree | `p` | Put `/dev-flow-report ` in the prompt |
| Other | `s` | Put `/dev-flow-start ` in the prompt |
| Other | `p` | Put `/dev-flow-pr-review ` in the prompt |
| Other | `t` | Run `/dev-flow-ticket` |
| Other | `c` | Put `/dev-flow-coordinate ` in the prompt |

Diff uses the live Hunk session of the worktree.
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
