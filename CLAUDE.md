# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this is

A Claude Code plugin marketplace (`dev-flow`, `.claude-plugin/marketplace.json`) with one folder for each plugin in `plugins/`:

- `plugins/dev-flow/`: Markdown skills and profiles. Only `technical-writing-style` and `scripts/guard.py` have Python code (stdlib only).

A plugin cannot read files of another plugin, because Claude Code installs each plugin to its own cache folder (`installPath` in `~/.claude/plugins/installed_plugins.json`).
Each plugin has its own `version`. Increase it in the `plugin.json` of the plugin that changed.
Paths below, other than `docs/` and `PLAN.md`, are relative to `plugins/dev-flow/`. Run the commands from that folder.

- Validate manifests: `claude plugin validate .` at the repo root (marketplace) and in each plugin folder (LICENSE and icon warnings apply only to directory submission).
- Test the STE lint: `python3 -I skills/technical-writing-style/test_lint.py`. It uses its own fixture, not the STE data.
  Test the dictionary CLI: `python3 -I skills/technical-writing-style/test_terms.py`.
- Lint the Python files (functional style, type annotations, Google docstrings, Python 3.12+, rules in `ruff.toml`): `ruff format --check .` and `ruff check .`.
- The marketplace is installed from this local path, so edits load in place. Apply them with `/reload-plugins` or a new session.

## Architecture

- `skills/*/SKILL.md`: the skills. `start` and `pr-review` are step-by-step shell runbooks. `review` runs the review steps on the current worktree and adds the findings to Hunk (`comments-hunk.sh add`); `feedback` replies to review comments from `scripts/comments-<name>.sh` (hunk, then github);
  `ticket` drafts a ticket from the profile `ticket-style:` guide (default `style-guide.md`).
  After approval, it creates the ticket with the profile Tracker lines. The skill has no tracker commands.
  `build-style-guide.md` tells a user how to make a guide from their Jira history.
- `skills/technical-writing-style/`: STE lint and correction. `SKILL.md` has `disable-model-invocation: true`, so the Skill tool
  refuses it. Other skills read `../technical-writing-style/procedure.md` and pass `DATA`, `PROFILE_TERMS`, `TERMS`, `TEXT`, `MAX`, `IGNORE` to it.
  Callers: `ticket` (summary and body before approval), `feedback` (reply summaries before posting).
  Callers run the procedure in a Haiku subagent. The subagent writes the corrected text back to `TEXT`.
  STE data lives in `${CLAUDE_PLUGIN_DATA}/ste100/`, built by `setup <pdf>`. Never commit it: the ASD-STE100 text is copyrighted
  and this repo is public. `test_lint.py` fixture rows are not copied from the standard.
- Repo dictionary: `${CLAUDE_PLUGIN_DATA}/<REPO_ID>/repo-dictionary.tsv` (cols word, pos, status TN|TV|N, use_instead, note),
  in plugin data (not with the briefs). Its rows override the STE dictionary. `terms.py` writes it and copies it to
  `${XDG_DATA_HOME:-~/.local/share}/claude-dev-flow/repo-dictionary/<REPO_ID>.tsv`, because uninstall deletes plugin data.
  If `userConfig.backup_sync` is `chezmoi`, the skill runs `chezmoi re-add` on the copy if chezmoi manages it.
- Profile dictionary: `${CLAUDE_PLUGIN_DATA}/profile-<name>/profile-dictionary.tsv`, same columns, backup in
  `${XDG_DATA_HOME:-~/.local/share}/claude-dev-flow/profile-dictionary/<name>.tsv`. Lint order: STE, then profile, then repo; a later file overrides.
- Profiles are per-context rules. The plugin has only `profiles/dev-personal.md`. User profiles are in `profiles_dir`
  (default `${XDG_CONFIG_HOME:-~/.config}/dev-flow/profiles`). `examples/profiles/` has examples. They are not selected.
  Frontmatter `paths` globs select a profile against the repo root.
- Skills call scripts as `${CLAUDE_PLUGIN_ROOT}/scripts/...` and `${CLAUDE_PLUGIN_ROOT}/skills/technical-writing-style/...`.
  Claude Code substitutes it in skill Markdown only. `allowed-tools` pre-approves these paths. Moving the directories breaks this.
  Scripts find `profiles/` relative to themselves.
