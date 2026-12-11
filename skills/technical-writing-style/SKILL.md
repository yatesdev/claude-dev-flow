---
name: technical-writing-style
description: >-
  Lint text against ASD-STE100 and correct it. "setup <pdf>" builds the STE data. "term [--profile] add|remove|list" edits a dictionary.
disable-model-invocation: true
argument-hint: "setup <pdf> | term [--profile] add|remove|list ... | <file or text>"
allowed-tools: Bash(sh ${CLAUDE_PLUGIN_ROOT}/scripts/*) Bash(python3 -I ${CLAUDE_PLUGIN_ROOT}/skills/technical-writing-style/*)
---

# Technical writing style

`TOOLS` is `${CLAUDE_PLUGIN_ROOT}/skills/technical-writing-style`. `DATA` is `${CLAUDE_PLUGIN_DATA}/ste100`.
Run `sh ${CLAUDE_PLUGIN_ROOT}/scripts/ctx.sh 'profiles=${user_config.profiles_dir}'`. If it gives an error, show the error. Stop. Keep `ROOT`, `PROFILE`, `REPO_ID`, `SHARED_TERMS`. Empty `ROOT`: there is no repo and no `TERMS`.

| Name | Path |
|---|---|
| `TERMS` | `${CLAUDE_PLUGIN_DATA}/$REPO_ID/repo-dictionary.tsv` |
| `BACKUP` | `${XDG_DATA_HOME:-$HOME/.local/share}/claude-dev-flow/repo-dictionary/$REPO_ID.tsv` |
| `PROFILE_TERMS` | `${CLAUDE_PLUGIN_DATA}/profile-$PROFILE/profile-dictionary.tsv` |
| `PROFILE_BACKUP` | `${XDG_DATA_HOME:-$HOME/.local/share}/claude-dev-flow/profile-dictionary/$PROFILE.tsv` |

## setup <pdf>

1. `sh "TOOLS/build/build.sh" "<pdf>" "DATA"`. It is necessary to have `pdftotext` and `python3`. Install `pdftotext`: macOS `brew install poppler`,
   Debian and Ubuntu `sudo apt-get install poppler-utils`, Fedora `sudo dnf install poppler-utils`.
2. `wc -l "DATA/dictionary.tsv" "DATA/rules.md"`. Give the number of lines.

Do not put the data in a repo. The ASD-STE100 text has copyright.

## term [--profile] add|remove|list

`--profile`: use `PROFILE_TERMS` and `PROFILE_BACKUP`, not `TERMS` and `BACKUP`. Give the profile name.
The profile dictionary is for words of all repos of the profile. The repo dictionary is for words of one repo. A repo row overrides a profile row.
No `--profile` and no repo: stop.

- `add WORD POS STATUS [USE_INSTEAD] [NOTE]`: `python3 -I TOOLS/terms.py --file "TERMS" --backup "BACKUP" add WORD POS STATUS "USE_INSTEAD" "NOTE"`.
  `STATUS`: `TN` (technical noun), `TV` (technical verb), or `N` (not approved, `USE_INSTEAD` is necessary). Quote words with spaces.
- `remove WORD [POS]`: `python3 -I TOOLS/terms.py --file "TERMS" --backup "BACKUP" remove WORD POS`.
- `list`: `python3 -I TOOLS/terms.py --file "TERMS" list`.

After `add` or `remove`, if `'${user_config.backup_sync}'` is `'chezmoi'`:
`chezmoi source-path "BACKUP" >/dev/null 2>&1 && chezmoi re-add "BACKUP"`.
If chezmoi does not manage `BACKUP`, tell the user one time: `chezmoi add ${XDG_DATA_HOME:-$HOME/.local/share}/claude-dev-flow`.

## <file or text>

1. `TEXT` = the file. For text, write it to a temporary file. No argument: ask for the text.
2. Read `TOOLS/procedure.md` and do its steps with `DATA`, `SHARED_TERMS`, `PROFILE_TERMS`, `TERMS`, `TEXT`, `MAX`.
   `MAX` is 20 for procedures, 25 for other text.
3. For a file, show the changes. Write them to the file only after the user agrees.
