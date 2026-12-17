# Correct text to ASD-STE100

Other skills read this file through its relative path. They cannot use the Skill tool,
because `SKILL.md` has `disable-model-invocation: true`.

The caller gives:
- `DATA`: the STE data directory. A `SKILL.md` gives it as `${CLAUDE_PLUGIN_DATA}/ste100`.
- `SHARED_TERMS` (optional): the dictionary that the profile gives with frontmatter `dictionary:`, for example from a profile pack.
  Its words override the STE dictionary.
- `PROFILE_TERMS`: the profile dictionary, `${CLAUDE_PLUGIN_DATA}/profile-<PROFILE>/profile-dictionary.tsv`.
  Its words override the STE dictionary and `SHARED_TERMS`.
- `TERMS`: the repo dictionary, `${CLAUDE_PLUGIN_DATA}/<REPO_ID>/repo-dictionary.tsv`. If there is no repo, there is no `TERMS`.
  Its words override the STE dictionary and the profile dictionary.
- `TEXT`: a file that contains the draft. If the draft is not in a file, write it to a temporary file.
  The lint checks text in ```` ```markdown ````, ```` ```md ````, and ```` ```text ```` blocks. It skips all other code blocks.
- `IGNORE` (optional): phrases that the house style of the caller requires. They are valid. Do not change them.
- `MAX`: the maximum number of words in a sentence. For procedures, `MAX` is 20 (rule 5.1). For descriptive text, `MAX` is 25 (rule 6.3).

`TOOLS` is the directory of this file.

## 1. Make sure that the data is available

If `DATA/dictionary.tsv` is not available, stop. Tell the user to do
`/dev-flow:technical-writing-style setup <path to the ASD-STE100 PDF>`.

## 2. Lint

Run `python3 -I "TOOLS/lint.py" --explain --data "DATA" --terms "SHARED_TERMS" --terms "PROFILE_TERMS" --terms "TERMS" --max-words MAX "TEXT"`.
Keep this order: the last `--terms` file overrides the files before it.
Add `--ignore "PHRASE"` one time for each phrase in `IGNORE`. The lint gives no results for these phrases.
If there is no `SHARED_TERMS` or `TERMS`, do not use its `--terms`. The lint skips a `TERMS` file that is not available.
Each output line is one result, with tab characters between the fields: line, type, word, alternative.
After the results, `entry` lines give the full dictionary entry with examples, and `rule` lines give the rules that the results cite.
Use these lines. Do not run `grep` for the same data.
Exit code 0 shows that there are no results, or only `unknown` results.

## 3. Correct

Correct each result as its type shows:
- `not-approved`: The result gives the part of speech that is not approved. If the text uses the word as a different part of speech,
  do as for `unknown`. If not, use an alternative. The `entry` lines give the examples. If no word-for-word replacement is correct, write a different sentence (rule 9.1).
- `tn-only`: Keep the word only if it is a technical noun or a technical verb. If not, use an alternative.
- `pos`: The word is approved only as the given part of speech. If the text uses it as a different part of speech, replace it.
- `form`: Use a verb form that the dictionary gives, or write a different sentence.
- `long`: Divide the sentence into shorter sentences, or make a vertical list.
- `semicolon`: Divide the sentence into two sentences, or make a vertical list.
- `contraction`: Write the words in full.
- `unknown`: Keep the word if it is a technical noun or a technical verb (rules 1.5, 1.12). If not, replace it with an approved word.

Use the `rule` lines. Only if a rule is not clear, read its full text and examples with
`awk '/^## R5.1 /,/^## R5.2 /' "DATA/rules-detail.md"`.

Do not change code, commands, identifiers, text in quotation marks, names, ticket keys, or URLs.
Do not change the meaning. If a correction changes the meaning, keep the initial text and tell the user.

## 4. Lint again

Do step 2 again one time, without `--explain`. Correct the results that are not `unknown`. Do not lint a third time.
Then give the corrected text. Give the results that stay, and the cause for each.

If you kept an `unknown` word because it is a technical noun or verb, give the user the command to add it.
For a word of this repo only: `/dev-flow:technical-writing-style term add WORD POS TN`.
For a word of all repos of the profile: `/dev-flow:technical-writing-style term --profile add WORD POS TN`.
Do not add it yourself.
