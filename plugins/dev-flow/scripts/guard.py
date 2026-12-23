"""PreToolUse hook on Bash: deny PR and push commands that break the dev-flow rules.

The hook reads the hook input JSON on stdin. It denies `gh pr create` and
`glab mr create` with no draft flag, and `gh pr ready`. In a coordinated
worktree, it also denies `gh pr create` and `git push` until the ticket
PLAN.md marks the repo `[pr]`. On an error, it allows.
"""

from __future__ import annotations

import glob
import json
import os
import re
import shlex
import subprocess
import sys
from collections.abc import Iterator
from itertools import dropwhile
from typing import NamedTuple, NoReturn

HERE = os.path.dirname(os.path.abspath(__file__))
PUNCTUATION = ";&|()"
SEP = set(PUNCTUATION)
HEREDOC = re.compile(r"<<-?\s*['\"]?([A-Za-z0-9_]+)['\"]?")
ASSIGNMENT = re.compile(r"^[A-Za-z_][A-Za-z0-9_]*=")
GIT_OPTS_WITH_VALUE = ("-c", "--git-dir", "--work-tree", "--namespace")


class GitCall(NamedTuple):
    """A git command line, split into its work folder and subcommand."""

    path: str
    subcommand: str | None


def deny(reason: str) -> NoReturn:
    """Print a deny decision and stop.

    Args:
        reason: The reason that Claude Code shows.
    """
    decision = {
        "hookEventName": "PreToolUse",
        "permissionDecision": "deny",
        "permissionDecisionReason": reason,
    }
    print(json.dumps({"hookSpecificOutput": decision}))
    sys.exit(0)


def read(path: str) -> str:
    """Read a text file.

    Args:
        path: The file path.

    Returns:
        The file text.
    """
    with open(path) as f:
        return f.read()


def without_heredocs(text: str) -> str:
    """Remove the body of each heredoc, so its text is not a command.

    Args:
        text: The shell command text.

    Returns:
        The text with no heredoc body lines.
    """
    out, delim = [], None
    for line in text.split("\n"):
        if delim is not None:
            if line.strip() == delim:
                delim = None
            continue
        out.append(line)
        m = HEREDOC.search(line)
        if m:
            delim = m.group(1)
    return "\n".join(out)


def segments(text: str) -> Iterator[list[str]]:
    """Split shell text into simple commands at each separator.

    Args:
        text: The shell command text.

    Yields:
        The words of each command.
    """
    # A newline inside quotes becomes ";" inside a quoted word, which is harmless.
    lex = shlex.shlex(
        text.replace("\n", ";"), posix=True, punctuation_chars=PUNCTUATION
    )
    lex.whitespace_split = True
    seg: list[str] = []
    for tok in lex:
        if tok and set(tok) <= SEP:
            if seg:
                yield seg
            seg = []
        else:
            seg.append(tok)
    if seg:
        yield seg


def resolve(path: str, base: str) -> str:
    """Make a path absolute.

    Args:
        path: The path, which can start with `~` or be relative.
        base: The folder for a relative path.

    Returns:
        The absolute path.
    """
    path = os.path.expanduser(path)
    return path if os.path.isabs(path) else os.path.join(base, path)


def run(*cmd: str) -> str:
    """Run a command.

    Args:
        *cmd: The command and its arguments.

    Returns:
        The stdout, with no leading or trailing whitespace.

    Raises:
        CalledProcessError: The command failed.
    """
    return subprocess.run(
        cmd, capture_output=True, text=True, check=True
    ).stdout.strip()


def brief_lines(rid: str, wt: str) -> list[str] | None:
    """Find the brief of a worktree.

    Args:
        rid: The repo ID from `repo-id.sh`.
        wt: The worktree root.

    Returns:
        The lines of the brief, or None if no brief has the worktree.
    """
    data = os.environ.get("XDG_DATA_HOME") or os.path.expanduser("~/.local/share")
    pattern = os.path.join(data, "claude-dev-flow", "briefs", rid, "*.md")
    for brief in glob.glob(pattern):
        lines = read(brief).splitlines()
        if "Worktree: " + wt in lines:
            return lines
    return None


def has_pr_mark(plan: str, root: str) -> bool:
    """Tell if the ticket PLAN.md marks a repo `[pr]`.

    Args:
        plan: The PLAN.md text.
        root: The primary checkout of the repo.

    Returns:
        True if the `# Repos` section has `- [pr] ROOT |`.
    """
    section = re.search(r"^# Repos\n(.*?)(?=^# |\Z)", plan, re.S | re.M)
    line = r"^- \[pr\] " + re.escape(root) + r" \|"
    return bool(section and re.search(line, section.group(1), re.M))