- Contract between skills and profiles: every profile must have the sections `Tracker`, `Branch`, `Label`, `Base`.
  An optional `Host` section gives the PR `List:`, `View:`, and `Fork ref:` lines for `pr-review`. With no `Host` section, `pr-review` uses `gh`.
  An optional `Review` section gives the steps of `review`. With no `Review` section, `review` uses `/code-review`,
  and `ponytail-review` if it is installed.
  `Tracker` must give a key pattern, a read command, what to keep, and related keys. A new profile needs all of these.
- Optional profile frontmatter `writing-style: ste|none` (missing means none). `ste` makes `ticket` and `feedback` run the
  STE procedure. Each profile has `contract: 1`. `ctx.sh` stops on a different number.
  Change the number only for a change that breaks the current profiles. Other optional keys: `tabs:`, `ticket-style:`, `remote:` (default `origin`, given as `REMOTE` by `ctx.sh`), `tickets:` (coordinator tickets root, given as `TICKETS`), and `knowledge:` (vault folder for the coordinator note, given as `KNOWLEDGE`).
  Optional profile lines: Host `Draft:` (must have `--draft`, `check-profile.sh` checks it) and Tracker `Link:` (ticket URL with `KEY`).
- `start` and `pr-review` repeat the same environment check (step 1). Change both together.
- Fixed shell work is in scripts, so the model makes fewer calls: `start.sh` and `review.sh` create the worktree and
  print `WT BRIEF SID MB`; `open.sh <MUX> start|review|coordinated` opens the workspace and tabs (`review` and `coordinated` do not take the focus). The model only decides and writes the brief.
- Coordinator (`PLAN.md` spine, design `docs/superpowers/specs/2026-12-14-coordinator-design.md`): `coordinate.sh KEY [ROOT]`
  makes `<orchestrator_dir>/<KEY>/` with `PLAN.md` and `inbox.md`, inside one git repo at `<orchestrator_dir>` (Claude Code trust on a repo root covers its folders, not a nested repo), and prints the resolved `DIR`.
  `/dev-flow-coordinate` hands off to a new Claude in that folder through the `workspace` verb, so the coordinator's cwd is
  always `DIR` and `prompt.sh` finds it. `PLAN.md` there is the full state. The coordinator writes it. The user can also edit it (devboard `e`), then `/dev-flow-coordinate KEY plan-edited` reads the change.
  `repos.sh PROFILE_FILE [EXCLUDE]` lists the git repos (depth 2) under the profile `paths`, for the repo proposal.
  The coordinator starts each repo session with its own commands (a Read of another SKILL.md gets no substitution), `open.sh coordinated` (no focus,
  waits for the coordinator), and a brief with `## Coordination` (`Coordinator: DIR`). The plan (`# Contracts`, `# Slices`) stays uncommitted
  until the go, and `split` (herdr: `$HERDR_PANE_ID`) shows it in `hunk diff` beside the coordinator. Hunk sends its own cwd (verified), so `alt+c` reaches it.
  Repo sessions report with `/dev-flow-report TYPE TEXT` (`ready`, `question`, `contract`, `summary`). It runs `report.sh DIR REPO TYPE TEXT`:
  one line to `DIR/inbox.md` (the record), then `prompt.sh DIR "/dev-flow-coordinate KEY inbox"`, else a `notify`. The coordinator reads the
  inbox from `Inbox read: N` (step 13). `feedback` reports `summary` after it writes `<slug>.pr.md` in a coordinated worktree.
- Hooks are in `hooks/hooks.json`, only for rules that must not depend on the model. Each hook exits 0 with no output when it does
  not apply. `SessionStart` (`resume|clear|compact`) runs `coord-context.sh ${CLAUDE_PLUGIN_DATA}`: in a worktree whose brief
  has `Coordinator:`, it prints `Coordinator: DIR. Read DIR/PLAN.md.`, so the session keeps its coordinator after `/clear`.
  `PreToolUse` (`Bash`) runs `guard.sh`. It starts `guard.py` only when the input has `push`, `create`, or `ready` (about 10 ms
  otherwise). `guard.py` splits the command with `shlex` (quotes, heredocs, `;`, `&&`, `cd`, `git -C`/`-c`), so text in a
  commit message or an `echo` is not a command. With no `python3` or on an error, it allows. Rules: it denies `gh pr create` and `glab mr create` with no `--draft` in all sessions, and
  `git push` (also `git -C WT push`) in a coordinated worktree until the ticket `PLAN.md` marks that repo `[pr]`. It reads only the command text.
