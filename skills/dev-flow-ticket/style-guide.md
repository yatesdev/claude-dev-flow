# Ticket style: default

The default guide. A profile selects a different guide with `ticket-style:`.
To make a guide from your ticket history, do `build-style-guide.md` (same folder).

Required phrases: `TBD`.

## Draft rules

- Summary: 5 to 10 words. Start with an imperative verb: Add, Update, Remove, Fix, Replace. Spikes start with `SPIKE:`.
- Bugs: the summary gives the symptom, not the fix.
- Headings are bold capitals: `**DESCRIPTION**`, `**ACCEPTANCE CRITERIA**`, then optional `**REPRODUCTION STEPS**` (bugs),
  `**NOTES**`, `**OPEN QUESTIONS**`. Epics use `**DEFINITION OF DONE**`, not acceptance criteria.
- 50 to 250 words. More only for tickets with many behaviours.
- No tables.

## DESCRIPTION

1. Current state: the condition now.
2. Problem: what is incorrect. Show the facts: numbers, errors, links.
3. Intent: what we want.
4. Scope: what this ticket does not include, if that is not clear.

Use "we". Say why we make each change. Put identifiers, commands, and file names in backticks.
Put errors and log lines in fenced code blocks. Write `TBD` where information is missing.

## ACCEPTANCE CRITERIA

- A bulleted list. Each bullet has one result that a person can see or measure.
- Sub-bullets give accurate values, examples, and how to make sure of the result.
- Add a bullet for current behaviour that must not change.
- Spikes: the result is the written findings.

## Per type

- **Bug**: how we found it, what occurs, the facts that show it, and the cause if known. Numbered `**REPRODUCTION STEPS**`.
- **Spike**: the question to answer. The acceptance criteria give the deliverable.
- **Epic**: the problem and the direction. No acceptance criteria.
