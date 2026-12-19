# devboard: a Jira board TUI that starts dev-flow work

## Intent

The user wants a Jira board that is not tied to Claude. Today the board is `/jira-board`, a Claude Code mod pane in the
`jira-incremental` plugin. It runs only inside a Claude session. The user did not use `tsk`, because it is a second list
that the user must fill by hand. The new board reads Jira only and shows the local dev-flow state of each ticket.
From the board, the user starts the dev-flow sessions, reads the ticket and its `PLAN.md`, and edits the plan.

## Goals

- A Rust TUI, `devboard`, that runs in its own terminal pane with no Claude session.
- Jira is the only source of tickets. The user never types a ticket into the board.
- Three stages from Jira, with the same names as `jira-status.py`:
  - `In Progress`: assigned to the user.
  - `Review: mine`: status `Review and Test`, assigned to the user. All of them, also with no PR feedback (`hidden` is 0).
  - `Review: reviewer`: status `Review and Test`, the user is in `Reviewers`, and the ticket is not assigned to the user.
- Each card shows the open and merged PRs of the ticket from GitHub, with the feedback count, and the local state:
  worktree, ticket folder, and the coordinator state.
- A ticket view with three tabs: `Ticket` (the Jira description as Markdown), `Comments` (the Jira comments, oldest first), and `Plan` (the `PLAN.md` of the ticket folder).
- Actions:
  - On the user's own ticket, "Start work" and "Resume" always run `/dev-flow-coordinate KEY`, also for one repo.
  - On a `reviewer` ticket, "Review" runs `/dev-flow-pr-review URL` for each open PR.
  - `e` opens `PLAN.md` in `$EDITOR`. When the editor closes and the file changed, the board sends one prompt to the coordinator.
  - `h` opens `PLAN.md` in Hunk (comments, then `alt+c`, as today).
  - `c` focuses the coordinator session. `o` opens the ticket in the browser.
- A text mode with parsable output (`devboard --json`, `devboard act`), so that the Claude mod `/jira-board` can keep its pane and use devboard as its data source.
- When a coordinated ticket needs the user, the card shows a marker.
- The board sends a herdr notification only for events that nothing else reports (see Notifications). The coordinator keeps its step 13 notifications.

## Non-goals

- No `QA` and no `Ready for Release` stage. They can come later as config.
- No answer to a coordinator question in the board. The user answers in the coordinator session.
- No Jira writes: no transitions, no comments, no field edits.
- No board for tickets of other people, and no sprint view.
- No tmux or zellij support in the first version. herdr only, the same as the coordinator.

## Anti-goals (failure, also if the code works)

- The board needs a running Claude session to show tickets.
- The user must type or copy a ticket into the board.
- The board writes the content of `PLAN.md` itself. Exceptions: `coordinate.sh` makes the template, and the user's `$EDITOR` edit is copied back.
- The board shows stale data with no sign that it is stale.

## Constraints

- The Jira field and status names, the GitHub org, and the paths come from a config file, not from code. The site and email come from `acli`.
  Current values: site `tradeswell.atlassian.net`, `Reviewers` = `customfield_10029`, GitHub org `Tradeswell`.
- Ticket key match on a PR: the key in the PR title or the head branch, case ignored, not followed by a digit.
  GitHub search also matches PR bodies, so filter on title and branch (`match_prs` in `jira-status.py`).
- A GitHub search query accepts a maximum of 5 boolean operators. Put a maximum of 6 keys in one `OR` query, and send all
  chunks in one GraphQL call with aliases.
- The coordinator contract (`PLAN.md` in `claude-dev-flow`) says "Only the coordinator writes it". That rule changes (see Changes to dev-flow).
- The dev-flow scripts are at fixed paths: `${XDG_DATA_HOME:-~/.local/share}/claude-dev-flow/bin/` (`prompt.sh`, `mux-herdr.sh`, `hunk.sh`).
  The board calls them, so it does not repeat the herdr logic.
- macOS and Linux.

## Approaches

| # | Approach | Trade-off | Result |
|---|---|---|---|
| 1 | Rust, with `acli` and `gh` as commands | Uses the current logins. No token to store. About 0.4 s slower for each load (measured). | **Chosen by the user**, behind a swap layer |
| 2 | Rust, with direct HTTP to the Jira REST API and GitHub GraphQL | Needs a Jira API token and a second auth path. Saves about 0.4 s for each load. | Not chosen. Possible later through the swap layer |
| 3 | A Rust shell over `jira-status.py` and `jira-act.py` | Fastest to build, but the scripts are in a Claude plugin cache, so the board stays tied to Claude. | Rejected |

