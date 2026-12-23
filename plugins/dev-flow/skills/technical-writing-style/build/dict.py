"""Make dictionary.tsv from the `pdftotext -tsv` words of the ASD-STE100 dictionary."""

import csv
import re
import sys
from collections import defaultdict
from collections.abc import Iterable, Sequence
from dataclasses import dataclass, field
from typing import NamedTuple

POS = r"(n|v|adj|adv|pron|art|prep|conj|prefix)"
ENTRY = re.compile(r"^(.+?) \(" + POS + r"\)(.*)$")
HYPHEN_END = re.compile(r"[A-Za-z]-$")
CAPITAL_FORMS = re.compile(r"[A-Z'-]+( [A-Z'-]+)+")
HEADERS = ("Word", "Approved", "STE", "Non-STE")
OTHER_MEANINGS = "Other meaning, use:"
COLUMNS = 3
TSV_HEADER = "word\tpos\tstatus\tforms\tmeaning_or_alt\tste_example\tnon_ste_example\n"

# Page positions in PDF points, from the Issue 9 layout.
FIRST_WORD = "abaft"
WORD_COLUMN_RIGHT = 120
HEADER_BOTTOM = 85
BODY_TOP = 88
BODY_BOTTOM = 720
COLUMN_PAD = 6
SAME_LINE = 3
SAME_LINE_BLANK = 2
INDENT = 2
WORD_LINE_GAP = 14
NEW_MEANING_GAP = 14
MEANING_BELOW = 4
EXAMPLE_GAP = 16
ROW_OFFSET = 6
PAGE_TOP = -100


class Word(NamedTuple):
    """One word on a page.

    Attributes:
        x: The left position.
        y: The top position.
        text: The text.
    """

    x: float
    y: float
    text: str


class Line(NamedTuple):
    """One line of words in a column.

    Attributes:
        y: The top position.
        text: The words, from left to right.
        x: The left position of the first word.
    """

    y: float
    text: str
    x: float


class Row(NamedTuple):
    """One line of a table, or one block of the word column.

    Attributes:
        y: The top position.
        column: The column, 0 for the word column.
        text: The text.
    """

    y: float
    column: int
    text: str


@dataclass
class Block:
    """Lines of the word column that make one entry.

    Attributes:
        y: The top position of the first line.
        last: The top position of the last line.
        text: The text of all lines.
    """

    y: float
    last: float
    text: str


@dataclass
class Meaning:
    """One meaning of an entry, with text for each of the 3 right columns.

    Attributes:
        columns: The text parts of each column. "|" divides two examples.
        first_y: The top position of the last line in the first column.
        max_y: The largest top position of all lines.
        gap: The top position of the last line in each column.
    """

    columns: list[list[str]]
    first_y: float
    max_y: float
    gap: list[float | None] = field(default_factory=lambda: [None] * COLUMNS)


@dataclass
class Entry:
    """One dictionary entry.

    Attributes:
        word: The word, as written in the PDF.
        pos: The part of speech.
        forms: The text parts after the part of speech.
        meanings: The meanings.
    """

    word: str
    pos: str
    forms: list[str]
    meanings: list[Meaning] = field(default_factory=list)


def read_pages(path: str) -> dict[int, list[Word]]:
    """Read the words of each page from the TSV file.

    Args:
        path: The `pdftotext -tsv` file.

    Returns:
        The words of each page, by page number.
    """
    pages: dict[int, list[Word]] = defaultdict(list)
    with open(path) as file:
        for record in csv.DictReader(file, delimiter="\t", quoting=csv.QUOTE_NONE):
            if record["level"] == "5":
                pages[int(record["page_num"])].append(
                    Word(float(record["left"]), float(record["top"]), record["text"])
                )
    return pages


def first_page(pages: dict[int, list[Word]]) -> int:
    """Find the first page of the dictionary.

    Args:
        pages: The words of each page.

    Returns:
        The first page that has the first word in the word column.
    """
    return min(
        number
        for number, words in pages.items()
        if any(word.text == FIRST_WORD and word.x < WORD_COLUMN_RIGHT for word in words)
    )


def lines_of(words: list[Word]) -> list[Line]:
    """Join the words of one column into lines.

    Args:
        words: The words of the column. The function sorts them in place.

    Returns:
        The lines, from top to bottom.
    """
    words.sort(key=lambda word: (word.y, word.x))
    groups: list[tuple[float, list[tuple[float, str]]]] = []
    for word in words:
        if groups and abs(groups[-1][0] - word.y) < SAME_LINE:
            groups[-1][1].append((word.x, word.text))
        else:
            groups.append((word.y, [(word.x, word.text)]))
    return [
        Line(y, " ".join(text for _, text in sorted(parts)), min(x for x, _ in parts))
        for y, parts in groups
    ]


def is_noise(word: Word, words: Sequence[Word]) -> bool:
    """Tell if a word is outside the table body or part of "Blank Page".

    Args:
        word: The word.
        words: All words of the page.

    Returns:
        True if the parser must ignore the word.
    """
    blank_page = word.text == "Page" and any(
        other.text == "Blank" and abs(other.y - word.y) < SAME_LINE_BLANK
        for other in words
    )
    return (
        word.y < BODY_TOP or word.y > BODY_BOTTOM or blank_page or word.text == "Blank"
    )


