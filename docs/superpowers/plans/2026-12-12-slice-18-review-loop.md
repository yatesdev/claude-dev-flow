# Slice 18: review loop and findings into hunk

Spec: `docs/superpowers/specs/2026-12-11-review-loop-design.md`

**Goal:** `/dev-flow-review` reviews the current worktree and puts the findings into hunk.

**Diagram:**

```mermaid
flowchart LR
  S[dev-flow-start brief] -->|work complete| R[/dev-flow-review/]
  P[dev-flow-pr-review] -->|open.sh review prompt| R
  R --> V[profile Review steps]
  V --> A[comments-hunk.sh add]
  A --> H[hunk session]
  R --> U[Tell user: comment, then alt+c]
```

**Steps:**

- `skills/dev-flow-review/` → `git mv` to `skills/dev-flow-pr-review/`. Set `name`, description, title.
- `skills/dev-flow-pr-review/SKILL.md` → remove `STEPS` and `## Review steps`. Brief ends "Run `/dev-flow-review`."
- `skills/dev-flow-review/SKILL.md` → new loop: ctx, brief from `basename WT`, `MB`, review steps, hunk, stop.
- `scripts/comments-hunk.sh` → add verb `add FILE LINE SUMMARY [RATIONALE]` with `--author claude`.
- `scripts/test.sh` → fake `hunk` logs arguments. Check `add` with and without rationale.
- `scripts/open.sh` → review prompt: "It has the PR and ticket for this review. Run /dev-flow-review."
- `skills/dev-flow-start/SKILL.md` → brief gets "When the work is complete, run `/dev-flow-review`."
- `README.md` → skill table: add `dev-flow-pr-review` row. Change `dev-flow-review` row.
- `CLAUDE.md` → six skills. `review` becomes `pr-review` in step 1 and `Host` lines.
- `PLAN.md` → mark slice 18 `[x]`. Write Handoff line for slice 18.

**Risks:**

- A start brief has no `MB`. The skill uses `git merge-base REMOTE/BASE HEAD` from the brief.
- No hunk session runs: `add` fails. The skill shows the findings in the session only.

**Done when:** `sh scripts/test.sh` passes, with the `comments-hunk-add` check that fails without the verb.

**Handoff:** No `alt+c`, no `prompt` verb, no fix queue, no PR summary file (slices 19 to 21).
