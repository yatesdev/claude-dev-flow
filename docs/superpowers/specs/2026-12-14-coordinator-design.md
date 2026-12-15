# Ticket coordinator for work in more than one repo (project B)

## Intent

The user does one ticket, such as API-1998, in more than one repo. Each repo has its own worktree and Claude session.
Today the user has no single location to monitor them. The user must also tell each session about a change in another
session, for example an API response shape change.

The coordinator is one Claude session in a ticket folder. The user talks to it. It starts the repo sessions, owns one plan
for the ticket, sends work and contract changes to the repo sessions, stops at fixed points for the user, opens draft PRs,
and writes the plan and decisions to the user's Obsidian vault.

## Goals

- One session (the coordinator) for one ticket, in the folder `<orchestrator_dir>/<KEY>/`.
- The life of a ticket, with stops (⏸) where the coordinator waits for the user:
  1. **Start.** The user says "fetch API-1998". The coordinator reads the ticket and its context.
  2. **Questions** ⏸. The coordinator proposes the repos and asks about ambiguous acceptance criteria and high-level
     implementation choices. The user confirms or changes the repos.
  3. **Workspaces.** For each confirmed repo, the coordinator makes the worktree, brief, and workspace, the same as `/dev-flow-start`.
  4. **Plan** ⏸. The coordinator writes one plan with one slice for each repo and a `Contracts` section. It opens the plan
     in `hunk diff` beside itself. The user comments in Hunk and pushes `alt+c`, or gives the go.
  5. **Implement.** The coordinator sends each repo session its slice. Each session implements and reviews its own work.
     A session reports back when it is ready for the user's review, when it has a question, and when it changes a contract.
     The coordinator tells the user ⏸ for each review or question.
  6. **Contract relay.** When a session reports a contract change, the coordinator updates `Contracts` and sends the change
     to each other session that the contract affects.
  7. **User review.** The user reviews each repo with `/dev-flow-review` (Hunk, `alt+f`, `alt+c`).
  8. **Draft PRs** ⏸. Each repo session writes its PR summary file. The user reads and edits the files, then gives the go.
     The coordinator pushes each branch and opens a **draft** PR with that summary.
  9. **Knowledge note.** The coordinator writes the plan, the decisions, the Jira link, and the PR links to the vault.
- The transport between sessions works with no LLM: herdr prompts and files.
- A ticket with one repo uses the same flow.

## Non-goals

- No tmux or zellij `prompt` verb in this project. The coordinator needs herdr.
- No automatic merge, no ready (not draft) PR, no review submit, no public comment.
- No detection of contract changes from diffs (method 1). The repo session reports its own changes (method 2).
- No parallel tickets in one coordinator. One coordinator has one ticket.

## Anti-goals (failure, also if the code works)

- A PR that is not a draft. There are no exceptions.
- A push or a PR before the user's go at stop 8.
- A repo session that changes a contract and the other sessions do not get the change.
- The coordinator starts a session in a repo that the user did not confirm.
- State that is only in a model context. After a restart of any session, the files must give the full state.
- The knowledge note replaces text that the user wrote.

## Decisions

| Item | Decision | Source |
|---|---|---|
| Who the user talks to | A Claude coordinator session | User |
| Plan owner | The coordinator: one plan, one slice for each repo, `Contracts` (option A) | User |
| Repo list | The coordinator proposes, the user confirms at stop 2 | User |
| Transport | herdr `prompt` in both directions, state in files (1A) | User |
| Where | Inside `dev-flow` | User |
| PR | Draft only, after the user's go, with the edited summary | User |
| Contract changes | The producer session reports its own changes (method 2) | User |
| Knowledge note | `<vault>/<PROJECT>/<KEY>.md`, with plan, decisions, Jira link, PR links | User |
| Plan in a pane | Shown automatically in herdr | User |

## Approaches considered

1. **herdr prompts and files (chosen).** The coordinator and the repo sessions send text with `prompt.sh`. All state is in
   files in the ticket folder. Delivery needs no LLM. A restart loses nothing.
2. **Claude Code agent messages.** No herdr code, but not verified between separate terminal sessions, and delivery
   depends on the model calling a tool.