def word_blocks(lines: Iterable[Line], margin: float) -> list[Block]:
    """Join the lines of the word column into one block for each entry.

    An indented line, or a line near the line above it, continues the block.

    Args:
        lines: The lines of the word column.
        margin: The left position of the word column.

    Returns:
        The blocks, from top to bottom.
    """
    blocks: list[Block] = []
    for line in lines:
        if blocks and (
            line.x > margin + INDENT or line.y - blocks[-1].last <= WORD_LINE_GAP
        ):
            block = blocks[-1]
            block.text += ("" if HYPHEN_END.search(block.text) else " ") + line.text
            block.last = line.y
        else:
            blocks.append(Block(line.y, line.y, line.text))
    return blocks


def page_rows(words: list[Word]) -> list[Row] | None:
    """Get the table rows of one page.

    Args:
        words: The words of the page.

    Returns:
        The rows, sorted by position, or None if the page has no table header.
    """
    header = {
        word.text: word.x
        for word in words
        if word.y < HEADER_BOTTOM and word.text in HEADERS
    }
    if len(header) < len(HEADERS):
        return None
    bounds = [header[name] - COLUMN_PAD for name in HEADERS[1:]]
    columns: list[list[Word]] = [[] for _ in HEADERS]
    for word in words:
        if not is_noise(word, words):
            columns[sum(word.x >= bound for bound in bounds)].append(word)
    rows = [
        Row(line.y, column, line.text)
        for column in range(1, len(HEADERS))
        for line in lines_of(columns[column])
    ]
    rows += [
        Row(block.y - ROW_OFFSET, 0, block.text)
        for block in word_blocks(lines_of(columns[0]), header["Word"])
    ]
    return sorted(rows)


def parse(pages: dict[int, list[Word]]) -> list[Entry]:
    """Parse the dictionary pages into entries.

    Args:
        pages: The words of each page.

    Returns:
        The entries, in page order.
    """
    start = first_page(pages)
    entries: list[Entry] = []
    current: Entry | None = None
    meaning: Meaning | None = None
    other = False
    for number in sorted(pages):
        if number < start:
            continue
        rows = page_rows(pages[number])
        if rows is None:
            continue
        if meaning is not None:
            meaning.first_y = meaning.max_y = PAGE_TOP
            meaning.gap = [None] * COLUMNS
        for y, column, text in rows:
            if column == 0:
                match = ENTRY.match(text)
                word, pos, rest = match.groups() if match else (text, "", "")
                current = Entry(word, pos, [rest.strip(" ,")])
                entries.append(current)
                meaning = None
                other = False
                continue
            if current is None:
                continue
            if column == 1 and (
                text.startswith("For other") or text == "meanings, use:"
            ):
                other = True
                continue
            if column == 1:
                if meaning is None or (
                    y - meaning.first_y > NEW_MEANING_GAP
                    and y > meaning.max_y + MEANING_BELOW
                ):
                    meaning = Meaning([[OTHER_MEANINGS] if other else [], [], []], y, y)
                    current.meanings.append(meaning)
                meaning.first_y = y
            if meaning is None:
                meaning = Meaning([[], [], []], y, y)
                current.meanings.append(meaning)
            index = column - 1
            previous = meaning.gap[index]
            if (
                previous is not None
                and y - previous > EXAMPLE_GAP
                and meaning.columns[index]
            ):
                meaning.columns[index].append("|")
            meaning.columns[index].append(text)
            meaning.gap[index] = y
            meaning.max_y = max(meaning.max_y, y)
    return entries


def join(parts: Iterable[str]) -> str:
    """Join text parts into one clean cell.

    Args:
        parts: The text parts.

    Returns:
        The text, with one space between words and no hyphen break.
    """
    text = " ".join(parts)
    text = re.sub(r"\s*\|\s*", " | ", text)
    text = re.sub(r"(\w)- (\w)", r"\1-\2", text)
    return re.sub(r"\s+", " ", text).strip(" |")


def entry_lines(entry: Entry) -> list[str]:
    """Write the TSV lines of one entry, one line for each meaning.

    Args:
        entry: The entry.

    Returns:
        The lines, each with a newline.
    """
    status = "A" if entry.word.upper() == entry.word else "N"
    forms = join(entry.forms)
    if "," not in forms and CAPITAL_FORMS.fullmatch(forms):
        forms = ", ".join(forms.split())
    columns = [meaning.columns for meaning in entry.meanings] or [[[], [], []]]
    return [
        "\t".join(
            [entry.word.lower(), entry.pos, status, forms]
            + [join(cell) for cell in cells]
        )
        + "\n"
        for cells in columns
    ]


def main() -> None:
    """Read the TSV words and write the dictionary file."""
    source, output = sys.argv[1], sys.argv[2]
    entries = parse(read_pages(source))
    with open(output, "w") as file:
        file.write(TSV_HEADER)
        for entry in entries:
            file.writelines(entry_lines(entry))
    print(len(entries), "entries", file=sys.stderr)


if __name__ == "__main__":
    main()
