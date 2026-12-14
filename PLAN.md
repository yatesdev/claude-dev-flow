# Goal
Other users can use dev-flow. They set tools, tabs, profiles, and OS at the first install, not in the code.

# Contracts
- Mux adapter verb `prompt WT TEXT` (slice 19): send TEXT to the Claude pane whose cwd is WT. Exit 1 if not supported.
- `comments-hunk.sh add FILE LINE SUMMARY [RATIONALE]` (slice 18): one Claude finding as a hunk note, author `claude`.
- `userConfig` items: `mux` (herdr, tmux, zellij, none. Rex comes with its adapter), `tabs`, `profiles_dir`, `backup_sync` (none, chezmoi).
- `mux` is necessary and has no default. Thus `/plugin install` shows the dialog.
- `tabs` is one string: `label=cmd;label=cmd`. `{mb}` is the merge-base. The `claude` tab is always first. Values cannot contain `'`.
- Tabs order: `${CLAUDE_PLUGIN_DATA}/<REPO_ID>/tabs`, then profile frontmatter `tabs:`, then `userConfig.tabs`, then the built-in default.
- Skills give `'${user_config.KEY}'` to scripts in single quotation marks. If the user did not set a value, the text stays `${user_config.KEY}`. Scripts read it as no value.
- Mux adapter: `scripts/mux-<name>.sh check|open|tab|start|focus|tabs|remove`. `open ROOT WT LABEL FOCUS CMD` prints the workspace ID. `remove W WT`.
- `scripts/setup.sh` finds the installed tools. It prints JSON for `claude plugin configure dev-flow@dev-flow --values-stdin`. Each slice adds its item.
- Profile frontmatter keys: `name`, `paths`, `contract: 1`, and optional `writing-style`, `tabs`, `ticket-style`, `remote` (default `origin`), `dictionary`.
- Profile lookup: `profiles_dir` first, then the plugin `profiles/`. A user file with the same name replaces the plugin file.
- `scripts/ctx.sh` prints `KEY=VALUE` lines. A new key adds a line. Keys do not change their names.
- Backup folder: `${XDG_DATA_HOME:-$HOME/.local/share}/claude-dev-flow`.
- Profile `Host` section (optional, default GitHub `gh`): `List:`, `View:`, `Fork ref:` (with `N`). `review.sh` gets the fork ref.
- Feedback source adapter: `scripts/comments-<name>.sh check|list|reply ID TEXT`. `feedback` uses the first source with no error from `check`: hunk, then github.
- Tracker lines for tickets: `Create:`, `Body format:` (markdown, adf, text), `Key:`, optional `Payload:`, `Types:`, `Update:`, `Search:`. A line can name a command or an MCP tool.
- Profile pack: a plugin with `dependencies: ["dev-flow@dev-flow"]` and profiles in `dev-flow/profiles/`. Data only, no skills. Profile lookup: `profiles_dir`, then enabled packs (`claude plugin list --json`: `enabled` or `projectEnabled`, and `installPath`), then the plugin `profiles/`.

