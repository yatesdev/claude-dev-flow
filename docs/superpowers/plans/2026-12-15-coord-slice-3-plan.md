# Coordinator slice 3: plan and dispatch

Spec: `docs/superpowers/specs/2026-12-14-coordinator-design.md` ("Plan (stop 4)")

**Goal:** The coordinator writes the plan, shows it in Hunk, and on the go sends each repo its slice.

**Diagram:**

```mermaid
flowchart LR
  W[write Contracts and Slices] --> H[split: hunk diff PLAN.md]
  H --> U{user}
  U -->|comments, alt+c| F[/dev-flow-feedback/]
  F --> H
  U -->|go| C[commit PLAN.md]
  C --> P[prompt.sh each WT: go]
  P --> R[Repos: working or question]
```

**Steps:**

- `scripts/test.sh` → checks `herdr-split`, `herdr-split-nopane`, `tmux-split`.
- `scripts/mux-herdr.sh` → verb `split CWD CMD`: split `$HERDR_PANE_ID` right, run CMD, print pane ID.
- `scripts/mux-tmux.sh`, `scripts/mux-zellij.sh` → `split`: "not supported", exit 1.
- `skills/dev-flow-coordinate/SKILL.md` → step 11: write `# Contracts`, `# Slices`. No commit. Open Hunk with `split`.
- `skills/dev-flow-coordinate/SKILL.md` → step 12: on go, commit, `prompt.sh` each `WT`, state `working` or `question`.
- `skills/dev-flow-coordinate/SKILL.md` → step 5: restart to step 11 or to stop 4 from `PLAN.md` state.
- `scripts/smoke-coordinator.sh` → third run "go", with no `HERDR_PANE_ID`. Check plan, commits, dispatch states.
- `CLAUDE.md`, `PLAN.md` → `split` verb, slice 3 `[x]`, slice 4 `[>]`, Handoff.

**Risks:**

- In the smoke test, the repo sessions stop at the trust dialog, so dispatch can only reach `question`.
- A herdr prompt to a `working` repo session is not tested to queue.

**Done when:** `sh scripts/test.sh` passes with `herdr-split`, and `smoke-coordinator.sh all` passes the plan and dispatch checks.

**Handoff:** No reports from repo sessions (slice 4). `/dev-flow-feedback` on `PLAN.md` comments is not tested live.
