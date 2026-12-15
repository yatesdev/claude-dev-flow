# Coordinator slice 4: reports and relay

Spec: `docs/superpowers/specs/2026-12-14-coordinator-design.md` ("Reports and relay")

**Goal:** Repo sessions report to the coordinator, and the coordinator relays contract changes to the other repos.

**Diagram:**

```mermaid
flowchart LR
  R[/dev-flow-report TYPE TEXT/] --> S[report.sh]
  S --> I[inbox.md: append line]
  S -->|prompt.sh| C[/dev-flow-coordinate KEY inbox/]
  S -.prompt fails.-> N[herdr notify]
  C --> P[PLAN.md: Repos, Contracts, Inbox read]
  C -->|contract| O[prompt.sh other repos]
```

**Steps:**

- `scripts/test.sh` → checks `report-delivered`, `report-notify`, `report-badtype`, `herdr-notify`, `tmux-notify`.
- `scripts/report.sh` → `DIR REPO TYPE TEXT`: append inbox line, wake coordinator, else notify. Print `DELIVERED=`.
- `scripts/mux-herdr.sh` → verb `notify TITLE BODY`. `mux-tmux.sh`, `mux-zellij.sh` → not supported.
- `skills/dev-flow-report/SKILL.md` → new: find brief, `Coordinator:` gives `DIR`, run `report.sh`.
- `skills/dev-flow-coordinate/SKILL.md` → step 5: argument `inbox` goes to step 13 first.
- `skills/dev-flow-coordinate/SKILL.md` → step 13: read inbox from `Inbox read:`, act on each type, commit.
- `skills/dev-flow-coordinate/SKILL.md` → step 10: brief `## Coordination` gets the report rules.
- `skills/dev-flow-feedback/SKILL.md` → coordinated own work: after `<slug>.pr.md`, report `summary`.
- `scripts/smoke-coordinator.sh` → after the go, `report.sh` `ready` and `contract`, then `inbox` run. Check states.
- `CLAUDE.md`, `PLAN.md` → `notify` verb, report flow, slice 4 `[x]`, slice 5 `[>]`.

**Risks:**

- Two repo sessions append to `inbox.md` at the same time. Each append is one short line, so it does not mix.
- The smoke test calls `report.sh` directly, so it does not test `/dev-flow-report` in a repo session.

**Done when:** `sh scripts/test.sh` passes with `report-delivered`, and the smoke test passes the inbox checks.

**Handoff:** No draft PRs and no knowledge note (slice 5). No live repo session sends a report.
