# Slice 19: hunk hand-off with alt+c

Spec: `docs/superpowers/specs/2026-12-11-review-loop-design.md`

**Goal:** In Hunk, `alt+c` sends the open comments to the Claude session of the worktree.

**Diagram:**

```mermaid
flowchart LR
  K[alt+c in Hunk] --> X[devflow.ts confirm]
  X --> P[bin/prompt.sh WT]
  P --> M[mux-herdr.sh prompt]
  M --> A[herdr agent prompt]
  A --> F[/dev-flow-feedback/]
  I[install-hunk.sh] -.copies.-> X
  I -.copies.-> P
```

**Steps:**

- `scripts/test.sh` → fake `herdr` (agent list JSON, prompt log). Checks for `prompt`, `prompt.sh`, `install-hunk.sh`.
- `scripts/mux-herdr.sh` → verb `prompt WT TEXT`: claude agent with `cwd == WT`. Exactly one, else exit 1.
- `scripts/mux-tmux.sh`, `scripts/mux-zellij.sh` → verb `prompt`: "not supported", exit 1.
- `scripts/prompt.sh` → new: first adapter whose `check` passes runs `prompt WT TEXT`.
- `scripts/install-hunk.sh` → new: copy `devflow.ts`, `prompt.sh`, `mux-*.sh` when `cmp` differs. Print `INSTALLED=`.
- `hunk/devflow.ts` → new: command `complete`, key `alt+c`, confirm, `Bun.spawn` prompt.sh.
- `skills/dev-flow-start/SKILL.md`, `skills/dev-flow-pr-review/SKILL.md` → step 1 runs `install-hunk.sh`. Report `INSTALLED=`.
- `skills/dev-flow-review/SKILL.md` → report: reply `fix` to mark a finding, then push `alt+c`.
- `skills/dev-flow-feedback/SKILL.md`, `scripts/comments-hunk.sh` → list `--type all`. Do user notes with no agent reply. Single-quoted reply.
- `README.md`, `CLAUDE.md`, `PLAN.md` → kitty `macos_option_as_alt left`, `prompt` verb, slice 19 `[x]`.

**Risks:**

- herdr `cwd` and hunk `ctx.cwd` can differ by a symlink. Then `prompt` finds no agent.
- `devflow.ts` has no runtime test. Only `tsc --noEmit` against `hunkdiff@0.25.0` types.

**Done when:** `sh scripts/test.sh` passes with checks `herdr-prompt`, `prompt-sh`, `install-hunk`.

**Handoff:** No live test in herdr and kitty. tmux and zellij `prompt` not done. No fix queue pane.
