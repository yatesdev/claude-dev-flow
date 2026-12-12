# Slice 20: fix queue pane in Hunk

Spec: `docs/superpowers/specs/2026-12-11-review-loop-design.md` (Fix queue pane)

**Goal:** A Hunk pane lists the Claude findings. `alt+f` marks the finding on the selected hunk for a fix.

**Diagram:**

```mermaid
flowchart LR
  F[alt+f on hunk] --> T[toggle mark]
  T -->|add| A[comment add --author fix]
  T -->|remove| R[comment rm]
  A --> E[note_changed]
  R --> E
  E --> S[module store]
  S --> P[Fix queue pane]
  C[alt+c] --> O[openNotes counts marks]
```

**Steps:**

- `hunk/devflow.ts` → split into `hunk/devflow/notes.ts` (pure rules) and `hunk/devflow/index.tsx` (Hunk wiring).
- `hunk/devflow/notes.ts` → `isUserNote` (source user, or author `fix`), `openNotes`, `findings`, `markOf`, `findingsAt`.
- `hunk/devflow/notes.test.ts` → node asserts: mark counts as open, Claude reply closes it, orphaned skipped.
- `hunk/devflow/index.tsx` → store, pane `fixQueue` (right), `alt+f` toggle, `alt+q` open pane and refresh.
- `scripts/install-hunk.sh` → copy `index.tsx`, `notes.ts` to `extensions/devflow/`. Remove old `extensions/devflow.ts`.
- `scripts/test.sh` → node test path, install paths, old file removed.
- `skills/dev-flow-feedback/SKILL.md` → a reply with author `fix` is a user fix mark.
- `skills/dev-flow-review/SKILL.md` → report: mark with `alt+f` or reply `fix`, then `alt+c`.
- `README.md`, `CLAUDE.md`, `PLAN.md` → keys, folder extension, slice 20 `[x]`.

**Risks:**

- The pane is empty after a Hunk restart until `alt+q`, because events cannot read a snapshot.
- No runtime test of the pane. Only `tsc` with shims for `react` and OpenTUI.

**Done when:** `sh scripts/test.sh` passes with `devflow-open-notes` covering a `fix`-author mark.

**Handoff:** No live test in Hunk. Pane has no keyboard focus: rows take mouse clicks only.
