# Goal
One coordinator session runs a ticket across repos: questions, one plan, repo sessions, contract relay, draft PRs, knowledge note.

Design: `docs/superpowers/specs/2026-12-14-coordinator-design.md`. First spine (slices 1 to 21): `docs/plans/2026-setup-spine.md`.

# Contracts
- Tickets root: profile frontmatter `tickets:`, else the `orchestrator_dir` setting, else `${XDG_DATA_HOME:-~/.local/share}/claude-dev-flow/tickets`.
  The profile comes from `ctx.sh key=KEY` (first profile whose Tracker `Key pattern:` matches). `ctx.sh` prints `TICKETS=`.
- Ticket folder: `<root>/<KEY>/`, a folder in one git repo at `<root>`. One trust dialog covers all tickets of that root.
- `PLAN.md` in the ticket folder: `# Goal`, `# Contracts`, `# Repos`, `# Slices`, `# Decisions`, `# Handoff`, and `Inbox read: N`. Only the coordinator writes it.
- `# Repos` line: `- [state] repo | WT | brief | PR url`. States: `planned`, `working`, `review`, `question`, `done`, `pr`.
- `inbox.md`: repo sessions append one line for each report: `<time> <repo> <TYPE> <text>`. Types: `ready`, `question`, `contract`, `summary`.
- `scripts/coordinate.sh KEY` prints `DIR=`. `scripts/report.sh DIR REPO TYPE TEXT` appends to the inbox, then wakes the coordinator.
- Coordinator wake prompt: `/dev-flow-coordinate KEY inbox`. Repo prompt: `<KEY>: ... Read DIR/PLAN.md ...`. Both through `prompt.sh`.
- Repo brief section `## Coordination`: `Coordinator: DIR`, and the slice and `Contracts` are read from `DIR/PLAN.md`, never copied.
- Profile Host line `Draft:` must contain `--draft` (`check-profile.sh`). Default: `gh pr create --draft --title TITLE --body-file FILE --base BASE`.
- Profile frontmatter `knowledge:` (vault folder) and Tracker line `Link:` (ticket URL with `KEY`). Both optional.
- The coordinator never pushes or opens a PR before the user's go, and every PR is a draft.

# Slices
<!-- [x] done, [>] current, [ ] next -->
1. [x] Coordinator start: `orchestrator_dir`, `coordinate.sh` (git ticket folder), `/dev-flow-coordinate` hand-off to a herdr workspace, restart from `PLAN.md`
2. [>] Repos: questions and repo proposal at one stop, `# Decisions`, repo sessions with `## Coordination` briefs
3. [ ] Plan: `# Contracts` and `# Slices`, review in `hunk diff` beside the coordinator, go, dispatch
4. [ ] Reports and relay: `/dev-flow-report`, `report.sh`, `inbox.md`, notifications, contract relay
5. [ ] Draft PRs and knowledge note: Host `Draft:`, `--draft` check, `knowledge:`, Tracker `Link:`
6. [ ] Investigation spike: tagged preferences, vault index, memories (`docs/superpowers/specs/2026-12-14-context-store-investigation.md`)

# Handoff
Slice 1 left: the coordinator only reports state. No ticket read, no questions, no repos (slice 2). The `inbox` argument does nothing (slice 4). herdr only.
