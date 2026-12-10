# Goal
dev-flow skills lint and correct prose to ASD-STE100, with per-repo terms, opt-in per profile.

# Contracts
- STE data: ${CLAUDE_PLUGIN_DATA}/ste100/{dictionary.tsv,rules.md,rules-detail.md}. Never in repo.
- Repo dictionary: ${CLAUDE_PLUGIN_DATA}/<repo>-<sha8>/repo-dictionary.tsv; cols word, pos, status(TN|TV|N), use_instead, note.
- Repo dictionary backup: ~/.local/share/claude-dev-flow/repo-dictionary/<repo>-<sha8>.tsv; copy on each write.
- Profile dictionary: ${CLAUDE_PLUGIN_DATA}/profile-<name>/profile-dictionary.tsv; backup ~/.local/share/claude-dev-flow/profile-dictionary/<name>.tsv.
- Lint CLI: lint.py --data DIR [--terms FILE ...] [--max-words N] [--ignore PHRASE ...] [file] → TSV: line, kind, word, suggestion.
- Procedure: skills/technical-writing-style/procedure.md. Callers read it by relative path, not Skill tool.
- Profile key: frontmatter `writing-style: ste|none`; missing means none.

# Slices
1. [x] Lint and correct a draft against the base STE dictionary
2. [x] Repo dictionary: add, list, merge into lint, backup copy on write
3. [x] Profile opt-in: ticket, feedback read procedure.md when writing-style is ste
4. [x] Profile dictionary: shared terms for all repos of a profile; order STE, profile, repo

# Handoff
Slice 3: briefs not linted by decision (only ticket text and user words, which STE must not change). `ticket` makes "Verify that" valid with `--ignore`, but STE gives MAKE SURE.
Slice 2 left: no restore command from the backup copy. Copy it back by hand after an uninstall.
Lint cannot see part of speech; `pos` results need Claude to check usage.
