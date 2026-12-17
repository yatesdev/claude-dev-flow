---
name: dev-flow-profile
description: >-
  Make a dev-flow profile for a group of repos: tracker, code host, branch format, and paths. Use for "/dev-flow-profile", "make a dev-flow profile", or "set up dev-flow for these repos".
allowed-tools: Bash(sh ${CLAUDE_PLUGIN_ROOT}/scripts/*)
---

# Make a profile

Do the steps in sequence. `EX` is `${CLAUDE_PLUGIN_ROOT}/examples/profiles`.

1. **Context.** `sh ${CLAUDE_PLUGIN_ROOT}/scripts/ctx.sh 'profiles=${user_config.profiles_dir}'`. If it gives an error, show the error. Stop.
   Keep `ROOT`, `PROFILE`, `PROFILES_DIR`. Give the profile that this repo uses at this time in one line.
2. **Questions.** Ask in one AskUserQuestion call:
   - Tracker: GitHub issues (`gh`), Jira (`acli`), GitLab issues (`glab`), or none.
   - Code host for the review skill: GitHub or GitLab.
   - Branch format: `<type>/<kebab-summary>`, `feature/KEY-camelCaseSummary`, or the user gives one.
   - Writing style: `none` or `ste`.
   Then ask for the profile name and the `paths` glob. Suggest the parent folder of `ROOT` with `/**`, and a name from that folder.
3. **Draft.** Start from the example that agrees with the tracker:
   GitHub or none: `${CLAUDE_PLUGIN_ROOT}/profiles/dev-personal.md`. Jira: `EX/dev-jira.md`. GitLab: `EX/dev-gitlab.md`.
   - Change `name`, `paths`, and `writing-style`. Keep `contract: 1`. Remove the example text below the title.
   - Change the Branch section to the branch format. Change the Label rule to agree with it.
   - Code host GitLab with a tracker that is not GitLab: copy the `## Host` section of `EX/dev-gitlab.md`.
   - Tracker none: keep the GitHub Tracker lines, but remove the `Create:`, `Body format:`, `Key:`, `Update:`, and `Search:` lines.
   - Jira: ask for the necessary fields on create (ID, values, defaults). With none, keep "Required on create: none".
4. **Write.** `FILE` = `PROFILES_DIR/<name>.md`. If `FILE` is there, ask before you replace it. Write the draft to `FILE`.
5. **Check.** `sh ${CLAUDE_PLUGIN_ROOT}/scripts/check-profile.sh "$FILE"`. Correct each error and do the check again.
6. **Report** in 3 lines: `FILE`, the profile that `ctx.sh` selects for this repo at this time, and the next step:
   "Start work: `/dev-flow-start KEY`".
