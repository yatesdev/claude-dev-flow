"""Lint prose against ASD-STE100 Simplified Technical English."""

import argparse
import csv
import os
import re
import sys
from collections.abc import Iterable, Sequence
from functools import partial, reduce
from itertools import accumulate, chain, groupby
from operator import attrgetter, itemgetter
from typing import NamedTuple, TypeAlias, TypeVar


class Finding(NamedTuple):
    """One finding of the lint.

    Attributes:
        line: The line number.
        kind: The kind, for example "not-approved", "long", or "unknown".
        word: The word or phrase, in lowercase.
        message: What to use instead, and the rule.
    """

    line: int
    kind: str
    word: str
    message: str


K = TypeVar("K")
V = TypeVar("V")
Row: TypeAlias = dict[str, str]
Event: TypeAlias = tuple[str, int] | tuple[str, Finding]
State: TypeAlias = tuple[int, int | None, Finding | None]
Entry: TypeAlias = tuple[
    frozenset[str] | None, tuple[str, ...] | None, frozenset[str] | None
]

TN = re.compile(r"([A-Za-z][A-Za-z -]*?) \((?:TN|TV)\)")
FORM = re.compile(r"\b[A-Z][A-Z'-]*(?: [A-Z][A-Z'-]*)*\b")
WORD = re.compile(r"[A-Za-z][A-Za-z0-9'’-]*[A-Za-z0-9]|[A-Za-z]")
CONTRACTION = re.compile(r"(n't|'re|'ll|'ve|'m|'d)$")
SKIP = re.compile(r"`[^`]*`|https?://\S+|\]\([^)]*\)|\b[A-Z][A-Z0-9]+-\d+\b|\S*/\S*")
HEADING = re.compile(r"^\s*\*\*[^*]+\*\*:?\s*$")
LIST = re.compile(r"^\s*([-*+]|\d+[.)]|#+)\s")
KEY = re.compile(r"^(.*?)\s*\((.*?)\s*\)$")
TOKEN = re.compile(r"\([^)]*\)|\S+")
ALNUM = re.compile(r"[A-Za-z0-9]")
END = re.compile(r'[.!?:]["\')\]]*$')
CAMEL = re.compile(r"[a-z][A-Z]")
RULE = re.compile(r"R\d+\.\d+")
PROSE = ("markdown", "md", "text", "txt")
PLURALS = ("s", "es", "ies")
SUFFIXES = (
    ("ies", "y"),
    ("es", ""),
    ("s", ""),
    ("ied", "y"),
    ("ed", ""),
    ("ed", "e"),
    ("d", ""),
    ("ing", ""),
    ("ing", "e"),
)
TN_ONLY = "only as a technical noun or verb (R1.5, R1.12); else"
FLAGGED = ("not-approved", "pos", "tn-only")


class Dictionary(NamedTuple):
    """The words that the lint knows.

    Attributes:
        ok: Each approved word, with the parts of speech it is approved as.
        bad: Each word that is not approved, with the words to use instead.
        badpos: Each word that is not approved, with the parts of speech it is not
            approved as.
    """

    ok: dict[str, frozenset[str]]
    bad: dict[str, tuple[str, ...]]
    badpos: dict[str, frozenset[str]]


def read_tsv(path: str) -> list[Row]:
    """Read a tab-separated file with a header row.

    Args:
        path: The path of the file.

    Returns:
        A list of dicts, one for each row, keyed by the header names.
    """
    with open(path) as f:
        return list(csv.DictReader(f, delimiter="\t", quoting=csv.QUOTE_NONE))


def group(pairs: Iterable[tuple[K, V]]) -> dict[K, list[V]]:
    """Group pairs by their first item.

    Args:
        pairs: The (key, value) pairs.

    Returns:
        A dict from each key to the list of its values, in input order.
    """
    first = itemgetter(0)
    return {k: [v for _, v in g] for k, g in groupby(sorted(pairs, key=first), first)}


