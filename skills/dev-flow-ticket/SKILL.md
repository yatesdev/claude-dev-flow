---
name: dev-flow-ticket
description: >-
  Draft a Jira ticket (story, task, improvement, bug, spike, epic) in the house style and create it with acli after approval. dev-incremental repos only. Use for "/dev-flow-ticket" or "write a ticket".
---

# Draft and create a Jira ticket

Do the steps in sequence. Read keys and URLs from command JSON. Do not predict them.
Do not create or change data in Jira before the user approves the draft (step 5).
`SCRIPTS` is `../../scripts/`, relative to this skill's base directory.

1. **Context.** `sh SCRIPTS/ctx.sh`. Keep `PROFILE`, `PROFILE_FILE`, `REPO_ID`, `STYLE`.
   If `PROFILE` is not `dev-incremental`, tell the user that this skill is for Jira repos only. Stop.
   Read `PROFILE_FILE` and `style-guide.md` (same folder). The style guide gives the voice and the AC phrasing.
2. **Inputs.** Find these in the request:
   - Project key (`API`, `ENG`), or the project of a related key.
   - Type: Improvement, Task, Bug, New Feature, SPIKE, Epic.
   - Mode: `prescriptive` or `spec` (step 3). The type does not set the mode.
   - Current state, problem, and evidence (numbers, errors, links).
   - Intent and scope: what we want, and what this ticket does not include.
   - AC inputs: the result that shows the work is complete. For `prescriptive`, the exact values.
   - Links, parent epic.
   - Working group(s): necessary. The profile Tracker section gives the values and the default for each project.

   Ask all blocking questions in one AskUserQuestion call, maximum 10:
   - Project and mode, if the request does not give them.
   - Working group(s), always. Multi-select, project default first (Recommended).
   - Only facts that change the draft. No questions about words.
   - No answer: do not guess. Add the gap to `**OPEN QUESTIONS**`. Small known gaps: `TBD` in the text.
3. **Modes.**
   - `prescriptive`: the author knows the solution. AC names the change: tables and column types, config values,
     endpoints, flags, instance sizes. Sub-bullets give exact values and how to validate (SQL, header, status code).
     Examples: API-890, ENG-3451, ENG-1590.
   - `spec`: the author knows the behaviour, not the code. AC gives properties: stateless, deduplicated,
     structured JSON logs, in sequence, no regression. No file, class, or library names unless they are a hard constraint.
     Constraints go in NOTES. Say that the implementation is open ("There is no strong opinion at this time for the
     implementation methodology…"). Use "For example:" sub-bullets for unclear behaviour.
     Examples: API-1387, API-546, API-344.
4. **Draft.** Give the summary line, then the body in one ```` ```markdown ```` block.
   - Summary: about 8 words, imperative verb first. Spikes start with `SPIKE:`.
   - Headings are bold capitals: `**DESCRIPTION**`, `**ACCEPTANCE CRITERIA**`, then optional `**REPRODUCTION STEPS**` (bugs),
     `**NOTES**`, `**OPEN QUESTIONS**`, `**RESOURCES**`. Epics use `**DEFINITION OF DONE**`, not AC.
   - DESCRIPTION: current state, problem with evidence, intent, scope limit. 1 to 3 short paragraphs, "we" voice.
   - AC: each bullet starts with "Verify that…" and has one result. Add a no-regression bullet if old behaviour can break.
   - Feature flag: `<key>-<short-slug>`. Step 6 replaces `<key>`.
   - 60 to 260 words. More only for New Feature or `spec` tickets with many behaviours.
   - No typos, no `## Background` or `## Scope` headings, no tables, no em dashes.

   If `STYLE` is `ste`, correct the summary and body before you show them:
   - No `${CLAUDE_PLUGIN_DATA}/ste100/dictionary.tsv`: show the draft without corrections. Give the setup command one time:
     `/dev-flow:technical-writing-style setup <path to the ASD-STE100 PDF>`.
   - Write the summary and body to a temporary file `TEXT`. Do not read `procedure.md`.
   - Start an Agent with `model: haiku` and this prompt, with absolute paths:
     "Read PROCEDURE and do its steps on TEXT with `DATA=${CLAUDE_PLUGIN_DATA}/ste100`,
     `PROFILE_TERMS=${CLAUDE_PLUGIN_DATA}/profile-dev-incremental/profile-dictionary.tsv`,
     `TERMS=${CLAUDE_PLUGIN_DATA}/$REPO_ID/repo-dictionary.tsv`, `MAX=25`, `IGNORE` = "Verify that" and "TBD".
     Write the corrected text to TEXT. Return only the results that stay, each with its cause, and the term commands."
     `PROCEDURE` is `../technical-writing-style/procedure.md`, relative to this skill's base directory.
   - Read `TEXT` and use it as the draft. Give the results that stay and the term commands.

   After the block, give in one line the facts that you assumed. Do not explain the style.
5. **Approval.** AskUserQuestion: "Create PROJECT TYPE ticket for WORKING GROUP(S)?"
   Options: Create (Recommended), Edit (get the changes, draft again, ask again), Draft only (stop).
6. **Create.**
   - Change the body to ADF JSON: `{"type":"doc","version":1,"content":[...]}`.
     Heading: `paragraph` with one `text` node, mark `strong`. Bullet: `bulletList` > `listItem` > `paragraph`.
     Sub-bullet: a nested `bulletList` in the `listItem`. Backticks: mark `code`. Link: mark `link` with `attrs.href`.
   - `DIR=$(mktemp -d)`. Write the ADF to `ADF="$DIR/description.json"`.
   - Write `TICKET="$DIR/ticket.json"` with `jq`, so quotes and `&` stay valid:
     `jq -n --arg p PROJECT --arg t TYPE --arg s "SUMMARY" --slurpfile d "$ADF" --argjson wg '["VALUE"]' '{projectKey:$p, type:$t, summary:$s, description:$d[0], additionalAttributes:{customfield_10412:($wg|map({value:.}))}}' > "$TICKET"`.
   - Run the profile Tracker `Create:` command. With a parent, add `--parent PARENT`.
     This is not tested with `--from-json`. If acli refuses it, show the error.
   - If it fails, show the error and the draft. Do not try again with a different format.
   - Read the new key from the JSON. If the draft has `<key>` in a flag name, replace it, then
     `acli jira workitem edit --key KEY --description-file "$ADF" --yes`.
7. **Report** in 2 lines: the key and its browse URL from the JSON, and "Start work on it: `/dev-flow-start KEY`".
   Do not start it.
