# Jira Ticket Style: myates

Source: 957 tickets where reporter = myates (acli, tradeswell.atlassian.net). Projects: API 506, ENG 250, DS 63, MLP 39, UI 45, DATA 28, DEVOPS 20, other 6.
Types: Improvement 348, Task 330, Bug 185, New Feature 73, Epic 18, Sub-task 3.

## 1. Skeleton

Section headings are **bold ALL-CAPS paragraphs**, not Markdown `#` headings.

```
**DESCRIPTION**

<1-3 short paragraphs: current state → problem → intent>

**ACCEPTANCE CRITERIA**

- Verify that <observable outcome>
  - <detail, constraint, or example>

**NOTES**            (optional)
**OPEN QUESTIONS**   (optional)
**RESOURCES**        (optional, bare links)
```

| Section | Frequency |
|---|---|
| DESCRIPTION | 95% |
| ACCEPTANCE CRITERIA | 94% |
| NOTES | 12% |
| OPEN QUESTIONS | 2% |
| REPRODUCTION STEPS | 2% (bugs only) |
| RESOURCES | 1% |
| DEFINITION OF DONE | <1% (epics only) |

Length: median 123 words. 10th percentile 56, 90th percentile 264. Most tickets fit on one screen.

## 2. Summary line

- Median 8 words.
- Starts with an imperative verb: Add, Update, Remove, Migrate, Create, Fix, Convert, Setup, Improve, Allow, Define, Replace, Cleanup, Reduce, Expose.
- Mixed case: domain nouns and system names capitalized (`Add batch access checks for Auth API calls in Platform API`). Not strict Title Case.
- Prefixes:
  - `SPIKE:` for investigations (27 tickets).
  - `STUB:` for placeholders to fill later.
- Bugs name the symptom, not the fix: `Export Generator Not Retrying On Blip Type Errors`, `Pipeline Runners appear to be silently timing out.`
- Parenthetical qualifiers are common: `Admin Create User no longer working (Auth0 Side)`.

## 3. DESCRIPTION prose

### Shape
1. **Current state.** Open with the situation as it is. Top openers: "Currently, the…", "An existing…", "As we…", "As part of…", "After the…", "When attempting…", "Our current…".
2. **Problem.** State the consequence in concrete terms, often with a number (">70% CPU", "roughly 98% usage", "256kb limit").
3. **Intent.** State what we want, with "we'd like to", "we should", or "Instead we will".
4. **Scope limit** (often). "For now, this ticket will be exclusive to…", "Starting with X is likely the best option as…".

### Voice
- First-person plural, team voice: "we", "our". "We'd like to" / "we would like to" appears ~90 times.
- Conversational engineer register. Complete sentences, moderate length, some run-ons. No marketing language.
- Rationale is explicit. Every change says *why*: cost, load, coupling, consistency, security, deprecation.
- Pragmatic framing. Names trade-offs and stopgaps plainly: "stopgap measure", "short term workaround", "we do not want to invest the time to build a more robust solution", "keep things slim".
- Calibrated hedging. "likely", "seems logical", "most likely", "ideally", "we hypothesize". Hedges mark real uncertainty, not politeness.
- Light idiom is OK: "keys to the kingdom", "give Redshift more time to breathe", "blow up the state size", "died on the vine", "shoehorn in".

### Context and links
- `Context: <slack thread>` on its own line near the top (83 uses).
- Cross-ticket links inline as bare URLs: "originally implemented in <API-857 link>", "While <API-1751> will be the actual fix…".
- "Split from <ticket>, to create more reasonable chunks of effort." for split-outs.
- External docs linked inline on the relevant noun: `[Detekt](https://detekt.dev/)`.
- Prior work listed in sequence: "Previous work such as A, B and C all contributed to…".

### Technical content
- Code identifiers, table names, env vars, flags in backticks.
- SQL, errors, and log lines in fenced code blocks (10% of tickets).
- Bullets inside DESCRIPTION for enumerations (problem queries, type differences, parameters).
- `NOTE:` in caps, inline, for an important caveat (123 uses). Caps escalation for hard constraints: "NOTE: THE STACK NAME SHOULD NOT CHANGE".
- `TBD` marks known gaps honestly: "Specific details … to be filled in with more detail: TBD".