- Terminal tools are adapters: `scripts/mux-<name>.sh check|open|tab|start|focus|tabs|remove|prompt|agent|place|workspace|split|notify`. `open.sh` runs `start` after
  the last `tab`. An adapter can ignore a verb. zellij makes the session at `start`, from one layout, because a background
  zellij session with no client does not add tabs. `open.sh` uses them. With `none`, it prints `RUN=` and `TAB=` lines.
  A new tool needs one adapter file and an entry in the `mux` `options` in `plugin.json`.
- `prompt WT TEXT` sends TEXT to the Claude pane with cwd WT (herdr only, the others exit 1). Hunk starts it outside Claude,
  through `hunk/devflow/index.tsx` (`alt+c`) and `scripts/prompt.sh`, so `prompt.sh` uses the first adapter whose `check` passes,
  not `userConfig`. `install-hunk.sh` (step 1 of `start` and `pr-review`) copies these files to fixed XDG paths when they change,
  because the plugin cache path changes with each version. It also copies `coordinate.sh`, so devboard (a Jira board TUI) can start a coordinator with no Claude session. Type-check `devflow/` against the `hunkdiff` npm types with `tsc`.
  `hunk/devflow/notes.ts` has the open-note rules (tested by `notes.test.ts` with node 23+). A CLI note always has source `agent`,
  so an `alt+f` fix mark is a reply with the author `fix`. Hunk serves `react`, so do not add it as a dependency.
- `scripts/hunk.sh WT beside|tab|back` moves the live Hunk session of WT (`hunk session list` pid, then the herdr pane with that foreground pid)
  beside the Claude pane or to a new tab (`place`). With no live session, it starts `hunk diff <MB> --watch`, so a worktree has one Hunk session.
  `start.sh` and `review.sh` store MB in `$(git rev-parse --git-path devflow-mb)`; an older worktree falls back to `origin/HEAD`.
  `back` (`agent` verb, Hunk `alt+b`) focuses the Claude pane with cwd WT.
- `hooks/register.tsx` is a hooks module (Claude Code mod API) in `hooks.json` `modules`. It is a leader menu: `ui.key` hooks take `;` in
  an empty prompt (a `PromptHint` pass-through stores `isDraft`) or `alt+;` at any time, and show a right-aligned `AbovePrompt` box from
  the `MENUS` table. Each item has a key, a label, a `when` (`worktree`, `coordinated` from `coord-context.sh` at `session.start`, `other`),
  and an action: `submit` (`$.prompt.submit`, for a skill with no arguments), `fill` (`$.prompt.fill`, you add arguments), `hunk` (`hunk.sh`),
  or `open` (a sub-menu). A new item also needs its key in the literal `KEYS` list, so the matcher stays exact. `x` or Escape closes the box.
  `ui.key` is not raised for a bound key, so these keys must stay unbound in `keybindings.json`. Check it with `claude plugin validate plugins/dev-flow`.
- User values are `userConfig` in `plugin.json`. Skills give `'${user_config.KEY}'` to scripts in single quotation marks.
  If the user did not set a value, the text stays `${user_config.KEY}`. In double quotation marks, Bash gives an error for it.
  `ctx.sh` reads that text as no value.
  `scripts/setup.sh` finds installed tools and prints JSON for `claude plugin configure dev-flow@dev-flow --values-stdin`.
