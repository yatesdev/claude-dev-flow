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
     in a herdr pane and tells the user. The user gives the go.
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

## Design

### Ticket folder (my call)

`<orchestrator_dir>/<KEY>/`. `orchestrator_dir` is a new `userConfig` item, default `~/dev-flow`.

| File | Writer | Content |
|---|---|---|
| `PLAN.md` | coordinator | Goal, `Contracts`, one slice for each repo, Handoff. The same spine format as the repo `PLAN.md`. |
| `status.md` | coordinator | One line for each repo: `repo`, `WT`, `BRIEF`, state. States: `planned`, `working`, `review`, `question`, `done`, `pr`. |
| `decisions.md` | coordinator | Each question from stop 2 and later, with the user's answer, in order. |
| `inbox.md` | repo sessions (append only) | Each report from a repo session, with time. |

Only the coordinator writes `PLAN.md`, `status.md`, and `decisions.md`. A repo session only appends one line to `inbox.md`
for each report. Thus each file has one kind of writer, and appends of one line do not conflict.

### Coordinator skill: `skills/dev-flow-coordinate/SKILL.md` (new)

- Start (my call): the user runs `/dev-flow-coordinate API-1998` in any Claude session in herdr.
  - If the session cwd is not `<orchestrator_dir>/<KEY>`, the skill makes the folder, runs
    `herdr workspace create --cwd <folder> --label <KEY>`, and starts `claude --name <KEY> "/dev-flow-coordinate <KEY>"` in it.
    Then it stops. The new session is the coordinator. Thus `prompt.sh` always finds it by `cwd == <folder>`.
  - If the session cwd is the folder, this session is the coordinator.
- Profile (my call): the coordinator profile is the first profile whose Tracker key pattern matches `KEY`. If more than one
  matches, ask. It gives the Tracker, `knowledge:`, and the repo `paths`. Each repo uses its own profile from `profile.sh`
  for Branch, Label, Base, `remote:`, Review, and Host, as `/dev-flow-start` does.
- Branch names (my call): the profile Branch rule of each repo, with the key. The coordinator shows them at stop 2.
- If the coordinator profile has no `paths` glob other than `*`, the coordinator does not scan. It asks the user for the repos.
- If `<KEY>/` exists, read the files and continue from `status.md`. This is the restart path.
- Steps 1 to 9 of Goals. Each stop uses AskUserQuestion or a plain question and waits.
- Repo proposal: the git repos under the profile `paths` globs, ranked by the ticket text (repo names, file paths, service names).
  The user confirms or changes the list.
- Stop notifications: `herdr notification show "<KEY>: <what>" --body "<repo>: <text>" --sound request`.

### Repo sessions

- The coordinator runs `start.sh` and `open.sh` for each repo, as `/dev-flow-start` does. It writes each brief itself.
- The brief gets a `## Coordination` section (my call: the brief points to the files and does not copy them):
  - `Coordinator: <orchestrator_dir>/<KEY>`
  - "Your slice and the `Contracts` are in `<KEY>/PLAN.md`. Read it again each time the coordinator sends you a message."
  - "Wait for the coordinator's go. Then implement the slice, run the review steps of `/dev-flow-review` on your own work,
    and fix what they find."
  - The report rules (below).
  Thus a contract change needs no brief change, and a restarted session reads the current state.
- `open.sh` gets a third mode, `coordinated`: the claude tab reads the brief and waits for the coordinator. It does not wait for the user's go.

### Reports from a repo session

The repo session runs `/dev-flow-report TYPE TEXT` (my call: a new small skill, so that `allowed-tools` pre-approves the
script and the session does not stop at a permission prompt). The skill runs `scripts/report.sh <ticket folder> <repo> TYPE TEXT`:

1. It appends one line to `<KEY>/inbox.md`: time, repo, type, text. The file is the record. This is the only file that a repo session writes in the ticket folder, and it only appends.
2. It runs `prompt.sh <ticket folder> "/dev-flow-coordinate <KEY> inbox"`. The prompt only wakes the coordinator.
3. If the prompt fails (no agent, `blocked`), it runs `herdr notification show` so that the user sees it. The line stays in the inbox.

The coordinator reads the new lines of `inbox.md` each time it wakes, and keeps the last line number that it read in
`status.md`. Thus a lost prompt delays a report, but does not lose it.

The same rule applies from the coordinator to a repo session: the slice and `Contracts` are in `PLAN.md`, and the prompt only
says "read PLAN.md again". If that prompt fails, the coordinator tells the user and marks the repo `notify-failed` in `status.md`.

