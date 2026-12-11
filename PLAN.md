# Goal
dev-flow works for other users: tools, tabs, profiles, and OS set at first install, not hard-coded.

# Contracts
- `userConfig` keys: `mux` (herdr|tmux|none, required, no default; rex when it has an adapter), `tabs`, `profiles_dir`, `backup_sync` (none|chezmoi), `review_comments` (hunk|none).
- `tabs` is one string: `label=cmd;label=cmd`. `{mb}` is the merge-base. The `claude` tab is always first. No `'` in values.
- Tabs precedence: `${CLAUDE_PLUGIN_DATA}/<REPO_ID>/tabs`, then profile frontmatter `tabs:`, then `userConfig.tabs`.
- Skills give `'${user_config.KEY}'` to scripts as arguments, in single quotes. Unset gives the literal text; scripts read it as empty.
- Mux adapter: `scripts/mux-<name>.sh check|open|tab|focus|tabs|remove`. `open ROOT WT LABEL FOCUS CMD` prints the workspace id. `remove W WT`.
- `scripts/setup.sh` finds installed tools and prints JSON for `claude plugin configure dev-flow@dev-flow --values-stdin`. Each slice adds its key.
- Profile lookup: `profiles_dir` first, then bundled `profiles/`. A user file with the same name overrides.
- `scripts/ctx.sh` prints `KEY=VALUE` lines. New keys add lines; old keys keep their names.
- Backup root: `${XDG_DATA_HOME:-$HOME/.local/share}/claude-dev-flow`.

# Slices
<!-- [x] done, [>] current, [ ] next -->
1. [x] First setup and terminal tool: `mux` asked at install, `setup.sh` detection, herdr and tmux adapters
2. [>] Tabs from `userConfig`, then profile, then repo override; `setup.sh` suggests tabs
3. [ ] User profiles folder; bundled `dev-incremental` moves out of the plugin
4. [ ] `ticket` works for any profile with a `Create:` line; fields and style guide from profile
5. [ ] macOS and Linux: `sha1sum` and uuid fallbacks, missing-tool check, install hints per OS
6. [ ] Review and feedback tools: review steps from profile, `review_comments` hunk|none
7. [ ] Backups and metadata: XDG backup path, `backup_sync`, neutral manifests, README install steps

# Handoff
Slice 1 left: Rex adapter (CLI not verified). herdr adapter not run in a test; it needs a live herdr session.