- Profile selection comes only from `scripts/profile.sh <ROOT> [<USER_DIR> [<PACK_DIR>...]]`. It reads the user folder, then the
  pack folders, then the plugin folder. The first file with a name wins. `ctx.sh` finds packs with `claude plugin list --json`
  (`enabled` or `projectEnabled`, then `<installPath>/dev-flow/profiles`). That call takes about 0.4 s, so `ctx.sh` makes it only if
  `${CLAUDE_CONFIG_DIR:-~/.claude}/plugins` (`installed_plugins.json` or `synced/*/*`) has a plugin with a `dev-flow/profiles` folder. `examples/profile-pack/` is an example pack.
  Frontmatter `dictionary:` (relative to the profile file) gives `SHARED_TERMS`, linted before `PROFILE_TERMS`. The first profile, other than `dev-personal`, with a `paths` glob
  that agrees with ROOT (`~` expanded) is selected. Else `dev-personal` (the user file if there is one).
  It prints the file path. `PROFILE` is the file name, so a profile file name must be the same as its `name`.
- `scripts/check-profile.sh FILE...` checks the profile contract (name, `contract: 1`, sections, `Create:` lines).
  `/dev-flow-profile` writes a profile from an example and runs it. `test.sh` runs it on the plugin and example profiles.
- `scripts/cleanup.sh` removes a worktree for `/dev-flow-done`. It reads `Workspace:` from the brief, stops on changes that
  are not committed, and removes the branch with `git branch -d` (merged branches only).
- Skill evals: `evals/` (`claude plugin eval . --runs 1 --ablation none --model haiku --no-publish --scaffold --allow-tools Bash`).
  The cases grant Bash. Thus they need a machine where the Bash sandbox can run. An AWS `credential_process` stops it.
- Lint the scripts: `shellcheck -s sh scripts/*.sh skills/technical-writing-style/build/build.sh`. Default rules, no results.
- Scripts are POSIX `sh` for macOS and Linux. Use a fallback for a tool that one OS does not have (`sha1sum` or `shasum`,
  `uuidgen` or `/proc/sys/kernel/random/uuid`). `ctx.sh` gives `MISSING` (tools not found) and `PKG` (package manager).
- Test the shared scripts: `sh scripts/test.sh`. Linux: run it in `debian:12-slim` (dash) and `alpine` (BusyBox). It tests the tmux adapter on a private server (`TMUX_TMPDIR`), not the herdr adapter.
- Live coordinator test: `sh scripts/smoke-coordinator.sh all` (in herdr, after a merge to `main`, about $1). It runs real `claude -p`
  sessions against the installed plugin on throwaway repos with key `smoke-1`, checks only files, git, and herdr state, and cleans up.
  It uses the fixed sandbox `/tmp/devflow-smoke`, so the trust dialogs for its 3 repos come only on the first run. Evals do not run on macOS: the eval sandbox breaks `/usr/bin/git`.
- `REPO_ID` comes only from `scripts/repo-id.sh <ROOT>`. Briefs and the repo dictionary use it, so a change moves both.
- Skills get `ROOT PROFILE PROFILE_FILE REPO_ID STYLE MUX MUX_OK TABS` in one call from `scripts/ctx.sh` (run in the repo). It wraps `profile.sh` and `repo-id.sh`.
  Its arguments are `key=value`: `mux`, `tabs`, `profiles`, `data`, `key` (select the profile by its Tracker `Key pattern:`, not by the repo path), and `root` (the repo, in place of the cwd; `start` and `pr-review` pass it from the request, so another session or a panel can start them). `scripts/test.sh` puts a fake `claude` first on `PATH`. Each skill that uses it gives `profiles`.

## Runtime conventions the skills depend on

- Must run inside the `mux` tool (herdr: `HERDR_ENV=1`. tmux: `TMUX` set), unless `mux` is `none`.
- Tabs: `claude` first, then `TABS` (`label=cmd;label=cmd`, `{mb}` is the merge-base). `ctx.sh` uses the first value that it finds:
  `${CLAUDE_PLUGIN_DATA}/<REPO_ID>/tabs`, profile frontmatter `tabs:`, `userConfig.tabs`, then a built-in default.
  The built-in default is necessary because an unset `userConfig` value stays as literal text, also with a `default`.
  `scripts/open.sh` makes sure that the tabs it opened agree with `TABS`.
- Worktrees go under `<repo>/.claude/worktrees/<slug>` (review slugs start with `review-`). `ROOT` is the primary checkout, from `--git-common-dir`.
- The claude tab starts with `claude --session-id $SID --name "$LABEL"`, so the session name matches the workspace label (tmux: session name, `.` and `:` changed to `-`).
  `SID` is stored in the brief as `Session:`. It restores the session with `claude --resume` if the agents view switches the tab to another session.
  `start.sh` reuses the `SID` of an existing brief with `--resume`.
