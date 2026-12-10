---
name: technical-writing-style
description: >-
  Lint prose against ASD-STE100 Simplified Technical English and correct it. Run with
  "setup <pdf>" one time to build the STE data from the ASD-STE100 PDF. Run with
  "term [--profile] add|remove|list" to edit the dictionary of the current repo or of its
  profile. Run with a file path or text to correct that text.
disable-model-invocation: true
argument-hint: "setup <pdf> | term [--profile] add|remove|list ... | <file or text>"
---

# Technical writing style

- `DATA` is `${CLAUDE_PLUGIN_DATA}/ste100`. `TOOLS` is the base directory of this skill.
- `ROOT=$(git rev-parse --path-format=absolute --git-common-dir | sed 's|/\.git$||')`.
  If it fails, there is no repo. Then there is no `TERMS` and no `BACKUP`.
- `REPO_ID=$(sh SCRIPTS/repo-id.sh "$ROOT")`. `SCRIPTS` is `../../scripts/`, relative to this skill's base directory. This is the same `REPO_ID` that the briefs use.
- `TERMS` is `${CLAUDE_PLUGIN_DATA}/$REPO_ID/repo-dictionary.tsv`.
- `BACKUP="$HOME/.local/share/dev-flow/repo-dictionary/$REPO_ID.tsv"`.
- `PROFILE`: profiles are the `*.md` files in `../../profiles/`, relative to this skill's base directory.
  Use the first profile, other than `dev-personal`, whose `paths` glob matches `$ROOT` (expand `~`).
  If none matches, or there is no repo, use `dev-personal`. `PROFILE` is its frontmatter `name`.
- `PROFILE_TERMS` is `${CLAUDE_PLUGIN_DATA}/profile-$PROFILE/profile-dictionary.tsv`.
- `PROFILE_BACKUP="$HOME/.local/share/dev-flow/profile-dictionary/$PROFILE.tsv"`.

## Setup

When the argument starts with `setup`:
1. Run `sh "TOOLS/build/build.sh" "<pdf>" "DATA"`. It is necessary to have `pdftotext` (poppler) and `python3`.
2. Run `wc -l "DATA/dictionary.tsv" "DATA/rules.md"` and give the number of lines.

Do not put the data in a repo. The ASD-STE100 text has copyright.

## Repo dictionary

When the argument starts with `term --profile`, the commands below use `PROFILE_TERMS` and `PROFILE_BACKUP`
in place of `TERMS` and `BACKUP`. Tell the user the profile name. Use the profile dictionary for words
that all repos of the profile use. Use the repo dictionary for words of one repo. A repo row overrides a profile row.

When the argument starts with `term` without `--profile`, stop if there is no repo. Then:
- `term add WORD POS STATUS [USE_INSTEAD] [NOTE]`: run
  `python3 -I "TOOLS/terms.py" --file "TERMS" --backup "BACKUP" add WORD POS STATUS "USE_INSTEAD" "NOTE"`.
  `STATUS` is `TN` (technical noun), `TV` (technical verb), or `N` (not approved in this repo; `USE_INSTEAD` is necessary).
  Put quotation marks around words that contain spaces.
- `term remove WORD [POS]`: run `python3 -I "TOOLS/terms.py" --file "TERMS" --backup "BACKUP" remove WORD POS`.
- `term list`: run `python3 -I "TOOLS/terms.py" --file "TERMS" list`.

After `add` or `remove`, if chezmoi manages `BACKUP`, send the copy to the dotfiles:
`chezmoi source-path "BACKUP" >/dev/null 2>&1 && chezmoi re-add "BACKUP"`.
If chezmoi does not manage it, tell the user one time: `chezmoi add ~/.local/share/dev-flow`.

## Correct text

1. If the argument is a file path, `TEXT` is that file. If not, write the argument to a temporary file. That file is `TEXT`.
   If there is no argument, tell the user to give the text.
2. Read `TOOLS/procedure.md` and do its steps with `DATA`, `PROFILE_TERMS`, `TERMS`, `TEXT`, and `MAX`.
   For procedures, `MAX` is 20. For all other text, `MAX` is 25.
3. If the user gave a file, show the changes. Write them to the file only after the user agrees.
