# Coordinator slice 5: draft PRs and knowledge note

Spec: `docs/superpowers/specs/2026-12-14-coordinator-design.md` ("Draft PRs", "Knowledge note")

**Goal:** On the user's go, the coordinator opens one draft PR for each repo and writes the vault note.

**Diagram:**

```mermaid
flowchart LR
  G[user: open the PRs] --> M[Repos: pr, commit]
  M --> P[git push]
  P --> D[Host Draft: line]
  D --> U[PR URL in Repos]
  U --> K[vault note KEY.md]
  H[PreToolUse guard.sh] -.deny.-> X[gh pr create without --draft]
  H -.deny.-> Y[push before pr state]
```

**Steps:**

- `scripts/test.sh` → checks `guard-*`, `check-profile-draft`, `ctx-knowledge`.
- `scripts/guard.sh` → PreToolUse on Bash: deny non-draft `gh pr create`/`glab mr create`, early push.
- `hooks/hooks.json` → `PreToolUse`, matcher `Bash`, runs `guard.sh`.
- `scripts/check-profile.sh` → a `- Draft:` line with no `--draft` is an error.
- `scripts/ctx.sh` → print `KNOWLEDGE=` from frontmatter `knowledge:`, `~` expanded.
- `skills/dev-flow-coordinate/SKILL.md` → step 14: on go, state `pr`, push, Draft line, URL. Step 15: note.
- `scripts/smoke-coordinator.sh` → fake `Draft:`, `Link:`, `knowledge:`. PR summary files. Run go. Check.
- `~/.config/dev-flow/profiles/dev-incremental.md` → `knowledge:` vault folder, Tracker `Link:` Jira browse URL.
- `CLAUDE.md`, `README.md`, `PLAN.md` → guards, `Draft:`, `knowledge:`, `Link:`, slice 5 `[x]`.

**Risks:**

- `guard.sh` runs on each Bash call. It must exit at once when the command has no `push` or `create`.
- The guard reads the command text. A push through an alias or a script file is not seen.

**Done when:** `sh scripts/test.sh` passes with `guard-nondraft`, and the smoke test passes the PR and note checks.

**Handoff:** No real GitHub PR in a test. The investigation spike (slice 6) is next.