## Decisions

| Item | Decision | Source |
|---|---|---|
| Form | Standalone Rust TUI, not a Claude mod | User |
| Source of tickets | Jira only | User |
| Tickets shown | Assigned to the user, and reviews | User |
| Orchestration model | The board dispatches. Claude works. (Model A) | User |
| Start work | Always `/dev-flow-coordinate`, also for one repo | User |
| Needs-you signal | Marker on the card, and a herdr notification (A and C) | User |
| Notifications | The coordinator keeps `ready` and `question` (step 13). The board notifies only on `● waiting`, a new review request, and new PR feedback | User (Claude's recommendation) |
| Coordinator wait state | `herdr agent list`: a `claude` pane with `cwd` = the ticket folder and `agent_status` `idle` is `● waiting`. Covers stops 8 and 11, which write no file state | Claude's call (builder check) |
| Tickets root | `config.toml` `paths.tickets`. It must agree with the profile `tickets:` line. The board shows an error if `<root>/.git` is missing | Claude's call (builder check) |
| Plan view | Ticket and `PLAN.md` in the TUI. Edits in `$EDITOR` or Hunk | User |
| `$EDITOR` edit | The board prompts the coordinator after a change | User |
| Data access | `acli` and `gh` as commands (approach 1), behind two traits so that HTTP can replace them later | User |
| Hunk on `h` | The full plan as new lines (a diff from the empty tree), so that every line takes a comment at all stages (A) | User |
| Reviews | Keep `/dev-flow-pr-review`, not the coordinator | Claude's call: a review has no ticket of the user's to coordinate |
| Repo | New public repo `~/development/personal/devboard`. Name is a placeholder | Claude's call |
| Crates | `ratatui` + `crossterm`, `serde`/`serde_json`, `toml`. No HTTP crate and no async runtime. Loads run on a thread | Claude's call |
| Refresh | Load at start, then each 5 minutes, and `r` for a refresh. Show the last cache at once, with its age | Claude's call |
| Local state refresh | Read the ticket folders and briefs each 5 seconds (file mtime). No file-watch crate | Claude's call |

## Design

### Data

Swap layer: two traits, each with one `acli`/`gh` implementation. The rest of the code sees only the trait and its plain structs.

```rust
trait Tracker { fn me(&self) -> Result<Me>; fn search(&self, jql: &str) -> Result<Vec<Issue>>; fn comments(&self, key: &str) -> Result<Vec<Comment>>; }   // AcliTracker
trait CodeHost { fn prs(&self, keys: &[String]) -> Result<(String, Vec<Pr>)>; }                    // GhCodeHost
```

`Issue` and `Pr` hold only the fields below, never the raw JSON of a tool. A later HTTP implementation adds a file and a
config switch, and changes no other code. No other implementation is built now.

1. **Jira.** `acli jira workitem search --jql <JQL> --fields key,summary,status,assignee,description --paginate --json`, with this JQL:

   ```
   (status = "In Progress" AND assignee = currentUser())
   OR (status = "Review and Test" AND (assignee = currentUser() OR Reviewers = currentUser()))
   ORDER BY key
   ```

   The `Reviewers` name and the status names come from the config. The user's email and site come from `acli jira auth status`
   (the `Email:` and `Site:` lines, no API call), as `my_login` in `jira-status.py` does. Field paths, as `jira-status.py` reads them:
   `key`, `fields.summary`, `fields.status.name`, `fields.assignee.emailAddress`, `fields.assignee.displayName`, `fields.description` (ADF).
2. **GitHub.** One `gh api graphql` call, as `github_prs` in `jira-status.py` does now: `viewer {login}`, then one aliased `search`
   for each chunk of 6 keys, with `title headRefName number url state repository {name}`, the last 50 reviews, and the last 50 comments.
   Feedback: count reviews and comments from human users other than the viewer. Ignore approvals and bots.
3. **Local.**
   - Brief: find the user's own brief in `$BRIEFS/*/*.md` by the key in the file name (not `review-`, not `.pr.md`, not `.review.md`).
     The `Worktree:` line gives the worktree.
   - Ticket folder: `<tickets root>/<KEY>/`. The tickets root comes from the config (Incremental: `~/development/incremental/tickets`).
   - Coordinator state: the `# Repos` lines of `PLAN.md` (`- [state] repo | branch | WT | brief | last`) and the lines of
     `inbox.md` after the `Inbox read: N` number.
4. **Comments.** Loaded when the user opens the `Comments` tab, not in the board load: `acli jira workitem view KEY --fields comment --json`
   (measured 0.48 s). Fields: `fields.comment.comments[]` with `author.displayName`, `created`, and `body` (ADF, the same converter as the description).
   Do not use `acli jira workitem comment list`: its `body` is plain text that loses links, and it has no date (checked on UI-2245).
   Comments stay in memory for each key until `r`. `Tracker` gets `fn comments(&self, key: &str) -> Result<Vec<Comment>>`.
5. **Cache.** The last good Jira and GitHub result goes to `${XDG_CACHE_HOME:-~/.cache}/devboard/board.json`, with the load time.

### Coordinator state on a card

| Card marker | Rule |
|---|---|
| none | No ticket folder |
| `● waiting` | The coordinator pane is `idle` (herdr), and `# Repos` has no line or only `planned` lines (stops 8 and 11). Checked first. While repo sessions work, the coordinator is also `idle`, so `idle` alone does not mean "needs you" |
| `planning` | `PLAN.md` exists, `# Repos` has no line or only `planned` lines, and the coordinator is not `idle` |
| `● question` | A `# Repos` line is `question`, or `inbox.md` has an unread `question` line |
| `● review` | A `# Repos` line is `review`, or `inbox.md` has an unread `ready` line |
| `working` | Any line is `working` |
| `pr` | All lines are `pr` (the skill does not write `done`) |

`●` means "needs you". The board reads `herdr agent list` at each local refresh (5 s).

### Notifications

| Event | Sent by | Detail |
|---|---|---|
| A repo session reports `ready` or `question` | The coordinator (step 13) | The board sends none, so no event gives two |
| A card goes into `● waiting` (stop 8 or 11) | The board | `KEY: waiting`, `coordinator waits for you` |
| A new ticket in `Review: reviewer` | The board | `KEY: review request`, the summary |
| The feedback count of a PR on a `Review: mine` or `In Progress` ticket goes up | The board | `KEY: feedback`, `repo#n: +N` |

- Command: `mux-herdr.sh notify "<title>" "<detail>"`.
- The board compares each load with the one before, in memory. The first load after a start only records the state, so a restart sends no old events.
- Limit: these come only while the board runs. Text mode (`--json`, `act`) sends none.

### Screens

Board: one column for each stage. A card has the key, the summary, the PRs (`api#123 ✎2`), and the marker.
A status line shows the load age, a load error, and `r refresh`.

Ticket view (`Enter` on a card):

```
┌ API-1998  Add retry to export job ─────────── In Progress ┐
│ [Ticket]  [Comments 3]  [Plan]            ● question (api) │
│ ...Markdown of the selected tab...                         │
├────────────────────────────────────────────────────────────┤
│ s start/resume  e edit  h hunk  c coordinator  o jira  q   │
└────────────────────────────────────────────────────────────┘
```

Markdown: headings, lists, code, and bold as styles. No full Markdown renderer.

### Actions

| Key | Action | Command |
|---|---|---|
| `s` | Start or resume (own ticket) | Coordinator pane exists: `mux-herdr.sh agent <ticket folder>`. Else: `coordinate.sh KEY <tickets root>` (prints `DIR=`), then `mux-herdr.sh workspace DIR KEY "claude --name KEY '/dev-flow:dev-flow-coordinate KEY'"`. The session starts in `DIR`, so step 4 does no second hand-off |
| `v` | Review (reviewer ticket) | For each open PR with a local clone: `mux-herdr.sh workspace <root> review-<repo>-<n> "claude --name ... '/dev-flow:dev-flow-pr-review URL root=<root>'"`, as `jira-act.py` does today. Known defect: `pr-review` opens its own workspace, so the launcher workspace stays. Fix later in dev-flow |
| `e` | Edit plan | Copy `PLAN.md` to a temp file and keep its hash. Suspend the TUI, run `$EDITOR` on the copy, restore. No change: delete the copy. `PLAN.md` changed while the editor was open: do not copy back, keep the temp file, and show its path. Else copy back, then `prompt.sh <ticket folder> "/dev-flow-coordinate KEY plan-edited"`. A failed prompt shows the error on the status line |
| `h` | Hunk | `mux-herdr.sh split <ticket folder> "hunk diff 4b825dc642cb6eb9a060e54bf8d69288fbee4904 --watch -- PLAN.md"` (the empty tree, so the full plan shows as new lines). Unverified: that `hunk diff` accepts a tree ID. Fallback: `hunk diff /dev/null PLAN.md` (two files) |
| `c` | Coordinator | `mux-herdr.sh agent <ticket folder>` |
| `o` | Jira | `open` (macOS) or `xdg-open` |

`coordinate.sh` is not in `~/.local/share/claude-dev-flow/bin/` today. dev-flow change 3 adds it.

### Config

`${XDG_CONFIG_HOME:-~/.config}/devboard/config.toml`:

```toml
[jira]
reviewers_field = "Reviewers"
in_progress = "In Progress"
review = "Review and Test"

[github]
org = "Tradeswell"

[paths]
repos = "~/development/incremental"
tickets = "~/development/incremental/tickets"
```

### Text mode

The TUI and the text mode use the same load code. The output is a contract with the `/jira-board` mod.

| Command | Output |
|---|---|
| `devboard --json` | Loads Jira, GitHub, and local state, writes the cache, and prints one JSON `Board` |
| `devboard --json --cached` | Prints the cache at once, with no network call. Exit 3 if there is no cache |
| `devboard comments KEY` | Prints the comments of KEY as JSON: `[{author, created, body}]`, `body` in Markdown |
| `devboard act KEY` | Lists the actions of KEY from the cache, as JSON |
| `devboard act KEY ID [--repo NAME] [--dry-run]` | Runs the action, the same as the TUI key. `--dry-run` prints the commands |

- `Board` is the type in `jira-incremental/types/index.d.ts` (`stages`, `tickets`, `hidden`, `reposDir`, `repos`), with the
  same field names. devboard adds only optional fields on `Ticket`: `ticketDir` (string or null) and `marker`
  (the card marker or null). The mod ignores fields that it does not know.
- `actions` uses the same `kind` values (`link`, `command`, `commands`, `prompt`, `pick`, `note`). `Start work` is a
  `command` with `/dev-flow:dev-flow-coordinate`, not `dev-flow-start`.
- Errors go to stderr, one line. Exit 1 on a load error.
- The mod changes two `process.run` lines: `jira-status.py --json` becomes `devboard --json`, and `jira-act.py KEY ID`
  becomes `devboard act KEY ID`. That change is in the `jira-incremental` repo, after devboard ships.
- Tests: a fixture `Board` JSON, checked against the field names of `types/index.d.ts`.

## Changes to dev-flow

1. `PLAN.md` contract (root `PLAN.md`, the coordinator design, and `skills/dev-flow-coordinate/SKILL.md`): "the coordinator
   and the user write `PLAN.md`".
2. `/dev-flow-coordinate KEY plan-edited`: read `PLAN.md` again, give the user the changes in a short list, and act on a changed
   slice or contract. Before the go (stop 11), do not commit, and do not treat the edit as the go. After the go, commit `PLAN.md`.
3. `install-hunk.sh` also copies `coordinate.sh` to `~/.local/share/claude-dev-flow/bin/`.
4. The `/jira-board` mod and `jira-act.py` stay until devboard replaces them. Removal is a later decision of the user.

## Risks

- Load time, measured 2026-12-18 (3 runs each): `serverInfo` with no auth 0.12 to 0.16 s. `acli jira auth status` (no API call)
  0.39 to 0.42 s, which is the fixed `acli` start cost. `acli` search of the board JQL 0.62 to 0.96 s (6 tickets), and of the
  old full JQL 0.82 s (9 tickets). The 1.5 to 17 s in `jira-config.md` did not occur. Thus direct HTTP saves about 0.4 s
  for each load. Speed is not a reason for approach 2. The cache and the background load keep the board usable in both cases.
- `acli jira workitem search --fields key` (with no other field) gives `null` entries. Always ask for `key` with at least one other field.
- `acli` output can change with an `acli` update. The `AcliTracker` parse is the only place to fix, and a fixture test covers it.

## Left to the builder

- Module layout, error types, and the key map details other than the keys above.
- The exact Markdown styles.
- Tests: the PR key match, the coordinator state rules, and the `PLAN.md` parse. Port the `jira-status.py --selftest` cases.
