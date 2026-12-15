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
   If `# Repos` has lines, give the `# Repos` lines and the `# Handoff` text in a maximum of 6 lines. Stop.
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
9. **Record.** In `DIR/PLAN.md`, write each question and its answer under `# Decisions`.
   Write one line for each confirmed repo under `# Repos`: `- [planned] REPO | | |`.
   `git -C "$DIR" add PLAN.md && git -C "$DIR" commit -m "KEY: decisions and repos" -- .`
10. **Repo sessions.** For each confirmed repo, in that repo (`cd REPO`), read `${CLAUDE_PLUGIN_ROOT}/skills/dev-flow-start/SKILL.md`.
    Do its steps 1, 4, 5, 6, and 7. Do not do step 2 (use the ticket from step 6) or step 3 (use the confirmed `BRANCH`).
    At the end of the brief, add:
    ```markdown
    ## Coordination
    Coordinator: DIR
    Your slice and the Contracts are in DIR/PLAN.md. Read it again each time the coordinator sends you a message.
    Wait for the coordinator's go. Then do your slice.
    ```
    Change the repo line in `# Repos` to `- [planned] REPO | WT | BRIEF |`.
    Then `git -C "$DIR" commit -m "KEY: repo sessions" -- PLAN.md`.
11. **Report** in a maximum of 6 lines: each repo with its workspace and branch. The next step is the plan. Stop.
