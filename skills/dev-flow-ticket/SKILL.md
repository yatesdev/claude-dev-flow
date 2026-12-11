---
name: dev-flow-ticket
description: >-
  Draft a Jira ticket (story, task, improvement, bug, spike, epic) in myates's house
  style, then create it with acli after the user approves. Two AC modes: "prescriptive"
  (concrete implementation AC) and "spec" (outcome-level AC, implementation left open).
  Only for repos on the dev-incremental profile. Use when the user runs
  "/dev-flow-ticket", asks to write, draft, or create a ticket, story, bug report,
  spike, or epic, or wants a ticket before "/dev-flow-start".
---

# Draft and create a Jira ticket

Run each step in order. Read IDs from command JSON. Do not predict them.
Do not create or edit anything in Jira before the user approves the draft in step 5.

Read `style-guide.md` (same folder) before drafting. It is the source of truth for
voice and AC phrasing. Step 4 gives the structure.

## 1. Choose the profile
- `sh SCRIPTS/ctx.sh`. `SCRIPTS` is `../../scripts/`, relative to this skill's base directory.
  Keep `PROFILE`, `PROFILE_FILE`, `REPO_ID`, `STYLE` from the output.
- If `PROFILE` is not `dev-incremental`, tell the user this skill is for Jira repos only and stop.
- Read `PROFILE_FILE`.

## 2. Get the inputs
From the request, find:
- **Project**: the Jira project key (`API`, `ENG`). Use the project of a related key if one is given.
- **Type**: Improvement, Task, Bug, New Feature, SPIKE, Epic.
- **Mode**: `prescriptive` or `spec` (see step 3). Ticket type does not set the mode.
- **Current state and problem**: what exists now, what goes wrong, evidence (numbers, errors, links).
- **Intent and scope**: what we want, and what this ticket excludes.
- **AC inputs**: the result that proves done. For prescriptive mode, the concrete values (names, schemas, sizes, flags).
- **Links**: Slack threads, related tickets, docs. **Parent**: an epic key, if any.
- **Working group(s)**: required. Values and the default per project are in the profile's Tracker section.

Ask all blocking questions in one round with AskUserQuestion. Max 10 questions.
- Always ask for the project and the mode if the request does not state them.
- Always ask for the Working group(s), multi-select, with the project's default first as (Recommended).
- Ask only for facts that change the draft. Do not ask about wording.
- If the user cannot answer now, do not guess. Add the gap to `**OPEN QUESTIONS**` as a bullet.
- Put small, known gaps in the text as `TBD` ("Specific details … to be filled in with more detail: TBD").

## 3. Modes
**prescriptive.** The author knows the solution.
- AC names the change: tables and column types, config values, endpoints, flag names, instance sizes.
- Sub-bullets give exact values and how to validate (a SQL query, a header, a status code).
- Description can state the chosen approach and why.
- Examples: API-890 (schema columns in AC), ENG-3451 (HMAC header, 401 response), ENG-1590 (t3.medium prod, t3.micro other envs).

**spec.** The author knows the expected behaviour, not the code.
- AC states behaviour and properties the system must have: stateless, deduplicated, logged as structured JSON, processed in order, non-regression of existing behaviour.
- No file names, class names, or library choices in AC unless they are a hard constraint.
- Put constraints and guard rails in NOTES ("Direct Platform DB access should only be available for reads").
- Say openly that the implementation is open: "There is no strong opinion at this time for the implementation methodology…", "it is asked that the implementation decision be discussed".
- Use "For example:" sub-bullets to pin down ambiguous behaviour.
- Examples: API-1387 (rules engine), API-546 (export status flow), API-344 (SPIKE).