def merge(base: dict[K, V], updates: dict[K, V | None]) -> dict[K, V]:
    """Apply updates to a dict, where a value of None removes the key.

    Args:
        base: The dict to update.
        updates: The new values. A value of None removes its key.

    Returns:
        A new dict.
    """
    return {k: v for k, v in {**base, **updates}.items() if v is not None}


def frozen_groups(pairs: Iterable[tuple[K, V]]) -> dict[K, frozenset[V]]:
    """Group pairs by their first item, into sets.

    Args:
        pairs: The (key, value) pairs.

    Returns:
        A dict from each key to the set of its values.
    """
    return {k: frozenset(v) for k, v in group(pairs).items()}


def tails(words: Sequence[str]) -> list[str]:
    """Give each end part of a list of words.

    Args:
        words: The words, for example ["check", "valve"].

    Returns:
        The end parts, joined with spaces, for example ["check valve", "valve"].
    """
    return [" ".join(words[i:]) for i in range(len(words))]


def column(
    entries: dict[str, Entry], i: int
) -> dict[str, frozenset[str] | tuple[str, ...] | None]:
    """Give one value of each word entry.

    Args:
        entries: The (ok, bad, badpos) entry of each word.
        i: The position of the value in the entry.

    Returns:
        A dict from each word to its value at position i.
    """
    return {w: e[i] for w, e in entries.items()}


def keys(word: str) -> list[str]:
    """Give the lookup keys of a dictionary word.

    Args:
        word: A dictionary word, for example "make sure", "check (or test)", or
            "end (end of)".

    Returns:
        The keys to look up the word by.
    """
    m = KEY.match(word)
    if not m:
        return [word]
    head, inner = m.group(1), m.group(2)
    if inner.startswith("or "):
        return [head, inner[3:]]
    if head in inner.split():
        return [inner]
    return [head, f"{head} {inner}"]


def load(data: str) -> Dictionary:
    """Load the STE dictionary.

    Args:
        data: The folder that holds dictionary.tsv.

    Returns:
        The Dictionary. The approved forms and the technical names in the
        examples are approved words too.
    """
    rows = read_tsv(os.path.join(data, "dictionary.tsv"))
    entries = [(k, r) for r in rows for k in keys(r["word"])]
    approved = [(k, r) for k, r in entries if r["status"] == "A"]
    other = [(k, r) for k, r in entries if r["status"] != "A"]
    forms = {x.lower() for _, r in approved for x in FORM.findall(r["forms"])}
    ok = {
        **dict.fromkeys(forms, frozenset()),
        **frozen_groups((k, r["pos"]) for k, r in approved),
    }
    alts = group((k, r["meaning_or_alt"]) for k, r in other if r["meaning_or_alt"])
    bad = {k: tuple(dict.fromkeys(v)) for k, v in alts.items()}
    tech = {
        tail
        for r in rows
        for name in TN.findall(r["meaning_or_alt"])
        for tail in tails(name.lower().split())
    }
    tn_only = {t for t in tech if t in bad and t not in ok}
    return Dictionary(
        ok={**dict.fromkeys(tech - tn_only, frozenset()), **ok},
        bad={**bad, **{t: (TN_ONLY, *bad[t]) for t in tn_only}},
        badpos=frozen_groups((k, r["pos"]) for k, r in other),
    )


def term_step(entry: Entry, row: Row) -> Entry:
    """Apply one row of a repo or profile dictionary to the entry of its word.

    Args:
        entry: The (ok, bad, badpos) values of the word. None means no value.
        row: A row with the columns word, pos, status, use_instead, and note.

    Returns:
        The new (ok, bad, badpos) values of the word.
    """
    ok, _, badpos = entry
    if row["status"] in ("TN", "TV"):
        return (ok or frozenset()) | {row["status"]}, None, badpos
    if row["status"] == "N":
        note = f": {row['note']}" if row.get("note") else ""
        return (
            None,
            (f"{row['use_instead']} (repo dictionary{note})",),
            frozenset({row["pos"]}),
        )
    return entry