- Briefs go to `$BRIEFS/<repo dir name>-<8-char sha1 of ROOT>/<slug>.md`, outside the repo, so they are never committed.
  `ctx.sh` prints `BRIEFS=${XDG_DATA_HOME:-~/.local/share}/claude-dev-flow/briefs`. They are not in `${CLAUDE_PLUGIN_DATA}`,
  because Claude Code asks permission for each write under `~/.claude` (a coordinator writes many briefs), also in `claude -p`.
  With `data=`, `ctx.sh` moves old briefs and their `.pr.md` and `.review.md` files from plugin data to `BRIEFS` one time.
  `start.sh` reuses a worktree that exists on the same branch (`NOTE=worktree exists, reused`), so a restart can run it again.
  `feedback` writes `<slug>.pr.md` (own work) or `<slug>.review.md` (`review-` brief) next to it. `cleanup.sh` removes all three.
  Skills find the brief by its `Worktree:` line, not by the folder name.
  The repo subdirectory keeps the same slug in two repos apart; the hash keeps two checkouts with the same dir name apart. A `<repo>-<slug>` prefix can collide (`a-b`+`c` = `a`+`b-c`).
  Claude Code substitutes `${CLAUDE_PLUGIN_DATA}` in skill Markdown only; it is not an env var in Bash.
  `claude plugin uninstall` deletes it unless `--keep-data` is given.
- Hunk tab diffs from the merge-base with the base ref, so stacked branches show only their own changes.
- `ticket` runs only on a profile with a Tracker `Create:` line. That profile must also have `Body format:` (markdown, adf, text)
  and `Key:`. `Payload:`, `Types:`, `Update:`, and `Search:` are optional. A line can give a command or an MCP tool.
  `Body format:` is not `Format:`, because the Branch section has a `Format:` line. `scripts/test.sh` checks these lines
  in the plugin and example profiles. `adf.md` gives the Markdown to ADF rules, for Jira through `acli`.
  The guide gives a `Required phrases:` line, which `ticket` gives to the STE procedure as `IGNORE`.

## Writing style for skills and profiles

Imperative steps in ADS-STE100 Simplified Technical English. Exact commands in backticks. Read IDs from command JSON, never predict them.

## Code style

Python (`lint.py` is the model):

- Python 3.12 is the minimum. Use PEP 695 syntax (`type Row = ...`, `def group[K, V](...)`), not `TypeVar` or `TypeAlias`.
  Exception: `scripts/guard.py` must parse with Python 3.9. `guard.sh` runs plain `python3`, and on a `SyntaxError` the hook allows all commands.
- Write small pure functions, comprehensions, and `NamedTuple` records with named fields. Use a loop where it is clearer than `reduce` or `accumulate`.
- Give each function full type annotations and a Google docstring (`Args:`, `Returns:`) in STE. Give each module a docstring.
- Close each file with `with open(...)`. Put the CLI in `main()` under `if __name__ == "__main__":`. Keep module-level code to constants.
- Each CLI has one stdlib test file (`test_<name>.py`, plain `assert`, a temp folder, runs with `python3 -I`). Write it before a refactor, and run it against the old code.
- Gate: `ruff format --check .` and `ruff check .` in `plugins/dev-flow` (`ruff.toml`) give no findings.

Shell:

- POSIX `sh`, clean with `shellcheck -s sh`. Run `scripts/test.sh` under `sh` and `dash`.
- Every skill calls `ctx.sh`. Keep it, and each hook, fast: no slow CLI call when a file check gives the answer. Parse a file in one `awk` pass, not one pass for each key.
- Do not start one process for each item of a list when one call or a filter can do it. If a loop is necessary, put the likely match first.

All code:

- Give each predicate a name that starts with `is_` or `has_` (TypeScript: `is` or `has`, for example `isUserNote`).
  A predicate is a function that returns a bool, or a shell function that gives only an exit status.
- A speed change gives the time before and after, and the output stays the same (`cmp` or `diff` against the old version).
- A refactor does not change behavior. If a test must change, say why in the commit message.
