---
name: technical-writing-style
description: >-
  Lint prose against ASD-STE100 Simplified Technical English and correct it. Run with
  "setup <pdf>" one time to build the STE data from the ASD-STE100 PDF. Run with a file
  path or text to correct that text.
disable-model-invocation: true
argument-hint: "setup <pdf> | <file or text>"
---

# Technical writing style

`DATA` is `${CLAUDE_PLUGIN_DATA}/ste100`. `TOOLS` is the base directory of this skill.

## Setup

When the argument starts with `setup`:
1. Run `sh "TOOLS/build/build.sh" "<pdf>" "DATA"`. It is necessary to have `pdftotext` (poppler) and `python3`.
2. Run `wc -l "DATA/dictionary.tsv" "DATA/rules.md"` and give the number of lines.

Do not put the data in a repo. The ASD-STE100 text has copyright.

## Correct text

1. If the argument is a file path, `TEXT` is that file. If not, write the argument to a temporary file. That file is `TEXT`.
   If there is no argument, tell the user to give the text.
2. Read `TOOLS/procedure.md` and do its steps with `DATA`, `TEXT`, and `MAX`.
   For procedures, `MAX` is 20. For all other text, `MAX` is 25.
3. If the user gave a file, show the changes. Write them to the file only after the user agrees.