def with_terms(d: Dictionary, rows: Iterable[Row]) -> Dictionary:
    """Apply a repo or profile dictionary to a Dictionary.

    Args:
        d: The Dictionary.
        rows: The rows of the repo or profile dictionary. A later row overrides an
            earlier row.

    Returns:
        A new Dictionary.
    """
    entries = {
        w: reduce(term_step, rs, (d.ok.get(w), d.bad.get(w), d.badpos.get(w)))
        for w, rs in group((r["word"].lower(), r) for r in rows).items()
    }
    return Dictionary(*(merge(base, column(entries, i)) for i, base in enumerate(d)))


def na(w: str, d: Dictionary) -> str:
    """Give the message for a word that is not approved.

    Args:
        w: The word, in lowercase.
        d: The Dictionary. The word must be in d.bad.

    Returns:
        The parts of speech it is not approved as, and the words to use instead.
    """
    pos = ", ".join(sorted(p for p in d.badpos.get(w, ()) if p))
    return (f"not approved as {pos}: " if pos else "") + " / ".join(d.bad[w])


def stems(w: str) -> list[tuple[str, str]]:
    """Give the possible stems of a word, from its suffix.

    Args:
        w: The word, in lowercase.

    Returns:
        The (stem, suffix) pairs. A doubled last consonant, as in "stopped", gives
        one more stem.
    """
    return (
        [
            (w[: -len(s)] + r, s)
            for s, r in SUFFIXES
            if w.endswith(s) and len(w) - len(s) >= 2
        ]
        + (
            [(w[:-3], "ed")]
            if w.endswith("ed") and len(w) > 4 and w[-3] == w[-4]
            else []
        )
        + (
            [(w[:-4], "ing")]
            if w.endswith("ing") and len(w) > 5 and w[-4] == w[-5]
            else []
        )
    )


def check_word(w: str, d: Dictionary) -> tuple[str, str] | None:
    """Check one word against the dictionary.

    Args:
        w: The word, in lowercase.
        d: The Dictionary.

    Returns:
        None if the word is approved, else a (kind, message) pair.
    """
    if w in d.ok:
        if w not in d.bad:
            return None
        return (
            "pos",
            f"approved only as {', '.join(sorted(d.ok[w]))}; "
            f"else {' / '.join(d.bad[w])}",
        )
    if w in d.bad:
        if d.bad[w][0] == TN_ONLY:
            return "tn-only", d.bad[w][0] + " " + " / ".join(d.bad[w][1:])
        return "not-approved", na(w, d)
    ws = stems(w)
    banned = next((s for s, _ in ws if s in d.bad and s not in d.ok), None)
    if banned:
        return "not-approved", na(banned, d)
    known = next(((s, sfx) for s, sfx in ws if s in d.ok), None)
    if known:
        return (
            None
            if known[1] in PLURALS
            else ("form", f"not a listed form of {known[0].upper()} (R1.4, R3.5)")
        )
    if "-" in w:
        return (
            None
            if all(check_word(p, d) is None for p in w.split("-") if p)
            else ("unknown", "")
        )
    return "unknown", "technical noun or verb? else not in dictionary"


def classify(n: int, m: re.Match[str], d: Dictionary) -> Finding | None:
    """Check one word or phrase match.

    Args:
        n: The line number.
        m: A match of the words_pattern pattern, with the group "phrase" or "word".
        d: The Dictionary.

    Returns:
        A finding (line, kind, word, message), or None.
    """
    w = m.group()
    low = w.lower()
    if m.lastgroup == "phrase":
        return (
            Finding(n, "not-approved", low, na(low, d))
            if low in d.bad and low not in d.ok
            else None
        )
    if CONTRACTION.search(low):
        return Finding(n, "contraction", low, "write in full (R4.2)")
    if (w.isupper() and len(w) > 1) or CAMEL.search(w):
        return None
    low = re.sub(r"'s$", "", low)
    r = check_word(low, d)
    return r and Finding(n, r[0], low, r[1])