3. **Subagents in the coordinator.** Simple, but the user loses the repo sessions that the user can visit.

Inside `dev-flow` and not a separate plugin, because the coordinator uses `ctx.sh`, the profiles, the briefs, the mux
adapters, and `prompt.sh`. A dependent plugin cannot call them through `${CLAUDE_PLUGIN_ROOT}`.

## Simplifications (revision 2, 2026-12-14)

| Revision 1 | Revision 2 | Why |
|---|---|---|
| Four state files: `PLAN.md`, `status.md`, `decisions.md`, `inbox.md` | Two: `PLAN.md` (coordinator) and `inbox.md` (repo sessions append) | `PLAN.md` gets `# Repos` and `# Decisions` sections. One file to read for the full state. |
| Ticket folder is a plain folder | One git repo at `orchestrator_dir`, one folder per ticket | `git log` is the history of the plan and the decisions. `hunk diff` works on it, so plan review uses the Hunk loop that exists. |
| New `plan` tab with `hx` | `hunk diff` beside the coordinator | The same review as for code: comments, `alt+c`, and the coordinator's cwd is the folder, so `alt+c` reaches it. |
| New `open.sh coordinated` mode | No new mode | The start prompt already waits for a go. The coordinator's prompt is that go. |
| A brief per repo with a copy of the slice | The brief points to `PLAN.md` | One source of truth. A contract change needs no brief change. |
| Contract relay as its own slice | Part of the reports slice | A relay is a `PLAN.md` change plus a "read PLAN.md again" prompt. |
| 8 slices | 5 slices | Fewer handoffs. Each slice still ships alone. |

## Design

### Ticket folder

`<root>/<KEY>/`, a folder in one git repo at `<root>`. Root (revision 3): the profile `tickets:` key (selected by the ticket key pattern), else the `orchestrator_dir` setting, else `~/.local/share/claude-dev-flow/tickets`. For Incremental: `~/development/incremental/tickets`. A nested repo for each ticket would need its own Claude Code trust dialog: trust on a repo root covers its folders but not a nested repo (code.claude.com/docs/en/permissions). `orchestrator_dir` is a new `userConfig` item, default `~/dev-flow`.

| File | Writer | Content |
|---|---|---|
| `PLAN.md` | coordinator | `# Goal`, `# Contracts`, `# Repos`, `# Slices`, `# Decisions`, `# Handoff`. |
| `inbox.md` | repo sessions, append only | One line for each report: time, repo, type, text. |

- `# Repos`: one line for each repo: `- [state] repo | branch | WT | brief | PR url`. The branch is fixed at the stop. States: `planned`, `working`, `review`, `question`, `done`, `pr`.
- `# Slices`: one slice for each repo, in the spine format. The slice text is what the repo session does.
- `# Decisions`: each question and the user's answer, in order.
- `PLAN.md` also has the line `Inbox read: N`, the last inbox line that the coordinator has read.
- The coordinator commits `PLAN.md` after each go, so `git log` shows each version that the user approved.

### Start: `scripts/coordinate.sh KEY` and `skills/dev-flow-coordinate/SKILL.md`

- `coordinate.sh KEY` (fixed shell work, no LLM): makes `<orchestrator_dir>/<KEY>/` with `git init` and an empty `PLAN.md`
  and `inbox.md` (first commit), if it does not exist. It prints `DIR=`.
- The skill: if the session cwd is not `DIR`, it runs `herdr workspace create --cwd DIR --label KEY`, runs
  `claude --name KEY "/dev-flow-coordinate KEY"` in its pane, and stops. The new session is the coordinator.
  If the cwd is `DIR`, this session is the coordinator. It reads `PLAN.md` and continues from `# Repos` (the restart path).
- Profile: the first profile whose Tracker key pattern matches `KEY`. If more than one matches, ask. Each repo uses its
  own profile from `profile.sh`, as `/dev-flow-start` does.

### Questions and repos (stop 2)

- Propose repos: the git repos under the profile `paths` globs (depth 2), ranked by the ticket text. If the only glob is `*`, ask.
- Ask the questions and the repo list in one stop. Write the answers to `# Decisions`.
- For each confirmed repo: `start.sh`, brief, `open.sh start`, as `/dev-flow-start` does. Branch name from that repo's profile.
  The brief gets `## Coordination`: `Coordinator: DIR`, "Your slice and `Contracts` are in `DIR/PLAN.md`. Read it again each
  time the coordinator sends you a message.", and the report rules.

