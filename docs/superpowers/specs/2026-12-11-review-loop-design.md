# Review loop for one ticket session (project A)

## Intent

The user starts each review step by hand. In a ticket session, after the work, the user tells Claude to:

1. Run `ponytail-review` and `/code-review`.
2. Put the findings into hunk.
3. Read the user's hunk comments and do them.
4. Write the PR summary.

This project makes one command do these steps. The only manual signal is one key in hunk when the user completes the hunk comments.

This is project A. Project B (a cross-repo orchestrator) comes later and uses the same transport (the mux `prompt` verb) to send messages to sessions.

## Goals

- One command, `/dev-flow-review`, runs the review loop in the current worktree.
- The model can start `/dev-flow-review` when it thinks that the work is complete. After it starts, the steps are fixed.
- In hunk, `alt+c` ("Review complete") opens a confirmation dialog, then sends the user's comments to the Claude session.
- The PR summary goes to a file next to the brief.
- The same loop works for the user's own work and for the PR of another person.

## Non-goals

- No cross-repo orchestration (project B).
- No tmux or zellij `prompt` verb in the first version. Only herdr.
- No pending GitHub review comments through the API. Possible later.
- No detection of API response shape changes (project B).

## Anti-goals (failure, also if the code works)

- Claude opens a PR, a draft PR, submits a review, or posts a comment that other persons can see. All public actions stay with the user.
- A hunk key sends an incomplete review by accident.
- The trigger between the steps needs the model to decide or to poll. The transport must work with no LLM.

## Decisions

| Item | Decision | Source |
|---|---|---|
| Skill names | `dev-flow-pr-review` = the current `dev-flow-review` (PR setup). `dev-flow-review` = the new shared loop. | User |
| Loop trigger | A command. The model can call it. | User |
| Hand-off signal | Hunk extension key `alt+c`, command id `complete`, title "Review complete", with `ctx.dialogs.confirm`. | User |
| Transport | Approach 1: a new mux adapter verb `prompt`. herdr: `herdr agent prompt`. | User |
| PR summary | A file next to the brief. | User |
| Response shape changes (B) | The producer session reports its own changes (method 2). | User |

## Approaches considered for the transport

1. **Mux `prompt` verb (chosen).** The extension runs `prompt.sh`. It finds the Claude pane and sends `/dev-flow-feedback`. It works on an idle session, also after a restart or `--resume`. Project B uses it again. Cost: each mux adapter needs a `prompt` verb.
2. **Signal file and Monitor.** The extension writes a file. The session waits with a background `Monitor`. No mux change. Cost: the Monitor stops when the session restarts. B gets nothing from it.
3. **herdr key (rejected by the user).** A `[[keys.command]]` in herdr `config.toml`. No code, but the user did not like it.

## Design

### Skills

- `skills/dev-flow-pr-review/SKILL.md`: the current `dev-flow-review`, with a new name and description. Step 5 (brief) stays. The last line of the brief tells the new session to run `/dev-flow-review`, not the inline `STEPS`.
- `skills/dev-flow-review/SKILL.md` (new). It runs in the current worktree and reads its brief:
  1. Context: `ctx.sh`. Find `BRIEF` and `MB` for the worktree.
  2. Run the profile `Review` steps. With no `Review` section: `ponytail-review` (if installed) on `git diff MB...HEAD`, and `/code-review medium` with no `--comment` and no `--fix`.
  3. Put each finding into hunk: `comments-hunk.sh add FILE LINE SUMMARY RATIONALE`. Findings with no line go in the session report only.
  4. Tell the user: "Comment in hunk. Push alt+c when you complete the review." Stop.
- Start trigger (my call): the `dev-flow-review` description says "use when the work on the ticket is complete". The start brief gets one line: "When the work is complete, run `/dev-flow-review`." A review session waits for the user's go, as now, then runs `/dev-flow-review`.
- `skills/dev-flow-feedback/SKILL.md`: after the replies, if the brief is a start brief (not `review-`), write or replace the PR summary file. A review brief gets no PR summary.

### Scripts

- `scripts/comments-hunk.sh`: new verb `add FILE LINE SUMMARY [RATIONALE]`:
  `hunk session comment add --repo . --file FILE --new-line LINE --summary SUMMARY [--rationale R] --author claude`.
  Source: `hunk session --help` (hunk 0.25.0).
- `scripts/mux-herdr.sh`: new verb `prompt SID TEXT`. It finds the pane where
  `.result.agents[] | select(.agent_session.value == SID) | .pane_id`, then runs `herdr agent prompt PANE TEXT`.
  Source: a real `herdr agent list` output (fields `agent_session.value`, `pane_id`, `cwd`).
  No match: exit 1 with "no Claude session SID in herdr".
- `scripts/prompt.sh WT TEXT` (my call): it needs no plugin data and no `userConfig`, because hunk starts it outside Claude.
  It uses the first adapter whose `check` passes (hunk runs in the mux pane, so it has `HERDR_ENV` or `TMUX`), then runs `mux-NAME.sh prompt WT TEXT`.
