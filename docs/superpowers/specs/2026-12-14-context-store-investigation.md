# Investigation: tagged preferences, a ticket knowledge base, and memories

Status: investigation (spike). No build decision yet. Related: `2026-12-14-coordinator-design.md`.

## Questions from the user

1. Can a seeded SQLite DB hold preferences with tags, so that a session gets only the preferences whose tags agree with
   its context, in place of prompts or memories?
2. Can the same DB hold a ticket knowledge base? Is that better or worse than the Obsidian vault?
3. Can this replace Claude Code memories?

## Facts (verified 2026-12-14)

| Fact | Source |
|---|---|
| A `SessionStart` hook adds context through `hookSpecificOutput.additionalContext` or plain stdout. Input has `cwd`, `session_id`, `source` (`startup`, `resume`, `clear`, `compact`). | code.claude.com/docs/en/hooks |
| `UserPromptSubmit` can add context for each prompt. Its input has `prompt`. | same |
| The cap is 10,000 characters for each hook output. Longer output goes to a file, and the model gets a 2,000-character preview. | same (quoted) |
| A plugin declares hooks in `hooks/hooks.json`. Hook commands get `${CLAUDE_PLUGIN_ROOT}` and `${CLAUDE_PLUGIN_DATA}`. | code.claude.com/docs/en/plugins-reference (agent report, not checked by me) |
| Memories: `~/.claude/projects/<project>/memory/`, "per repository, shared across worktrees". The first 200 lines or 25KB of `MEMORY.md` load at session start. `autoMemoryEnabled: false` turns them off. | code.claude.com/docs/en/memory (quoted) |
| `.claude/rules/*.md` with `paths:` frontmatter load only when Claude reads or edits a matching file. | same |
| This session got `SessionStart` hook context at start (ponytail, superpowers). | this session |
| Vault: 612 notes. 557 have `tags:`. 23 have `tickets:`. Plugins: `dataview`, `obsidian-local-rest-api`, `obsidian-git`. | `find`/`grep` on the vault |
| Memories now: 61 files in 8 project folders. `platform-api` 29, `ds-ml-platform` 10, `ds-ml-platform-og` 3. | `find ~/.claude/projects` |
| `sqlite3` 3.54 and Python `sqlite3` with FTS5 are installed. | local check |

## What already gives conditional context

| Mechanism | Condition | Limit |
|---|---|---|
| Global and repo `CLAUDE.md` | Always | No condition |
| dev-flow profiles | Repo path glob | Only dev-flow skills read them |
| `.claude/rules` with `paths:` | File path that Claude touches | In the repo, so shared with the team, and file paths only |
| Memories | Repo | Repo only. No condition on branch, ticket, task, or phase. Claude writes them by itself. |

The gap: a preference that depends on more than the repo. For example: "in Kotlin repos at work", "in a review",
"for API tickets", "in a coordinator session". Today these go in global `CLAUDE.md` (always loaded) or are repeated in each repo memory.

## Option 1: tagged preferences

A preference is one short text with conditions, for example `repo=platform-api`, `profile=dev-incremental`, `lang=kotlin`,
`phase=review`, `project=API`. A `SessionStart` hook works out the session facts (repo, profile through `profile.sh`, branch,
ticket key from the branch, phase from the brief), selects the preferences whose conditions all agree, and prints them.

Where the preferences live:

- **A. Markdown files with frontmatter (recommended first).** One file for each preference in an XDG folder, with
  `when:` frontmatter. You can read, edit, diff, and back them up with chezmoi. The hook reads them with `sh` or Python. Good for some hundreds of preferences.
- **B. SQLite seeded from those files.** The DB is a derived index that a script builds again, as the STE data is built.
  It adds fast queries and FTS5. It is only necessary if the number of preferences or the query rules get large.
- **C. SQLite as the source.** You must use a tool to read or change a preference. It is a binary file, so you cannot diff it. I do not recommend it.

Cost of a per-prompt hook: each prompt gets the text again. The hook must print only when the facts change
(it keeps a hash for each `session_id` in plugin data).

## Option 2: ticket knowledge base

| | Obsidian vault | SQLite DB |
|---|---|---|
| You read and edit it | Yes, it is your current tool | No, it needs a tool |
| Links, graph, `dataview` | Yes | No |
| Claude finds notes | `grep` on files. Only 23 notes have `tickets:`. | SQL and FTS5 ranking, quick |
| Structured queries | `dataview` runs only in Obsidian. The local REST API needs Obsidian to run. | Yes, from any script |
| Backup and history | `obsidian-git` (last commit in the vault repo: 2024-04-15) | A file to back up, with no useful diff |
| Risk | Text formats are not the same in all notes | A second copy that can drift from the vault |

Recommendation (to test): **Obsidian stays the source.** A script builds a SQLite FTS5 index from the vault (path,
frontmatter tags, tickets, headings, text) and builds it again when the files change. Claude queries the index to find notes.
You keep writing in Obsidian. The coordinator writes the ticket note to Obsidian, as the coordinator design says.

## Option 3: replace memories

- Memories are good at one thing: Claude writes them by itself while it works, for one repo.
- They are weak for preferences: no condition other than the repo, they are split by checkout path (`ds-ml-platform` and `ds-ml-platform-og`), and one preference is copied into more than one repo.
- A full replacement needs a "remember" skill that writes a tagged preference, and memories turned off (`autoMemoryEnabled: false`).
  If the skill is not used, the knowledge is lost, so the replacement must be tested first.

Recommendation (to test): **move only the preferences.** Move `user` and `feedback` memories to tagged preferences.
Keep `project` and `reference` memories in the repo memory. Then decide if memories can be turned off.

## Spike slices (one each, each gives a result to decide on)

1. **Inventory.** Sort the 61 memories and the global `CLAUDE.md` rules into: preference (with conditions), repo fact, reference. Result: the tag list and the count for each kind.
2. **Preference hook prototype.** Option 1A for 10 preferences, with a `SessionStart` hook. Result: the text that each of 3 sample sessions gets, and its size.
3. **Vault index prototype.** An FTS5 index of the vault. Result: for 5 real ticket questions, the notes that the index finds and the notes that `grep` finds.
4. **Decision.** A short ADR: keep, move, or turn off memories. Files or SQLite for preferences. The vault index, yes or no.

## Unverified

- That the `SessionStart` hook output agrees with the memory index and does not repeat it. Test in slice 2.
- How Claude Code orders hook context, `CLAUDE.md`, and `MEMORY.md` in the context, and which one wins when they conflict.
- The plugin hook variables (agent report only).
