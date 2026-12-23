"""Edit a repo or profile dictionary for the STE lint."""

import argparse
import os
import shutil
import sys
import tempfile
from collections.abc import Iterable
from typing import NamedTuple


class Row(NamedTuple):
    """One row of the dictionary.

    Attributes:
        word: The word or phrase, in lowercase.
        pos: The part of speech.
        status: TN, TV, or N.
        use_instead: The words to use instead, for status N.
        note: A note for the writer.
    """

    word: str
    pos: str
    status: str
    use_instead: str = ""
    note: str = ""


HEADER = Row(*Row._fields)
STATUS = ("TN", "TV", "N")


def read(path: str) -> list[Row]:
    """Read the rows of a dictionary file.

    Args:
        path: The path of the TSV file.

    Returns:
        The rows after the header. An empty list if the file does not exist.
    """
    if not os.path.exists(path):
        return []
    with open(path) as f:
        lines = [line.rstrip("\n").split("\t") for line in f if line.strip()]
    n = len(Row._fields)
    return [Row._make((r + [""] * n)[:n]) for r in lines[1:]]


def write(path: str, rows: Iterable[Row], backup: str | None) -> None:
    """Write the header and the sorted rows, then copy the file to the backup.

    Args:
        path: The path of the TSV file.
        rows: The rows to write.
        backup: The path of the backup copy, or None for no copy.
    """
    os.makedirs(os.path.dirname(path), exist_ok=True)
    fd, tmp = tempfile.mkstemp(dir=os.path.dirname(path))
    with os.fdopen(fd, "w") as f:
        f.writelines("\t".join(r) + "\n" for r in [HEADER, *sorted(rows)])
    os.replace(tmp, path)
    if backup:
        os.makedirs(os.path.dirname(backup), exist_ok=True)
        shutil.copyfile(path, backup)


def add(rows: Iterable[Row], row: Row) -> list[Row]:
    """Add a row, and remove the row with the same word and part of speech.

    Args:
        rows: The rows of the dictionary.
        row: The row to add.

    Returns:
        The new rows.
    """
    return [*(r for r in rows if r[:2] != row[:2]), row]


def remove(rows: Iterable[Row], word: str, pos: str | None) -> list[Row]:
    """Remove the rows of a word.

    Args:
        rows: The rows of the dictionary.
        word: The word to remove.
        pos: The part of speech to remove, or None for all of them.

    Returns:
        The rows that stay.
    """
    return [r for r in rows if not (r.word == word and pos in (None, r.pos))]


def parse_args() -> argparse.Namespace:
    """Parse the command line.

    Returns:
        The arguments.
    """
    ap = argparse.ArgumentParser(description="Edit a repo dictionary for the STE lint.")
    ap.add_argument("--file", required=True)
    ap.add_argument("--backup")
    sub = ap.add_subparsers(dest="cmd", required=True)
    a = sub.add_parser("add")
    a.add_argument("word")
    a.add_argument("pos")
    a.add_argument("status", choices=STATUS)
    a.add_argument("use_instead", nargs="?", default="")
    a.add_argument("note", nargs="?", default="")
    rm = sub.add_parser("remove")
    rm.add_argument("word")
    rm.add_argument("pos", nargs="?")
    sub.add_parser("list")
    return ap.parse_args()


def main() -> None:
    """Run the command: add, remove, or list."""
    a = parse_args()
    rows = read(a.file)
    if a.cmd == "list":
        for r in rows:
            print("\t".join(r))
        return
    word = a.word.strip().lower()
    if a.cmd == "add":
        if a.status == "N" and not a.use_instead:
            sys.exit("status N needs use_instead")
        row = Row(word, a.pos, a.status, a.use_instead, a.note)
        if any("\t" in field for field in row):
            sys.exit("fields cannot contain tabs")
        rows = add(rows, row)
    else:
        left = remove(rows, word, a.pos)
        if len(left) == len(rows):
            sys.exit(f"{word} is not in {a.file}")
        rows = left
    write(a.file, rows, a.backup)
    print(f"{a.cmd}: {word} ({len(rows)} terms)")


if __name__ == "__main__":
    main()