## 4. ACCEPTANCE CRITERIA

- Bulleted list. Never prose. Never Given/When/Then.
- **"Verify that …"** opens 68% of top-level bullets; "Verify" + other word adds ~10% more ("Verify when", "Verify if", "Verify a", "Verify all").
- Less common: "Ensure that…", or plain declarative ("Queries should compare…", "Partner Runner lambdas have a higher timeout value (900 seconds…)").
- One observable outcome per bullet. Often both directions:
  - "Verify that if executions succeed …, the VpcConfig is removed"
  - "Verify that if executions fail …, the VpcConfig is maintained and … documented"
- Includes non-regression checks: "Verify that filtering/pagination/sorting still works as before for affected entities".
- Sub-bullets hold:
  - concrete values (schema columns with types, instance sizes, env names),
  - how to validate ("Can be validated via:" + SQL block),
  - rationale for a constraint,
  - examples ("For example: If two rules…").
  - "I.E" / "i.e" for clarification (61 uses).
- Priority softeners on optional items: "(this is a nice to have if obvious)", "nice to have" (33 uses), "We can update/tweak these values down the road".
- Feature flags named after the ticket: "Verify that … is behind the `api-1940-instacart-ads-partner-auth-state-machine` feature flag".
- Templated siblings: tickets in a series reuse identical DESCRIPTION/AC text with the entity swapped, plus `- [Other AC specific to the <ENTITY> TBD]`.
- Bold sub-group label inside AC when a ticket covers two deliverables: `- **DB CALL REDUCTION PR AC**`.
- SPIKE AC is the deliverable of the investigation: "Verify a list of potential improvements … is documented, ideally with a potential gain and level of effort categorization to aid priority."

## 5. Per-type patterns

**Improvement / Task.** Standard skeleton. Description leads with current state, then the cost of leaving it.

**Bug.**
- Describe discovery: "When testing X, it was noticed…", "In prod deployment logs, seeing the following error:", "An issue was noted where…".
- Observed behaviour, then evidence (error block, CloudWatch or Step Functions link, screenshot), then cause or hypothesis ("We hypothesize…", "We created a migration script but did not remove the original seed.").
- `**REPRODUCTION STEPS**` as a numbered list when UI-driven; final step says what to notice.
- AC states corrected behaviour, usually one or two bullets.

**New Feature.** Longer AC. Nested sub-bullets for each step of a flow, explicit states (`QUEUED` → `PROCESSING` → `COMPLETED`/`FAILED`), permission limits ("limited to internal admins only"), and design constraints in NOTES ("Direct Platform DB access should only be available for reads").

**SPIKE.** Description poses the question, sometimes as literal questions ("Simply, can we get this working? Does it solve our … problem?"). AC = documented findings plus any guard rails. Often has RESOURCES.

**Epic.** Short DESCRIPTION (problem + direction, sometimes a "We believe … by:" bullet list of benefits). No AC. Optional DEFINITION OF DONE with one measurable condition. Sometimes only a link to Coda.

## 6. NOTES / OPEN QUESTIONS

- NOTES: background facts, design constraints, future considerations ("For the future, if needed, ownership can be derived by…"), and option lists "in order of level of effort".
- OPEN QUESTIONS: real questions as bullets. Answers get added later as sub-bullets under the question.

## 7. AC modes in the corpus

A rough heuristic (≥50% of AC bullets contain backticks, digits, CONSTANT_CASE, or type names) splits tickets with AC into about 307 concrete and 571 outcome-level. Both appear in every ticket type, so ticket type does not decide the mode.

- Concrete (prescriptive): API-890, ENG-3451, ENG-1590, DATA-1158, API-143.
- Outcome-level (spec): API-1387, API-546, API-344, API-1066, ENG-1367.

## 8. Do not copy

- Typos and doubled spaces ("CRITIERIA", "nonexistant", "the the").
- Empty or abandoned trailing fragments ("Having a single column", "Specific").
- Recent AI-drafted outliers (e.g. UI-2140: `## Background` / `## Scope`, tables, terse STE). These do not match the house style.