### Plan (stop 4)

- Write `# Contracts` and `# Slices`. Open `hunk diff --watch -- PLAN.md` in a pane to the right of the coordinator.
- The user comments in Hunk and pushes `alt+c` (the coordinator does them with `/dev-flow-feedback`), or gives the go.
- On the go: commit `PLAN.md`, then send each repo `"<KEY>: go. Read DIR/PLAN.md, do your slice."`.

### Reports and relay

- A repo session runs `/dev-flow-report TYPE TEXT`. Its `allowed-tools` approve `scripts/report.sh`, so there is no permission stop.
- `report.sh DIR REPO TYPE TEXT`: append to `inbox.md`, then `prompt.sh DIR "/dev-flow-coordinate KEY inbox"`.
  If the prompt fails, `herdr notification show`. The line stays in the inbox, so a lost prompt only delays the report.
- Types: `ready`, `question`, `contract`, `summary`.
- The coordinator reads the inbox from `Inbox read:`, updates `# Repos`, and tells the user with `herdr notification show`
  for `ready` and `question`.
- `contract`: update `# Contracts`, commit, and send `"<KEY>: contract changed by <repo>. Read DIR/PLAN.md again."` to the other repos.
- If a prompt to a repo fails, set its state to `question` with the reason, and tell the user.

### Draft PRs (stop 8)

- The summary is the slice 21 file `<slug>.pr.md`. `/dev-flow-feedback` writes it again each round and reports `summary`.
- The user decides when the reviews are complete and gives the go.
- For each repo: `git push -u REMOTE BRANCH`, then the profile Host `Draft:` line with the title and body file.
  Default: `gh pr create --draft --title TITLE --body-file FILE --base BASE`.
- `check-profile.sh` fails a `Draft:` line with no `--draft`. Write each PR URL to `# Repos`.

### Knowledge note

- Profile frontmatter `knowledge:` (vault folder for that profile) and Tracker line `Link:` (ticket URL template). Both optional.
- `<knowledge>/<PROJECT>/<KEY>.md`: frontmatter (`date`, `tags: [work/<context>, jira/<project>/<number>]`, `tickets: [KEY]`),
  the ticket link, the PR links, `# Goal`, `# Contracts`, `# Slices`, and `# Decisions` from `PLAN.md`.
- If the file exists, append a dated `## dev-flow` section. Do not change other text.

## Slices

Order: the first spine is complete (slices 1 to 21). Move it to `docs/plans/2026-setup-spine.md` and start a new `PLAN.md`.

1. **Coordinator start.** `orchestrator_dir`, `coordinate.sh` (git ticket folder), the `dev-flow-coordinate` hand-off, restart from `PLAN.md`.
2. **Repos.** Questions and repo proposal at stop 2, `# Decisions`, repo sessions with `## Coordination` briefs.
3. **Plan.** `# Contracts` and `# Slices`, `hunk diff` review, go, dispatch.
4. **Reports and relay.** `/dev-flow-report`, `report.sh`, `inbox.md`, notifications, contract relay.
5. **Draft PRs and knowledge note.** Host `Draft:`, the `--draft` check, `knowledge:`, Tracker `Link:`.

Then the investigation spike (`2026-12-14-context-store-investigation.md`).

## Unverified

- That `hunk diff` and `alt+c` work in a ticket folder that is a new git repo. Check in slice 1.
- That a herdr prompt to a `working` Claude session queues and is not lost. herdr rejects a `blocked` agent.
- That `prompt.sh` from a repo session (Bash tool) can reach herdr.
- That `gh pr create --draft` prints the URL as its last line.

## Left to the builder

- The exact text of the skill steps (STE, imperative).
- The repo ranking rule.
- Tests in `scripts/test.sh` for `coordinate.sh`, `report.sh`, and the `Draft:` check.

## Related investigation

`2026-12-14-context-store-investigation.md`: tagged preferences, a SQLite ticket index, and memories.
