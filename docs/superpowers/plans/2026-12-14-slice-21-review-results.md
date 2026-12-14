# Slice 21: review results

Spec: `docs/superpowers/specs/2026-12-11-review-loop-design.md` ("PR summary file", "Another person's PR")

**Goal:** Feedback writes the PR summary file for own work, and asks fix-or-draft for another person's PR.

**Diagram:**

```mermaid
flowchart LR
  F[/dev-flow-feedback/] --> B{brief}
  B -->|start brief| O[do comments] --> P[slug.pr.md]
  B -->|review- brief| Q[ask: fix, draft, each]
  Q -->|fix| X[branch HEAD_REF-fixes, commit] --> R[slug.review.md]
  Q -->|draft| D[no code change] --> R
  C[cleanup.sh] -.removes.-> P
  C -.removes.-> R
```

**Steps:**

- `scripts/test.sh` → cleanup check: `<slug>.pr.md` and `<slug>.review.md` are removed with the brief.
- `scripts/cleanup.sh` → remove `${brief%.md}.pr.md` and `${brief%.md}.review.md` with the brief.
- `skills/dev-flow-feedback/SKILL.md` → step 1: `ctx.sh`, `BRIEF` by `Worktree:` line, `MODE` own, review, or none.
- `skills/dev-flow-feedback/SKILL.md` → review mode, hunk: ask fix locally, draft, or choose each, before any change.
- `skills/dev-flow-feedback/SKILL.md` → fix: `git switch -c HEAD_REF-fixes` once, commit fixes, no push.
- `skills/dev-flow-feedback/SKILL.md` → draft: no code change. Hunk reply "Draft comment written."
- `skills/dev-flow-feedback/SKILL.md` → own mode: write `${BRIEF%.md}.pr.md` (title, summary, ticket). Replace each round.
- `skills/dev-flow-feedback/SKILL.md` → review mode: add to `${BRIEF%.md}.review.md` (drafts, fix commits). Keep old entries.
- `skills/dev-flow-feedback/SKILL.md` → STE pass also covers the PR summary and the draft comments.
- `README.md`, `CLAUDE.md`, `PLAN.md` → result files next to the brief, slice 21 `[x]`.

**Risks:**

- No automated test covers the skill text. Only the cleanup removal has a test.
- A review worktree with a branch that is not `HEAD_REF` (an earlier fix branch) must reuse it.

**Done when:** `sh scripts/test.sh` passes with the `cleanup-results` check that fails without the change.

**Handoff:** No draft PR (coordinator slice 7). No pending GitHub comments. No live test of the question.