def words_pattern(d: Dictionary) -> re.Pattern[str]:
    """Make the pattern that splits a line of words into phrases and words.

    Args:
        d: The Dictionary.

    Returns:
        A pattern for words joined by one space. It tries the longest phrase
        first, then one word.
    """
    phrases = sorted(
        (k for k in {**d.ok, **d.bad} if " " in k), key=lambda k: -len(k.split())
    )
    alternatives = "|".join(map(re.escape, phrases)) or "(?!)"
    return re.compile(
        rf"(?<!\S)(?P<phrase>{alternatives})(?!\S)|(?P<word>\S+)", re.IGNORECASE
    )


def is_fence(raw: str) -> bool:
    """Tell if a line opens or closes a code fence.

    Args:
        raw: The line.

    Returns:
        True if the line starts with three backticks.
    """
    return raw.lstrip().startswith("```")


def fence_step(fence: str, raw: str) -> str:
    """Give the code fence state after a line.

    Args:
        fence: The state before the line: "" (no fence), "prose", or "code".
        raw: The line.

    Returns:
        The state after the line.
    """
    if not is_fence(raw):
        return fence
    if fence:
        return ""
    return "prose" if raw.strip()[3:].strip().lower() in PROSE else "code"


def token_events(n: int, tok: str) -> list[Event]:
    """Give the sentence events of one token.

    Args:
        n: The line number.
        tok: The token.

    Returns:
        A "word" event if the token is a word, then an "end" event if it ends a
        sentence.
    """
    return ([("word", n)] if ALNUM.search(tok) else []) + (
        [("end", n)] if END.search(tok) else []
    )


def strip_ignored(line: str, ignore: Sequence[str]) -> str:
    """Remove the phrases that the house style requires.

    Args:
        line: The line.
        ignore: The phrases, matched with no case.

    Returns:
        The line, with each phrase changed to a space.
    """
    return reduce(
        lambda s, p: re.sub(re.escape(p), " ", s, flags=re.IGNORECASE), ignore, line
    )


def line_events(
    words: re.Pattern[str],
    d: Dictionary,
    ignore: Sequence[str],
    n: int,
    raw: str,
    fence: str,
) -> list[Event]:
    """Give the events of one line.

    Args:
        words: The pattern from words_pattern.
        d: The Dictionary.
        ignore: The phrases to remove before the word check.
        n: The line number.
        raw: The line.
        fence: The code fence state before the line.

    Returns:
        The ("word", n), ("end", n), and ("row", finding) events, in the order of
        the line.
    """
    if is_fence(raw):
        return [("end", n)]
    if fence == "code":
        return []
    line = SKIP.sub(" ", raw)
    heading = HEADING.match(line)
    block = (
        not line.strip() or LIST.match(line) or line.lstrip().startswith("|") or heading
    )
    text = " ".join(
        w.replace("’", "'") for w in WORD.findall(strip_ignored(line, ignore))
    )
    rows = (classify(n, m, d) for m in words.finditer(text))
    return (
        ([("end", n)] if block else [])
        + [e for tok in TOKEN.findall(line) for e in token_events(n, tok)]
        + ([("end", n)] if heading else [])
        + (
            [("row", Finding(n, "semicolon", ";", "no semicolons (R8.1)"))]
            if ";" in line
            else []
        )
        + [("row", r) for r in rows if r]
    )


def count_step(max_words: int, state: State, event: Event) -> State:
    """Count the words of a sentence, and give a finding when a long sentence ends.

    Args:
        max_words: The maximum number of words in a sentence.
        state: The (count, start, row) before the event.
        event: A ("word", n), ("end", n), or ("row", finding) event.

    Returns:
        The (count, start, row) after the event. The row is a finding to give, or
        None.
    """
    count, start, _ = state
    kind, value = event
    if kind == "word":
        return count + 1, start or value, None
    if kind == "end":
        long = Finding(start, "long", f"{count} words", f"max {max_words} (R5.1, R6.3)")
        return 0, None, long if count > max_words else None
    return count, start, value