def is_waiting_for_go(path: str) -> bool:
    """Tell if a path is in a coordinated worktree that waits for the user's go.

    Args:
        path: A folder.

    Returns:
        True if the brief of the worktree has a coordinator and the ticket
        PLAN.md does not mark the repo `[pr]`.
    """
    try:
        if not os.path.isdir(path):
            return False
        wt = run("git", "-C", path, "rev-parse", "--show-toplevel")
        common = run(
            "git", "-C", path, "rev-parse", "--path-format=absolute", "--git-common-dir"
        )
        root = re.sub(r"/\.git$", "", common)
        lines = brief_lines(run("sh", os.path.join(HERE, "repo-id.sh"), root), wt)
        if lines is None:
            return False
        coord = [
            x.removeprefix("Coordinator: ")
            for x in lines
            if x.startswith("Coordinator: ")
        ]
        plan = os.path.join(coord[0], "PLAN.md") if coord else ""
        if not plan or not os.path.isfile(plan):
            return False
        return not has_pr_mark(read(plan), root)
    except (OSError, subprocess.CalledProcessError, ValueError):
        return False


def gh_subcommand(args: list[str]) -> list[str]:
    """Remove the global options before a gh subcommand.

    Args:
        args: The gh arguments.

    Returns:
        The arguments from the subcommand.
    """
    while args and args[0].startswith("-"):
        args = args[2:] if args[0] in ("-R", "--repo") else args[1:]
    return args


def git_call(args: list[str], cur: str) -> GitCall:
    """Find the work folder and subcommand of a git command.

    Args:
        args: The git arguments.
        cur: The current folder.

    Returns:
        The folder from `-C` (else cur) and the first argument that is not an option.
    """
    path, i = cur, 0
    while i < len(args) and args[i].startswith("-"):
        if args[i] == "-C" and i + 1 < len(args):
            path, i = resolve(args[i + 1], path), i + 2
        elif args[i] in GIT_OPTS_WITH_VALUE:
            i += 2
        else:
            i += 1
    return GitCall(path, args[i] if i < len(args) else None)


def check_gh(args: list[str], cur: str) -> None:
    """Deny a gh PR command that breaks a rule.

    Args:
        args: The gh arguments.
        cur: The current folder.
    """
    args = gh_subcommand(args)
    if args[:2] == ["pr", "create"]:
        drafts = ("--draft", "-d", "--draft=true")
        if "--draft=false" in args or not any(a in drafts for a in args):
            deny("dev-flow: every PR is a draft. Add --draft.")
        if is_waiting_for_go(cur):
            deny(
                "dev-flow: this worktree is coordinated. "
                "The coordinator opens the draft PR after the user's go."
            )
    elif args[:2] == ["pr", "ready"]:
        deny("dev-flow: only the user marks a PR ready.")


def check(cmd: str, cwd: str) -> None:
    """Deny the command if one of its simple commands breaks a rule.

    Args:
        cmd: The shell command text.
        cwd: The folder of the session, or an empty string.
    """
    cur = cwd or os.getcwd()
    for seg in segments(without_heredocs(cmd)):
        words = list(dropwhile(ASSIGNMENT.match, seg))
        if not words:
            continue
        word, args = os.path.basename(words[0]), words[1:]
        if word == "cd":
            cur = resolve(args[0], cur) if args else os.path.expanduser("~")
        elif word == "gh":
            check_gh(args, cur)
        elif word == "glab":
            if args[:2] == ["mr", "create"] and "--draft" not in args:
                deny("dev-flow: every merge request is a draft. Add --draft.")
        elif word == "git":
            call = git_call(args, cur)
            if call.subcommand == "push" and is_waiting_for_go(call.path):
                deny(
                    "dev-flow: this worktree is coordinated. Push only after the "
                    "user's go for draft PRs, when the ticket PLAN.md marks this "
                    "repo [pr]."
                )


def main() -> None:
    """Read the hook input from stdin and check the Bash command."""
    try:
        data = json.load(sys.stdin)
        cmd = data.get("tool_input", {}).get("command") or ""
        if not re.search(r"push|create|ready", cmd):
            return
        check(cmd, data.get("cwd") or "")
    except (ValueError, AttributeError):
        return


if __name__ == "__main__":
    main()