| TYPE | When |
|---|---|
| `ready` | The slice is implemented and self-reviewed. |
| `question` | An ambiguity that the session cannot decide. The session waits. |
| `contract` | The session changed a response shape or other `Contracts` item. Text: what changed. |
| `summary` | The PR summary file is written or written again. `/dev-flow-feedback` in a coordinated worktree writes the file and reports `summary` after each round. |

Stop 8 (my call): the coordinator shows the state of each repo and the summary files. The user decides when the reviews
are complete and gives the go. No report opens stop 8 by itself.

`prompt.sh` finds the coordinator pane by `cwd == <ticket folder>`, the same as for Hunk.

### Contract relay

On `contract`, the coordinator:
1. Updates `Contracts` in `PLAN.md`.
2. Sends `"<KEY> contract change from <repo>: <text>. Update your slice."` to each other repo session that uses the contract.
3. Tells the user in the coordinator session.

### Plan pane (my call)

At stop 4, the coordinator adds a `plan` tab to its own herdr workspace that runs `hx <KEY>/PLAN.md`.
The coordinator workspace is made at step 1 with the `claude` tab only.

### PR summary and draft PR (uses the slice 21 summary file)

- After `ready`, the repo session writes `${CLAUDE_PLUGIN_DATA}/<REPO_ID>/<slug>.pr.md`: a title line, then the body. It reports `summary`.
- At stop 8, the coordinator lists the summary files. The user edits them and gives the go.
- On the go, for each repo: `git push -u REMOTE BRANCH`, then the profile Host `Draft:` line with the title and the body file.
- New Host line `Draft:`. Default with no Host section: `gh pr create --draft --title TITLE --body-file FILE --base BASE`.
- `check-profile.sh` fails a `Draft:` line that does not contain `--draft`. This makes "draft only" a check, not only a rule in text.
- The coordinator reads each PR URL from the command output and writes it to `status.md`.

### Knowledge note

- New optional profile frontmatter key `knowledge:`, a folder (vault root for that profile). No key: no note.
- Path: `<knowledge>/<PROJECT>/<KEY>.md`, where `PROJECT` is the part of `KEY` before `-`.
- New optional Tracker line `Link:`, for example `https://<site>.atlassian.net/browse/KEY`. With no `Link:` line, the note has no ticket link.
- Content: frontmatter (`date`, `tags: [work/<context>, jira/<project-lower>/<number>]`, `tickets: [KEY]`), the ticket link,
  the PR links, the goal, the final `Contracts`, the slices, and `decisions.md`.
- If the file exists, append a dated `## dev-flow` section. Do not change other text.

## Slices

Order (user decision): first complete slice 21 of the current spine, both parts (the PR summary file, and the fix-or-draft question with `<slug>.review.md`). Then move the completed spine to `docs/plans/2026-setup-spine.md`, and start a new `PLAN.md` for this project.
Slice 7 uses the PR summary file from slice 21. It adds only the draft PR.

1. Ticket folder and coordinator workspace: `orchestrator_dir`, `dev-flow-coordinate` start, restart from `status.md`.
2. Repo proposal and the questions stop: `decisions.md`.
3. Repo sessions: worktrees, briefs with `## Coordination`, `open.sh coordinated`.
4. Cross-repo plan with the `plan` tab, and the go stop.
5. Dispatch and reports: `/dev-flow-report`, `report.sh`, `inbox.md`, notifications, `status.md`.
6. Contract relay.
7. Draft PRs from the slice 21 summary files: Host `Draft:`, `check-profile.sh` draft check.
8. Knowledge note: `knowledge:`, Tracker `Link:`.

## Unverified

- That a herdr prompt to a Claude session that is `working` queues and does not get lost. Herdr rejects a `blocked` agent.
- That `prompt.sh` from inside a repo session (Bash tool) can reach herdr. Hunk could, from a pane.
- That `gh pr create --draft` output gives the URL as the last line.

## Left to the builder

- The exact text of the skill steps (STE, imperative).
- The ranking rule for the repo proposal.
- Tests in `scripts/test.sh` for the new scripts and the `Draft:` check.

## Related investigation

`2026-12-14-context-store-investigation.md`: tagged preferences, a SQLite ticket index, and memories. It runs as spike slices after this project starts. Its result can change where the coordinator gets preferences and how it finds earlier ticket notes.
