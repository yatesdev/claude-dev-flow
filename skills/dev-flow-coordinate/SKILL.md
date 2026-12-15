---
name: dev-flow-coordinate
description: >-
  Coordinate one ticket across more than one repo from a ticket folder (with PLAN.md, in one git repo for all tickets), in its own herdr workspace.
  Use for "/dev-flow-coordinate API-1998", "coordinate API-1998", or "fetch API-1998 across repos".
allowed-tools: Bash(sh ${CLAUDE_PLUGIN_ROOT}/scripts/*)
---

# Coordinate a ticket

Do the steps in sequence. Never push, and never open a PR in this skill.

1. **Key.** `KEY` is the first argument. If there is no key, ask for it.
2. **Context.** `sh ${CLAUDE_PLUGIN_ROOT}/scripts/ctx.sh 'mux=${user_config.mux}' 'profiles=${user_config.profiles_dir}' key=KEY`.
   Do not remove the single quotation marks. If it gives an error, show the error. Stop.
   It selects the profile whose Tracker `Key pattern:` matches `KEY`. Keep `PROFILE`, `PROFILE_FILE`, and `TICKETS`.
   If `MUX` is not `herdr` or `MUX_OK` is not `1`, tell the user that the coordinator needs herdr. Stop.
3. **Folder.** If `TICKETS` is not empty: `sh ${CLAUDE_PLUGIN_ROOT}/scripts/coordinate.sh KEY "$TICKETS"`.
   Else: `sh ${CLAUDE_PLUGIN_ROOT}/scripts/coordinate.sh KEY '${user_config.orchestrator_dir}'`. Keep `DIR` and `CREATED`.
   If it gives an error, show the error. Stop.
4. **Hand-off.** If `pwd -P` is not `DIR`, this session is not the coordinator:
   `sh ${CLAUDE_PLUGIN_ROOT}/scripts/mux-herdr.sh workspace "$DIR" KEY "claude --name KEY '/dev-flow-coordinate KEY'"`.
   Keep the workspace ID `W`. Tell the user: "The coordinator for KEY runs in herdr workspace W (`DIR`)." Stop.
   Do not do the next steps in this session.
5. **Coordinator.** This session is the coordinator. Read `DIR/PLAN.md`. It holds the full state of the ticket.
   - If the second argument is `inbox`, a repo session reported. Do step 13. Stop.
   - A `# Repos` line with `[planned]` and no `WT`: its session did not start. Do step 10 for those repos only, with the `BRANCH` of that line.
   - Else, if all `# Repos` lines are `[planned]` and `# Slices` is empty: do step 11.
   - Else, if all `# Repos` lines are `[planned]`: the plan waits for the user (stop 11). Tell the user. Stop.
   - Else, if `# Repos` has lines, give the `# Repos` lines and the `# Handoff` text in a maximum of 6 lines. Stop.
6. **Ticket.** Read `KEY` with the Tracker `Read:` command of `PROFILE_FILE`. Keep the summary, description, acceptance
   criteria, and related keys. Write `# Goal` in `DIR/PLAN.md`: `KEY: summary`, then the goal in one line.
7. **Repos.** `sh ${CLAUDE_PLUGIN_ROOT}/scripts/repos.sh "$PROFILE_FILE" "$(dirname "$DIR")"`. It lists the git repos under the profile `paths`.
   - No output: ask the user for the repo paths in step 8.
   - Else: select a maximum of 5 repos that the ticket text agrees with (repo names, services, file paths).
   - For each repo: `cd REPO && sh ${CLAUDE_PLUGIN_ROOT}/scripts/ctx.sh 'profiles=${user_config.profiles_dir}'`. Keep its `PROFILE_FILE`.
     `BRANCH` = the Branch format of that profile, with `KEY`.
8. **Stop: questions and repos.** In one message, give:
   - The proposed repos, each with its path, its profile, and `BRANCH`.
   - A maximum of 5 questions: ambiguous acceptance criteria, and high-level implementation choices.

   Wait for the answers. The user confirms, removes, or adds repos, and can change a branch name.
   Never start a session in a repo that the user did not confirm.
9. **Record.** For each repo that the user added, find its `PROFILE_FILE` and `BRANCH` as in step 7.
   In `DIR/PLAN.md`, write each question and its answer under `# Decisions`.
   Write one line for each confirmed repo under `# Repos`: `- [planned] REPO | BRANCH | | |`. Step 10 and a restart use this `BRANCH`.
   `git -C "$DIR" add PLAN.md && git -C "$DIR" commit -m "KEY: decisions and repos" -- .`
10. **Repo sessions.** First `sh ${CLAUDE_PLUGIN_ROOT}/scripts/install-hunk.sh`. Tell the user each `INSTALLED=` and `NOTE=` line.
    Then, for each confirmed repo `REPO` with its `BRANCH`. Do not ask questions in this step:
    - `cd REPO && sh ${CLAUDE_PLUGIN_ROOT}/scripts/ctx.sh 'mux=${user_config.mux}' 'tabs=${user_config.tabs}' 'profiles=${user_config.profiles_dir}' "data=${CLAUDE_PLUGIN_DATA}"`.
      Run `cd` and `ctx.sh` in the same Bash call. Keep `ROOT`, `REMOTE`, `PROFILE_FILE`, `MUX`, `TABS`, and `BRIEFS`.
      If `ROOT` is not `REPO`, write `- [question] REPO | BRANCH | | | ROOT is ROOT` in `# Repos`, tell the user, and go to the next repo.
    - `git -C "$ROOT" fetch --quiet "$REMOTE"`. `BASE` = the Base of that profile. Do not ask for a different base.
    - `LABEL` = the Label rule of that profile on `BRANCH`.
    - `sh ${CLAUDE_PLUGIN_ROOT}/scripts/start.sh "$ROOT" BRANCH "$BASE" "$BRIEFS"`. Keep `WT`, `BRIEF`, `SID`, `SESSION_FLAG`, `MB`.
      If it gives an error, write `- [question] REPO | BRANCH | | | <error>` in `# Repos`, tell the user, and go to the next repo.
    - Write `$BRIEF` with the brief template of step 6 in `${CLAUDE_PLUGIN_ROOT}/skills/dev-flow-start/SKILL.md`
      (read that file only for the template), with the ticket from step 6 and the decisions from step 9.
      At the end of the brief, add:
    ```markdown
    ## Coordination
    Coordinator: DIR
    Your slice and the Contracts are in DIR/PLAN.md. Read it again each time the coordinator sends you a message.
    Wait for the coordinator's go. Then do your slice, review your own changes with `/code-review`, and fix what it finds.
    Report with `/dev-flow-report`:
    - `ready` when your slice is done and reviewed.
    - `question` for an ambiguity that you cannot decide. Then wait for the answer.
    - `contract` each time that you change an item of `Contracts`, with its new shape.
    ```
    - `sh ${CLAUDE_PLUGIN_ROOT}/scripts/open.sh "$MUX" coordinated "$ROOT" "$WT" "$LABEL" "$MB" "$SESSION_FLAG" "$SID" "$BRIEF" 'TABS'`.
      It does not take the focus. Keep `W`. Add the line `Workspace: W` to `$BRIEF`.
    - Change the repo line in `# Repos` to `- [planned] REPO | BRANCH | WT | BRIEF |`.

    Then `git -C "$DIR" commit -m "KEY: repo sessions" -- PLAN.md`.
11. **Stop: plan.** Write the plan in `DIR/PLAN.md`. Do not commit it yet, so that the user sees it as a diff.
    - `# Contracts`: each interface that more than one repo uses, with its exact shape. For example a response field,
      its name, type, and when it is present. One bullet for each contract.
    - `# Slices`: one slice for each repo in `# Repos`, in the same order:
      `N. [ ] REPO: <what this repo does, in one line>`, then indented lines with the files, the contracts that it
      produces or uses, and its done condition (one test that fails if it breaks).
    - `sh ${CLAUDE_PLUGIN_ROOT}/scripts/mux-herdr.sh split "$DIR" "hunk diff --watch -- PLAN.md"`. It opens Hunk to the right of this session.
      If it gives an error, tell the user to run `hunk diff --watch -- PLAN.md` in `DIR`.
    - Tell the user, in a maximum of 4 lines: the plan is ready in Hunk. Comment in Hunk and push `alt+c`, or give the go here.
      Stop. Comments come back as `/dev-flow-feedback`, which changes `PLAN.md`. Then stop again.
12. **Go.** Do this step only when the user gives the go for the plan.
    - `git -C "$DIR" add PLAN.md && git -C "$DIR" commit -m "KEY: plan" -- PLAN.md`
    - For each `# Repos` line with a `WT`:
      `sh ${CLAUDE_PLUGIN_ROOT}/scripts/prompt.sh "$WT" "KEY: go. Read DIR/PLAN.md and do slice N (REPO)."`.
      If it succeeds, set the line to `[working]`. If it fails, set the line to `[question]` and add the error after the last `|`.
    - `git -C "$DIR" commit -m "KEY: dispatch" -- PLAN.md`
    - Report in a maximum of 4 lines: each repo and its state. Tell the user about each `[question]` line. Stop.
13. **Inbox.** `N` = the number in the `Inbox read:` line of `DIR/PLAN.md`. Read the lines of `DIR/inbox.md` after line `N`.
    Each line is `<time> REPO TYPE TEXT`. `WT` of a repo is in its `# Repos` line. For each line, in order:
    - `ready`: set the repo line to `[review]`. Tell the user to run `/dev-flow-review` in the workspace of that repo.
    - `question`: set the repo line to `[question]`, with `TEXT` after the last `|`. Ask the user the question.
      When the user answers: `sh ${CLAUDE_PLUGIN_ROOT}/scripts/prompt.sh "$WT" "KEY: answer: <answer>"`,
      set the line to `[working]`, and add the question and the answer to `# Decisions`.
    - `contract`: change `# Contracts` as `TEXT` says. For each other repo line with a `WT` and the state `[working]` or `[review]`:
      `sh ${CLAUDE_PLUGIN_ROOT}/scripts/prompt.sh "$WT" "KEY: contract changed by REPO: TEXT. Read DIR/PLAN.md again."`.
      If it fails, set that line to `[question]` with the error. Tell the user what changed and which repos got it.
    - `summary`: tell the user that the PR summary of that repo is ready (`<brief>.pr.md`, next to its brief).

    For `ready` and `question`, also run `sh ${CLAUDE_PLUGIN_ROOT}/scripts/mux-herdr.sh notify "KEY: TYPE" "REPO: TEXT"`.
    Then set the `Inbox read:` line to the number of lines in `inbox.md`.
    `git -C "$DIR" add PLAN.md inbox.md && git -C "$DIR" commit -m "KEY: inbox" -- PLAN.md inbox.md`. Stop.
