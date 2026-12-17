---
name: dev-flow-ticket
description: >-
  Draft a ticket (story, task, bug, spike, epic) in the profile style guide and create it in the profile tracker after approval. Only for profiles with a Tracker `Create:` line. Use for "/dev-flow-ticket" or "write a ticket".
allowed-tools: Bash(sh ${CLAUDE_PLUGIN_ROOT}/scripts/*)
---

# Draft and create a ticket

Do the steps in sequence. Read keys and URLs from the tracker output. Do not predict them.
Do not create or change data in the tracker before the user approves the draft (step 5).

1. **Context.** `sh ${CLAUDE_PLUGIN_ROOT}/scripts/ctx.sh 'profiles=${user_config.profiles_dir}'`. If it gives an error, show the error. Stop. Keep `PROFILE`, `PROFILE_FILE`, `REPO_ID`, `STYLE`, `SHARED_TERMS`.
   Read `PROFILE_FILE`. If its Tracker section has no `Create:` line, tell the user that this profile cannot make tickets. Stop.
   The Tracker lines `Create:`, `Body format:`, `Payload:`, `Key:`, `Types:`, and `Update:` control steps 2 and 6.
   A line can give a command or an MCP tool. Do what the line says.
   `GUIDE` = the profile frontmatter `ticket-style`, a path relative to the folder of `PROFILE_FILE`.
   If there is no `ticket-style`, `GUIDE` is `style-guide.md` in this folder.
   Read `GUIDE`. It gives the draft rules, the voice, the phrasing, and the `Required phrases:` line.
2. **Inputs.** Find these in the request:
   - Project, if the profile `Create:` or `Payload:` line uses one. Use the project of a related key if there is one.
   - Type: one of the profile `Types:` line. With no `Types:` line: Task, Bug, Feature, Spike, Epic.
   - Mode: `prescriptive` or `spec` (step 3). The type does not set the mode.
   - Current state, problem, and evidence (numbers, errors, links).
   - Intent and scope: what we want, and what this ticket does not include.
   - AC inputs: the result that shows the work is complete. For `prescriptive`, the exact values.
   - Links, parent.
   - The necessary fields that the profile Tracker section gives, with their values and defaults.

   Ask all blocking questions in one AskUserQuestion call, maximum 10:
   - Project and mode, if the request does not give them.
   - Each necessary field, always. The default first (Recommended).
   - Only facts that change the draft. No questions about words.
   - No answer: do not guess. Add the gap to the open questions section of `GUIDE`. Small known gaps: `TBD` in the text.
3. **Modes.**
   - `prescriptive`: the author knows the solution. AC names the change: tables and column types, config values,
     endpoints, flags, instance sizes. Sub-bullets give exact values and how to validate (SQL, header, status code).
   - `spec`: the author knows the behaviour, not the code. AC gives properties: stateless, deduplicated,
     structured JSON logs, in sequence, no regression. No file, class, or library names unless they are a hard constraint.
     Constraints go in NOTES. Say that the implementation is open. Use "For example:" sub-bullets for unclear behaviour.
4. **Draft.** Give the summary line, then the body in one ```` ```markdown ```` block. Obey the draft rules of `GUIDE`.

   If `STYLE` is `ste`, correct the summary and body before you show them:
   - No `${CLAUDE_PLUGIN_DATA}/ste100/dictionary.tsv`: show the draft without corrections. Give the setup command one time:
     `/dev-flow:technical-writing-style setup <path to the ASD-STE100 PDF>`.
   - Write the summary and body to a temporary file `TEXT`. Do not read `procedure.md`.
   - Start an Agent with `model: haiku` and this prompt, with absolute paths:
     "Read ${CLAUDE_PLUGIN_ROOT}/skills/technical-writing-style/procedure.md and do its steps on TEXT with `DATA=${CLAUDE_PLUGIN_DATA}/ste100`,
     `SHARED_TERMS=$SHARED_TERMS`, `PROFILE_TERMS=${CLAUDE_PLUGIN_DATA}/profile-$PROFILE/profile-dictionary.tsv`,
     `TERMS=${CLAUDE_PLUGIN_DATA}/$REPO_ID/repo-dictionary.tsv`, `MAX=25`, `IGNORE` = the phrases on the `Required phrases:` line of `GUIDE`.
     Write the corrected text to TEXT. Return only the results that stay, each with its cause, and the term commands."
   - Read `TEXT` and use it as the draft. Give the results that stay and the term commands.

   After the block, give in one line the facts that you assumed. Do not explain the style.
5. **Approval.** AskUserQuestion: "Create TYPE ticket in PROJECT with NECESSARY FIELD VALUES?"
   Options: Create (Recommended), Edit (get the changes, draft again, ask again), Draft only (stop).
6. **Create.**
   - `DIR=$(mktemp -d)`. Write the body to `BODY` in `DIR`, in the profile `Body format:`.
     `markdown`: the body as it is, in `body.md`. `text`: the body without Markdown marks, in `body.txt`.
     `adf`: read `adf.md` (same folder) and write the ADF JSON to `body.json`.
   - If the profile has a `Payload:` line, make the input as it says. Use `jq` for JSON, so quotes and `&` stay valid.
   - Do the profile `Create:` step. Give the parent as the profile says.
   - If it fails, show the error and the draft. Do not try again with a different format.
   - Get `KEY` and its URL as the profile `Key:` line says.
   - If the draft has `<key>`, replace it with `KEY` in `BODY`. Then do the profile `Update:` step.
     With no `Update:` line, tell the user to change `<key>` in the tracker.
7. **Report** in 2 lines: `KEY` and its URL, and "Start work on it: `/dev-flow-start KEY`".
   Do not start it.
