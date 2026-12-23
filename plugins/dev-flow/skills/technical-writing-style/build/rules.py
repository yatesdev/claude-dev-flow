"""Make rules.md and rules-detail.md from the `pdftotext -layout` text of ASD-STE100."""

import re
import sys
from collections.abc import Sequence
from dataclasses import dataclass

# The table of contents also has these headings. Part 1 starts after it.
FIRST_BODY_LINE = 1700
START = re.compile(r"^\s*Section 1 – Words\s*$")
END = re.compile(r"^\s*Part 2 – Dictionary\s*$")
NOISE = re.compile(
    r"^\s*(ASD[- ]STE100 Simplified Technical English|Blank Page|2025-01-15"
    r"|Issue 9\s+Part 1.*|Page 1-\d+-\d+\s+Part 1.*Issue 9)\s*$"
)
SECTION = re.compile(r"^\s*Section (\d) [–-] (.+?)\s*$")
RULE = re.compile(r"^\s*(?:Rule (\d+\.\d+)|(GR-\d+))\s+(.*)$")
CONTINUATION = re.compile(r"^\s{10,}\S")
SUMMARY_TITLE = (
    "# ASD-STE100 Issue 9 rules. One line per rule."
    " Full text and examples: rules-detail.md\n"
)
DETAIL_TITLE = "# ASD-STE100 Issue 9 rules, full text\n"


@dataclass
class Rule:
    """One rule, with the text of its continuation lines.

    Attributes:
        head: The rule ID, with a Markdown prefix for the detail file.
        text: The rule text.
    """

    head: str
    text: str


type Item = Rule | str


def body_lines(lines: Sequence[str]) -> list[str]:
    """Get the lines of Part 1, with no page headers or footers.

    Args:
        lines: All lines of the text.

    Returns:
        The lines from "Section 1" to "Part 2", with no trailing spaces.
    """
    start = next(
        index
        for index, line in enumerate(lines)
        if index > FIRST_BODY_LINE and START.match(line)
    )
    end = next(
        index for index, line in enumerate(lines) if index > start and END.match(line)
    )
    return [line.rstrip() for line in lines[start:end] if not NOISE.match(line)]


def parse(body: Sequence[str]) -> tuple[list[Item], list[Item]]:
    """Split the body into the rule summary and the full text.

    Each section first lists its rules, then gives each rule again with examples.
    The first rule ID that occurs again starts the full text of the section.

    Args:
        body: The lines of Part 1.

    Returns:
        The summary items and the detail items.
    """
    summary: list[Item] = []
    detail: list[Item] = []
    mode: str | None = None
    current: Rule | None = None
    seen: set[str] = set()
    for line in body:
        if section := SECTION.match(line):
            number, title = section.groups()
            summary.append(f"\n## {number} {title}")
            detail.append(f"\n# Section {number} {title}")
            mode, current, seen = "sum", None, set()
            continue
        if rule := RULE.match(line):
            number, general, text = rule.groups()
            rule_id = "R" + number if number else general
            if mode == "sum" and rule_id in seen:
                mode = "det"
            if mode == "sum":
                seen.add(rule_id)
                current = Rule(rule_id, text)
                summary.append(current)
            else:
                current = Rule(f"## {rule_id}", text)
                detail.append(current)
            continue
        stripped = line.strip()
        if current and stripped and CONTINUATION.match(line):
            separator = "; " if stripped.startswith("- ") else " "
            current.text += separator + stripped.lstrip("- ")
            continue
        current = None
        if mode == "det":
            detail.append(line)
    return summary, detail


def render(item: Item) -> str:
    """Write one item as one line.

    Args:
        item: A rule or a plain line.

    Returns:
        The rule head and its text with clean spaces, or the plain line.
    """
    if isinstance(item, str):
        return item
    text = item.text.replace(":;", ":").replace(".;", ";")
    return f"{item.head} {re.sub(r'\s+', ' ', text).strip()}"


def main() -> None:
    """Read the text file and write the summary and detail files."""
    source, summary_path, detail_path = sys.argv[1:4]
    with open(source) as file:
        lines = file.read().split("\n")
    summary, detail = parse(body_lines(lines))
    with open(summary_path, "w") as file:
        file.write(SUMMARY_TITLE)
        file.write("\n".join(render(item) for item in summary) + "\n")
    text = "\n".join(
        "\n" + render(item) if isinstance(item, Rule) else item for item in detail
    )
    with open(detail_path, "w") as file:
        file.write(DETAIL_TITLE + re.sub(r"\n{3,}", "\n\n", text).strip("\n") + "\n")


if __name__ == "__main__":
    main()