- herdr `prompt WT TEXT` (my call): the pane is `.result.agents[] | select(.agent == "claude" and .cwd == WT) | .pane_id`.
  A match on `cwd`, not on `Session:`, also works after `/clear` or a session change. No match or more than one: exit 1 with the reason.
- Other adapters: `prompt` exits 1 with "not supported".
- Copy (my call): step 1 of `dev-flow-start` and `dev-flow-pr-review` runs `scripts/install-hunk.sh`. It copies `devflow.ts`, `prompt.sh`, and the `mux-*.sh` files only if they differ (`cmp`). Thus the copies agree with the plugin version after each update.

### Hunk extension

- File: `hunk/devflow.ts` in the plugin. Setup copies it to `${XDG_CONFIG_HOME:-~/.config}/hunk/extensions/devflow.ts`.
- `hunk.registerCommand({ id: "complete", title: "Review complete", key: "alt+c" }, handler)`.
- The handler:
  1. `ctx.review.snapshot()`. Null: notify "Review reloaded. Try again."
  2. Open notes: `source === "user"`, no `parentId`, and no note has `parentId` equal to its id. None: notify, stop.
  3. `ctx.dialogs.confirm`: "Send N comments to Claude?". No: stop.
  4. `Bun.spawn(["sh", PROMPT_SH, ctx.cwd, "/dev-flow-feedback"])`. Non-zero exit: notify stderr.
- Open notes for the count and for feedback: your own top-level notes, plus Claude findings with a `fix` reply. Claude findings with no `fix` reply are not done.

### Fix queue pane (user decision)

- `hunk.registerPane` (right side): one row for each Claude finding, with `[x]` or `[ ]`, the file, the line, and the summary.
- The mark is a hunk reply with the summary `fix`, so hunk saves it and it stays after a restart.
  The pane draws from `ctx.review.snapshot()`. It keeps no state of its own that must persist.
- Command `toggleFix` (key `alt+f`): toggles the mark on the selected row. On: `hunk session comment add --reply-to ID --summary fix`. Off: `hunk session comment rm ID`, through `Bun.spawn`.
- Enter on a row: go to the finding with the pane navigation actions.
- Copy the `review-triage` example pattern: pane, commands, and module state with `useSyncExternalStore`.
- Unverified: how a pane row selection gets to a command handler. The `review-triage` example shows it. Read it before slice 3.

### Another person's PR (`review-` worktree, user decision)

When `alt+c` sends the comments, `dev-flow-feedback` asks with AskUserQuestion:
- **Fix locally (follow-up branch).** Make branch `<HEAD_REF>-fixes` from the review branch in the same worktree. Commit the fixes there. Do not push.
- **Draft GitHub review comments.** Write each comment (file, line, text) to `<slug>.review.md` next to the brief. You post them yourself.
- **Choose for each comment.** Ask the same question for each comment.

Both results go into `<slug>.review.md`, so you have one file to read: the drafts, and the list of local fix commits.
Pending GitHub review comments (`gh api`) are a later step. Claude never submits a review.

- `PROMPT_SH` is a fixed path in `${XDG_DATA_HOME:-~/.local/share}/claude-dev-flow/bin/prompt.sh`. Setup copies the scripts there, because the plugin cache path changes with each version. Do not read the path from `hunk.config`: a repo config can change it.
- Sources: `hunkdiff@0.25.0` `types.d.ts` (`registerCommand`, `ExtensionCommand.key`, `ExtensionReviewSnapshotNote`, `dialogs.confirm`), hunk `docs/keybindings.md` (no default `alt+` keys), `Bun.spawn` in the hunk bundle.

### User setup

- kitty: `macos_option_as_alt left`. Without it, Option+c types `ç` on macOS.

### PR summary file

- Path: `${CLAUDE_PLUGIN_DATA}/<REPO_ID>/<slug>.pr.md`, next to the brief.
- Content: title line, then the change summary, then the ticket key. The profile writing style applies.
- Replaced after each feedback round.

## Slices

Add these as slices 18 to 21 in `PLAN.md` (my call). The current spine goal stays.

1. `dev-flow-pr-review` rename, and `dev-flow-review` loop with findings into hunk (`comments-hunk.sh add`).
2. Hunk extension `alt+c`, `prompt.sh`, and the herdr `prompt` verb. Before slice 3, a `fix` reply typed with `R` marks a finding.
3. Fix queue pane and `alt+f`.
4. PR summary file (own work), and the fix-or-draft question with `<slug>.review.md` (another person's PR).

## Unverified

- That `alt+c` reaches hunk in kitty with `macos_option_as_alt left`.
- That `herdr agent prompt` with `/dev-flow-feedback` starts the skill (the text goes to the Claude input like typed text).
- That a hunk extension can find `prompt.sh` and run `sh` through `Bun.spawn` (the bundle has `Bun.spawn`, not tested).

## Left to the builder

- The exact text of the skill steps (STE, imperative).
- Tests in `scripts/test.sh` for `comments-hunk.sh add` and `prompt.sh` (with a fake `herdr`).
