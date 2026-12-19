# Goal
One coordinator session runs a ticket across repos: questions, one plan, repo sessions, contract relay, draft PRs, knowledge note.

Design: `docs/superpowers/specs/2026-12-14-coordinator-design.md`. First spine (slices 1 to 21): `docs/plans/2026-setup-spine.md`.

# Contracts
- Tickets root: profile frontmatter `tickets:`, else the `orchestrator_dir` setting, else `${XDG_DATA_HOME:-~/.local/share}/claude-dev-flow/tickets`.
  The profile comes from `ctx.sh key=KEY` (first profile whose Tracker `Key pattern:` matches). `ctx.sh` prints `TICKETS=`.
- Ticket folder: `<root>/<KEY>/`, a folder in one git repo at `<root>`. One trust dialog covers all tickets of that root.
- `PLAN.md` in the ticket folder: `# Goal`, `# Contracts`, `# Repos`, `# Slices`, `# Decisions`, `# Handoff`, and `Inbox read: N`. The coordinator and the user (devboard `e`, then `/dev-flow-coordinate KEY plan-edited`) write it.
- `# Repos` line: `- [state] repo | branch | WT | brief | last`, always 5 fields. `last` is the PR url, a question, or an error. The branch is written at the stop and never computed again. States: `planned`, `working`, `review`, `question`, `done`, `pr`.
- `inbox.md`: repo sessions append one line for each report, 4 fields with a tab between them: time, repo, TYPE, text. Types: `ready`, `question`, `contract`, `summary`.
- Briefs: `$BRIEFS/<REPO_ID>/<slug>.md`, with `BRIEFS=${XDG_DATA_HOME:-~/.local/share}/claude-dev-flow/briefs` from `ctx.sh`. Never under `~/.claude`.
- `scripts/coordinate.sh KEY` prints `DIR=`. `scripts/report.sh DIR REPO TYPE TEXT` appends to the inbox, then wakes the coordinator.
- Coordinator wake prompt: `/dev-flow-coordinate KEY inbox`. Repo prompt: `<KEY>: ... Read DIR/PLAN.md ...`. Both through `prompt.sh`.
- Repo brief section `## Coordination`: `Coordinator: DIR`, and the slice and `Contracts` are read from `DIR/PLAN.md`, never copied.
- Profile Host line `Draft:` must contain `--draft` (`check-profile.sh`). Default: `gh pr create --draft --title TITLE --body-file FILE --base BASE`.
- Profile frontmatter `knowledge:` (vault folder) and Tracker line `Link:` (ticket URL with `KEY`). Both optional.
- The coordinator never pushes or opens a PR before the user's go, and every PR is a draft.
- Hooks in `hooks/hooks.json` hold only rules that must not depend on the model. Each hook first checks its cwd and exits 0 if the rule does not apply.
  - `SessionStart` (sources `clear`, `compact`, `resume`): in a worktree whose brief has `## Coordination`, print `Coordinator: DIR. Read DIR/PLAN.md.`
  - `PreToolUse` on Bash: deny (`permissionDecision: "deny"`) `gh pr create` with no `--draft`, in all sessions.
  - `PreToolUse` on Bash: in a coordinated worktree, deny `git push` until `# Repos` marks that repo `pr`.

# Slices
<!-- [x] done, [>] current, [ ] next -->
1. [x] Coordinator start: `orchestrator_dir`, `coordinate.sh` (git ticket folder), `/dev-flow-coordinate` hand-off to a herdr workspace, restart from `PLAN.md`
2. [x] Repos: questions and repo proposal at one stop, `# Decisions`, repo sessions with `## Coordination` briefs, `SessionStart` hook that restores the coordination context
3. [x] Plan: `# Contracts` and `# Slices`, review in `hunk diff` beside the coordinator, go, dispatch
4. [x] Reports and relay: `/dev-flow-report`, `report.sh`, `inbox.md`, notifications, contract relay
5. [x] Draft PRs and knowledge note: Host `Draft:`, `--draft` check, `PreToolUse` guards (no non-draft PR, no push before the go), `knowledge:`, Tracker `Link:`
6. [>] Investigation spike: tagged preferences, vault index, memories (`docs/superpowers/specs/2026-12-14-context-store-investigation.md`)

# Handoff
Slice 1 left: the coordinator only reports state. No ticket read, no questions, no repos (slice 2). The `inbox` argument does nothing (slice 4). herdr only.
Slice 2 left: no plan and no dispatch (slice 3). Repo sessions wait for a go. The repo ranking uses names and ticket text only. No live test of the SessionStart hook in a real /clear.
Smoke test 1 (2026-12-15): briefs under ~/.claude needed a permission for each write, and a restart failed on an existing worktree. Both fixed. A restart computed a new branch name and made a second worktree. The `# Repos` line now stores the branch.
Slice 3 left: reports from repo sessions (slice 4). /dev-flow-feedback on PLAN.md comments not tested live. A prompt to a working repo session is not tested to queue.
Slice 4 left: no live repo session sends a report (the smoke test calls report.sh). Notifications only in herdr.
Slice 5 left: no real GitHub PR in a test (fake Draft: line). The guard reads only the command text, so a push through a script or alias is not seen.
