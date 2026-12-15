# Coordinator slice 2: repos

Spec: `docs/superpowers/specs/2026-12-14-coordinator-design.md` ("Questions and repos")

**Goal:** The coordinator reads the ticket, asks one stop of questions and repos, then starts each repo session.

**Diagram:**

```mermaid
flowchart LR
  T[Tracker Read] --> P[repos.sh: repos under profile paths]
  P --> Q[one stop: questions and repos]
  Q --> D[PLAN.md: Goal, Decisions, Repos]
  D --> S[repo sessions, coordinated mode]
  S --> B[brief with ## Coordination]
  H[SessionStart hook] -.clear, compact, resume.-> B
```

**Steps:**

- `scripts/test.sh` → checks `repos-list`, `repos-star`, `coord-context`, `coord-context-none`.
- `scripts/repos.sh` → `PROFILE_FILE [EXCLUDE]`: git repos under each `paths` glob, depth 2, sorted.
- `scripts/coord-context.sh` → `DATA`: read hook JSON `cwd`, find brief, print `Coordinator:` line.
- `hooks/hooks.json` → `SessionStart`, matcher `resume|clear|compact`, runs `coord-context.sh ${CLAUDE_PLUGIN_DATA}`.
- `skills/dev-flow-coordinate/SKILL.md` → empty `# Repos`: Tracker Read, write `# Goal`.
- `skills/dev-flow-coordinate/SKILL.md` → `repos.sh`, rank, one stop. Write `# Decisions`, `# Repos` as `planned`.
- `skills/dev-flow-coordinate/SKILL.md` → per repo: commands with substituted values, brief `## Coordination`, `open.sh coordinated`, commit.
- `README.md`, `CLAUDE.md` → repo proposal, coordination hook, brief section.
- `PLAN.md` → slice 2 `[x]`, slice 3 `[>]`, Handoff.

**Risks:**

- A slow `SessionStart` hook delays each resume. The script must exit at once outside a coordinated worktree.
- 57 repos under the Incremental path. The model ranks by name and ticket text only.

**Done when:** `sh scripts/test.sh` passes with `repos-list` and `coord-context`, and a live run makes one repo session.

**Handoff:** No plan, no dispatch (slice 3). Repo sessions wait for a go that slice 3 sends.