def lint(
    lines: Sequence[str], d: Dictionary, max_words: int, ignore: Sequence[str] = ()
) -> list[Finding]:
    """Lint lines of prose.

    Args:
        lines: The lines.
        d: The Dictionary.
        max_words: The maximum number of words in a sentence.
        ignore: The phrases that the house style requires.

    Returns:
        The findings (line, kind, word, message), in the order of the text.
    """
    words = words_pattern(d)
    fences = accumulate(lines, fence_step, initial="")
    events = chain.from_iterable(
        line_events(words, d, ignore, n, raw, fence)
        for n, (raw, fence) in enumerate(zip(lines, fences, strict=False), 1)
    )
    states = accumulate(
        chain(events, [("end", 0)]),
        partial(count_step, max_words),
        initial=(0, None, None),
    )
    return [row for *_, row in states if row]


def explain(data: str, rows: Sequence[Finding]) -> list[str]:
    """Give the dictionary entries and rules that the findings cite.

    Args:
        data: The folder that holds dictionary.tsv and rules.md.
        rows: The findings.

    Returns:
        The "entry" and "rule" output lines.
    """
    words = {r.word for r in rows if r.kind in FLAGGED}
    codes = {c for r in rows for c in RULE.findall(r.message)}
    path = os.path.join(data, "rules.md")
    with open(os.path.join(data, "dictionary.tsv")) as f:
        entries = [
            "entry\t" + line.rstrip("\n")
            for line in f
            if line.split("\t", 1)[0].lower() in words
        ]
    if not (codes and os.path.exists(path)):
        return entries
    with open(path) as f:
        return entries + [
            "rule\t" + line.rstrip("\n") for line in f if line.split(" ", 1)[0] in codes
        ]


def strip_frontmatter(lines: list[str]) -> list[str]:
    """Blank the YAML frontmatter, so that the line numbers stay the same.

    Args:
        lines: The lines of the text.

    Returns:
        The lines, with each frontmatter line changed to an empty line.
    """
    if not (lines and lines[0] == "---" and "---" in lines[1:]):
        return lines
    end = lines.index("---", 1)
    return [""] * (end + 1) + lines[end + 1 :]


def main() -> None:
    """Lint a file or stdin, and print the findings.

    Exit 1 if a finding is not "unknown".
    """
    ap = argparse.ArgumentParser(description="Lint prose against ASD-STE100.")
    ap.add_argument("--data", required=True)
    ap.add_argument(
        "--terms",
        action="append",
        default=[],
        help="profile or repo dictionary; repeatable, a later file overrides; "
        "a missing file is skipped",
    )
    ap.add_argument("--max-words", type=int, default=25)
    ap.add_argument(
        "--ignore",
        action="append",
        default=[],
        help="phrase the house style requires; repeatable",
    )
    ap.add_argument(
        "--explain",
        action="store_true",
        help="after the results, print the dictionary entries and rule lines "
        "that they cite",
    )
    ap.add_argument("file", nargs="?")
    a = ap.parse_args()
    d = reduce(
        lambda d, t: with_terms(d, read_tsv(t)),
        filter(os.path.exists, a.terms),
        load(a.data),
    )
    with open(a.file) if a.file else sys.stdin as f:
        lines = strip_frontmatter(f.read().splitlines())
    rows = sorted(
        dict.fromkeys(lint(lines, d, a.max_words, a.ignore)), key=attrgetter("line")
    )
    out = ["\t".join(map(str, r)) for r in rows] + (
        explain(a.data, rows) if a.explain else []
    )
    sys.stdout.writelines(line + "\n" for line in out)
    sys.exit(1 if any(r.kind != "unknown" for r in rows) else 0)


if __name__ == "__main__":
    main()
