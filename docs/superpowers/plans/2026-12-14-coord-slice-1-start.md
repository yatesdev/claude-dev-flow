# Coordinator slice 1: start

Spec: `docs/superpowers/specs/2026-12-14-coordinator-design.md` ("Ticket folder", "Start")

**Goal:** `/dev-flow-coordinate KEY` makes the git ticket folder and starts the coordinator in its own herdr workspace.

**Diagram:**

```mermaid
flowchart LR
  U[/dev-flow-coordinate KEY/] --> C[coordinate.sh KEY]
  C --> D[DIR: git init, PLAN.md, inbox.md]
  U -->|cwd is not DIR| W[mux-herdr.sh workspace]
  W --> N[new claude in DIR]
  N --> R[read PLAN.md, report state]
  U -->|cwd is DIR| R
```

**Steps:**

- `scripts/test.sh` → checks `coordinate-new`, `coordinate-again`, `coordinate-badkey`, `herdr-workspace`.
- `scripts/coordinate.sh` → `KEY [DIR_ROOT]`. Key `[A-Za-z0-9_-]` only. Make git folder, skeleton, first commit.
- `scripts/coordinate.sh` → print `DIR=` and `CREATED=1|0`. Unset `${user_config.*}` root means `~/dev-flow`.
- `scripts/mux-herdr.sh` → verb `workspace DIR LABEL CMD`: `workspace create`, `pane run`, print workspace ID.
- `scripts/mux-tmux.sh`, `scripts/mux-zellij.sh` → `workspace`: "not supported", exit 1.
- `.claude-plugin/plugin.json` → `userConfig.orchestrator_dir`, type directory, no default.
- `skills/dev-flow-coordinate/SKILL.md` → new: herdr check, `coordinate.sh`, hand-off or restart, report.
- `README.md`, `CLAUDE.md` → coordinator start, ticket folder, `workspace` verb.
- `PLAN.md` → slice 1 `[x]`, slice 2 `[>]`, Handoff.

**Risks:**

- `git commit` in the ticket folder needs a git identity. No identity: the script stops with git's error.
- `hunk diff` and `alt+c` in a new one-commit repo are not tested until the live check.

**Done when:** `sh scripts/test.sh` passes with `coordinate-new` and `herdr-workspace`, and a live hand-off opens the coordinator.

**Handoff:** No ticket read, no questions, no repos (slice 2). The `inbox` argument does nothing yet (slice 4).
