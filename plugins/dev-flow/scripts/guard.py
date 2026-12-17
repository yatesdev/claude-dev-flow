import glob
import json
import os
import re
import shlex
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
SEP = set(";&|()")


def deny(reason):
    print(json.dumps({"hookSpecificOutput": {"hookEventName": "PreToolUse",
                                             "permissionDecision": "deny", "permissionDecisionReason": reason}}))
    sys.exit(0)


def without_heredocs(text):
    out, delim = [], None
    for line in text.split("\n"):
        if delim is not None:
            if line.strip() == delim:
                delim = None
            continue
        out.append(line)
        m = re.search(r"<<-?\s*['\"]?([A-Za-z0-9_]+)['\"]?", line)
        if m:
            delim = m.group(1)
    return "\n".join(out)


def segments(text):
    # A newline inside quotes becomes ";" inside a quoted word, which is harmless.
    lex = shlex.shlex(text.replace("\n", ";"), posix=True, punctuation_chars=";&|()")
    lex.whitespace_split = True
    seg = []
    for tok in lex:
        if tok and set(tok) <= SEP:
            if seg:
                yield seg
            seg = []
        else:
            seg.append(tok)
    if seg:
        yield seg


def resolve(path, base):
    path = os.path.expanduser(path)
    return path if os.path.isabs(path) else os.path.join(base, path)


def git(path, *args):
    return subprocess.run(["git", "-C", path, *args], capture_output=True, text=True, check=True).stdout.strip()


def waits_for_go(path):
    """True if path is in a coordinated worktree whose repo is not yet [pr] in the ticket PLAN.md."""
    try:
        if not os.path.isdir(path):
            return False
        wt = git(path, "rev-parse", "--show-toplevel")
        root = re.sub(r"/\.git$", "", git(path, "rev-parse", "--path-format=absolute", "--git-common-dir"))
        rid = subprocess.run(["sh", os.path.join(HERE, "repo-id.sh"), root], capture_output=True, text=True, check=True).stdout.strip()
        data = os.environ.get("XDG_DATA_HOME") or os.path.expanduser("~/.local/share")
        for brief in glob.glob(os.path.join(data, "claude-dev-flow", "briefs", rid, "*.md")):
            lines = open(brief).read().splitlines()
            if "Worktree: " + wt not in lines:
                continue
            coord = [x[len("Coordinator: "):] for x in lines if x.startswith("Coordinator: ")]
            plan = os.path.join(coord[0], "PLAN.md") if coord else ""
            if not plan or not os.path.isfile(plan):
                return False
            section = re.search(r"^# Repos\n(.*?)(?=^# |\Z)", open(plan).read(), re.S | re.M)
            return not (section and re.search(r"^- \[pr\] " + re.escape(root) + r" \|", section.group(1), re.M))
        return False
    except (OSError, subprocess.CalledProcessError, ValueError):
        return False


def check(cmd, cwd):
    cur = cwd or os.getcwd()
    for seg in segments(without_heredocs(cmd)):
        while seg and re.match(r"^[A-Za-z_][A-Za-z0-9_]*=", seg[0]):
            seg = seg[1:]
        if not seg:
            continue
        word, args = os.path.basename(seg[0]), seg[1:]
        if word == "cd":
            cur = resolve(args[0], cur) if args else os.path.expanduser("~")
        elif word == "gh":
            while args and args[0].startswith("-"):
                args = args[2:] if args[0] in ("-R", "--repo") else args[1:]
            if args[:2] == ["pr", "create"]:
                if "--draft=false" in args or not any(a in ("--draft", "-d", "--draft=true") for a in args):
                    deny("dev-flow: every PR is a draft. Add --draft.")
                if waits_for_go(cur):
                    deny("dev-flow: this worktree is coordinated. The coordinator opens the draft PR after the user's go.")
            elif args[:2] == ["pr", "ready"]:
                deny("dev-flow: only the user marks a PR ready.")
        elif word == "glab":
            if args[:2] == ["mr", "create"] and "--draft" not in args:
                deny("dev-flow: every merge request is a draft. Add --draft.")
        elif word == "git":
            path, i = cur, 0
            while i < len(args) and args[i].startswith("-"):
                if args[i] == "-C" and i + 1 < len(args):
                    path, i = resolve(args[i + 1], path), i + 2
                elif args[i] in ("-c", "--git-dir", "--work-tree", "--namespace"):
                    i += 2
                else:
                    i += 1
            if i < len(args) and args[i] == "push" and waits_for_go(path):
                deny("dev-flow: this worktree is coordinated. Push only after the user's go for draft PRs, "
                     "when the ticket PLAN.md marks this repo [pr].")


def main():
    try:
        data = json.load(sys.stdin)
        cmd = data.get("tool_input", {}).get("command") or ""
        if not re.search(r"push|create|ready", cmd):
            return
        check(cmd, data.get("cwd") or "")
    except (ValueError, AttributeError):
        return


main()