# Slices
<!-- [x] done, [>] current, [ ] next -->
1. [x] First setup and terminal tool: the install dialog asks for `mux`, `setup.sh` finds tools, herdr and tmux adapters
2. [x] Tabs from `userConfig`, then the profile, then the repo value. `setup.sh` gives tabs
3. [x] User profiles folder. The plugin does not contain `dev-incremental`
4. [x] `ticket` works for each profile that has a `Create:` line. The profile gives the fields and the style guide
5. [x] macOS and Linux: `sha1sum` and UUID alternatives, a check for missing tools, install commands for each OS
6. [x] Review and feedback tools: the profile gives the review steps. `feedback` stops if Hunk is not installed
7. [x] Backup copies and plugin data: XDG backup folder, `backup_sync`, neutral manifests, README install steps
8. [x] Ticket create and search come from the profile. `acli` and Jira are not necessary
9. [x] Remote name from the profile: frontmatter `remote:`, default `origin`, in `review.sh`, the skills, and the Base commands
10. [x] Profile contract version: frontmatter `contract: 1`. `ctx.sh` stops on a version that it does not know
11. [x] Profile-pack mixin: a team plugin gives profiles, style guides, and dictionaries. A repo turns it on with `enabledPlugins`
12. [x] Code host from the profile: `Host` lines for the PR list and view in `review`. GitLab (`glab`) works
13. [x] Feedback source adapter: `scripts/comments-<name>.sh list|reply`. Hunk and GitHub PR review comments
14. [x] zellij terminal adapter: `scripts/mux-zellij.sh`, and `zellij` in the `mux` options
15. [x] Profile setup skill: asks for the tracker and branch style, writes a profile to `profiles_dir`, checks the contract
16. [x] Cleanup skill: after a merge, removes the workspace, worktree, local branch, and brief
17. [x] Skill evals with `claude plugin eval`: ticket create, first-use setup, and start with a fake tracker
18. [x] Review loop: `/dev-flow-review` runs the review steps and puts findings into hunk. The PR setup is `dev-flow-pr-review`
19. [x] Hunk hand-off: `alt+c` extension, `prompt.sh`, and the herdr `prompt` verb send the comments to Claude
20. [x] Fix queue pane in hunk: `alt+f` marks a Claude finding with a `fix` reply
21. [x] Review results: PR summary file for own work. Fix-or-draft question and `<slug>.review.md` for another PR

# Handoff
Slice 1 left: no Rex adapter. Nobody made sure that its CLI is correct. The herdr adapter has no test, because a test must have a live herdr session.
Slice 2 left: the repo tabs file has no backup copy.
Slice 4 left: no test makes a ticket. Nobody made sure that `acli` accepts a ticket with no `additionalAttributes`.
Slice 5 left: no install for a missing tool. The skill gives the command only. Tests ran on macOS, Debian (dash), and Alpine (BusyBox).
Slice 6 left: `review_comments` is not a `userConfig` item. `feedback` finds Hunk with `command -v`. No GitHub PR comment source.
Slice 7 left: no `/plugin marketplace add yatesdev/claude-dev-flow` install test from GitHub. The repo must be public for it.
Slice 8 left: no ticket made through `gh` or an MCP tool in a test. The review skill works with GitHub only (`gh pr`).
Future: slices 12 and 13 abstract `gh pr` and Hunk. Other fixed tools go to profile lines or adapters the same way.
Slice 11 left: `ctx.sh` runs `claude plugin list` each time (0.6s). For a pack change, update the plugin, because `installPath` is the cache copy.
Slice 12 left: no test of the GitLab example on a GitLab server. `glab` flags are from v1.40.
Slice 13 left: GitHub replies go only to top-level comments (the API has no reply to a reply). No GitLab comment source.
Slice 14 left: zellij had tests in Docker only (zellij 0.46.1, Debian). The tab commands run in `sh -c`, not in the login shell.
Slice 15 left: `check-profile.sh` finds structure errors only. It does not run the Tracker commands.
Slice 16 left: a squash-merged branch stays, because `git branch -d` does not see it as merged. Briefs from before slice 16 have no `Workspace:` line.
Slice 17 left: the evals did not run here. The Bash sandbox refuses a machine with an AWS `credential_process`.
Slice 18 left: the user runs `/dev-flow-feedback` by hand until slice 19 adds `alt+c`. A second `/dev-flow-review` adds the findings to Hunk again. No Docker (dash, BusyBox) test run for `comments-hunk.sh add`.
Slice 19 left: no live test of `alt+c` in herdr and kitty. tmux and zellij `prompt` exit 1. A symlink in the worktree path can make herdr `cwd` differ from the Hunk `cwd`.
Slice 20 left: no live test in Hunk. The pane is empty after a Hunk restart until `alt+q`. Pane rows take mouse clicks only.
Minor fixes after slice 20: done (numbered alt+f choices, no unmark after a Claude reply, one alt+f at a time, pane keeps note order, herdr list with no agents, NOTE= when hunk is missing).
Slice 21 left: no live test of the fix-or-draft question. No draft PR (coordinator project). No pending GitHub comments.
Slice 21 review: open minor: with a fixes branch, /dev-flow-done acts on the fixes branch and leaves the local HEAD_REF branch, and its prompt does not name the .pr.md and .review.md files.