## 4. Draft
Output order:
1. Summary line (plain text, ~8 words, imperative verb first, `SPIKE:` prefix for spikes).
2. Body in one fenced ```markdown block.

Body rules:
- Bold ALL-CAPS section headings: `**DESCRIPTION**`, `**ACCEPTANCE CRITERIA**`, then optional `**REPRODUCTION STEPS**` (bugs), `**NOTES**`, `**OPEN QUESTIONS**`, `**RESOURCES**`. Epics use `**DEFINITION OF DONE**` in place of AC.
- DESCRIPTION: current state → problem with evidence → intent → scope limit. 1-3 short paragraphs. "we" voice.
- AC: bullets that start with "Verify that…". One observable result per bullet. Add a non-regression bullet when existing behaviour could break.
- Feature flag (if any): `<ticket-key-lowercase>-<short-slug>`. The key is unknown before creation, so use `<key>-<slug>` and replace `<key>` after step 6.
- Target 60-260 words. Go longer only for New Feature or spec tickets with many behaviours.
- Leave out typos, AI-style headings (`## Background`, `## Scope`), tables, and em dashes.

If `STYLE` is `ste`, correct the summary and body before you show them:
- If `${CLAUDE_PLUGIN_DATA}/ste100/dictionary.tsv` is not available, show the draft without corrections
  and give the setup command one time: `/dev-flow:technical-writing-style setup <path to the ASD-STE100 PDF>`.
- Write the summary and body to a temporary file `TEXT`.
- Start an Agent with `model: haiku`. Do not read `procedure.md` yourself. Give the agent this prompt, with all paths absolute:
  "Read PROCEDURE and do its steps on TEXT with `DATA=${CLAUDE_PLUGIN_DATA}/ste100`,
  `PROFILE_TERMS=${CLAUDE_PLUGIN_DATA}/profile-dev-incremental/profile-dictionary.tsv`,
  `TERMS=${CLAUDE_PLUGIN_DATA}/$REPO_ID/repo-dictionary.tsv`, `MAX=25`, `IGNORE` = "Verify that" and "TBD".
  Write the corrected text to TEXT. Return only the results that stay, each with its cause, and the term commands."
  `PROCEDURE` is `../technical-writing-style/procedure.md`, relative to this skill's base directory.
- Read `TEXT` and use it as the draft. Give the user the results that stay and the term commands from the agent.

After the block, list in one line any facts you assumed. Do not explain the style.

## 5. Get approval
Ask with AskUserQuestion: "Create PROJECT TYPE ticket for WORKING GROUP(S)?" Options: Create (Recommended),
Edit (the user gives changes; redraft and ask again), Draft only (stop; the user pastes it).

## 6. Create the ticket
- Convert the body to Atlassian Document Format (ADF) JSON: `{"type":"doc","version":1,"content":[...]}`.
  - Each heading is a `paragraph` with one `text` node with mark `strong`.
  - Bullets are `bulletList` > `listItem` > `paragraph`. Sub-bullets are a nested `bulletList` in the `listItem`.
  - Backticked text gets mark `code`. Links get mark `link` with `attrs.href`.
- `DIR=$(mktemp -d)`. Write the ADF to `ADF="$DIR/description.json"`.
- Write `TICKET="$DIR/ticket.json"` with `jq`, not by hand, so quotes and `&` stay valid:
  `jq -n --arg p PROJECT --arg t TYPE --arg s "SUMMARY" --slurpfile d "$ADF" --argjson wg '["VALUE"]' '{projectKey:$p, type:$t, summary:$s, description:$d[0], additionalAttributes:{customfield_10412:($wg|map({value:.}))}}' > "$TICKET"`.
- Run the profile's Tracker `Create:` command. Add `--parent PARENT` if there is a parent
  (not tested together with `--from-json`; if acli rejects it, show the error).
- If it fails, show the error and the draft. Do not retry with a different format.
- Read the new key from the JSON output. Replace `<key>` in a feature flag name with
  `acli jira workitem edit --key KEY --description-file "$ADF" --yes` only if the draft had one.

## 7. Report
In 2 lines: the key and its browse URL from the JSON, and the offer:
"Start work on it: `/dev-flow-start KEY`". Do not start it yourself.
