"""Test lint.py against a small fixture dictionary, not the STE data."""

import os
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))

FIXTURE = """word	pos	status	forms	meaning_or_alt	ste_example	non_ste_example
a	art	A		Function word
be	v	A	IS, WAS, (also ARE, WERE) No other verb forms.	To occur
can	v	A	CAN, COULD No other verb forms.	To be able
able	adj	N		CAN (v)
check	n	A		Procedure
check	v	N		MAKE SURE (v)
due to	prep	N		BECAUSE OF (prep)
make sure	v	A	MAKES SURE, MADE SURE, MADE SURE	To be certain
remove	v	A	REMOVES, REMOVED, REMOVED	To take away
screw	n	A		Fastener
the	art	A		Function word
utilize	v	N		USE (v)
file	v	N		REMOVE (v) (WITH A FILE (TN)
flaw	n	N		DEFECT (TN)
you	pron	A		The reader
"""


type Found = set[tuple[str, ...]]


def lint(
    text: str, *args: str, terms: str | None = None, profile: str | None = None
) -> tuple[int, Found, str]:
    """Run lint.py on a text with the fixture dictionary.

    Args:
        text: The text to lint.
        *args: More arguments for lint.py.
        terms: The text of a repo dictionary, or None.
        profile: The text of a profile dictionary, or None.

    Returns:
        The exit code, the (line, kind, word) of each finding, and the output.
    """
    with tempfile.TemporaryDirectory() as d:
        with open(os.path.join(d, "dictionary.tsv"), "w") as f:
            f.write(FIXTURE)
        with open(os.path.join(d, "rules.md"), "w") as f:
            f.write("# rules\nR8.1 No semicolons.\nR4.2 Write in full.\n")
        for name, body in (("repo.tsv", terms), ("profile.tsv", profile)):
            if body:
                with open(os.path.join(d, name), "w") as f:
                    f.write(body)
        if profile:
            args = ("--terms", os.path.join(d, "profile.tsv"), *args)
        if terms:
            args = (*args, "--terms", os.path.join(d, "repo.tsv"))
        p = subprocess.run(
            [sys.executable, "-I", os.path.join(HERE, "lint.py"), "--data", d, *args],
            input=text,
            capture_output=True,
            text=True,
        )
    rows = {tuple(row.split("\t")[:3]) for row in p.stdout.splitlines()}
    return p.returncode, rows, p.stdout


def test() -> None:
    """Test the findings of lint.py."""
    code, rows, out = lint("Utilize the screws.\n")
    assert ("1", "not-approved", "utilize") in rows, out
    assert "not approved as v: USE (v)" in out, out
    assert not any(r[2] == "screws" for r in rows), out
    assert code == 1

    code, rows, out = lint("Remove the screw; it is able to fall.\n")
    assert ("1", "semicolon", ";") in rows, out
    assert ("1", "not-approved", "able") in rows, out
    assert ("1", "unknown", "fall") in rows, out
    assert not any(r[2] in ("is", "remove") for r in rows), out

    _, rows, out = lint("You utilized it.\nDue to the screw, make sure.\n")
    assert ("1", "not-approved", "utilized") in rows, out
    assert ("2", "not-approved", "due to") in rows, out
    assert not any(r[2] in ("make", "sure", "make sure") for r in rows), out

    _, rows, out = lint("Removing the screw.\nYou can't.\nCheck the screw.\n")
    assert ("1", "form", "removing") in rows, out
    assert ("2", "contraction", "can't") in rows, out
    assert ("3", "pos", "check") in rows, out

    long = " ".join(["screw"] * 24) + " (a b c d).\n"
    _, rows, out = lint(long, "--max-words", "25")
    assert not any(r[1] == "long" for r in rows), out
    _, rows, out = lint(long, "--max-words", "24")
    assert ("1", "long", "25 words") in rows, out
    _, rows, out = lint("**DESCRIPTION**\n" + long, "--max-words", "25")
    assert not any(r[1] == "long" for r in rows), out
    _, rows, out = lint("**DESCRIPTION**\n" + long, "--max-words", "24")
    assert ("2", "long", "25 words") in rows, out

    _, rows, out = lint("```markdown\nUtilize the screw.\n```\n```sh\nutilize\n```\n")
    assert ("2", "not-approved", "utilize") in rows, out
    assert not any(r[0] == "5" for r in rows), out

    _, rows, out = lint(
        "- Verify that you utilize the screw. TBD\n",
        "--ignore",
        "Verify that",
        "--ignore",
        "TBD",
    )
    assert ("1", "not-approved", "utilize") in rows, out
    assert not any(r[2] in ("verify", "that", "tbd") for r in rows), out

    code, rows, out = lint(
        "The `fooBar` API-123 screw.\n```\nutilize\n```\n"
        "See https://x.io/utilize now.\n"
    )
    assert not any(r[2] in ("fooBar", "foobar", "utilize", "api") for r in rows), out
    assert code == 0 or all(r[1] == "unknown" for r in rows), out

    _, rows, out = lint("---\nname: utilize\n---\nUtilize it.\n")
    assert ("4", "not-approved", "utilize") in rows, out
    assert not any(r[0] == "2" for r in rows), out

    _, rows, out = lint("File the defect.\n")
    assert ("1", "tn-only", "file") in rows, out
    assert not any(r[2] == "defect" for r in rows), out

    head = "word\tpos\tstatus\tuse_instead\tnote\n"
    terms = head + (
        "endpoint\tn\tTN\t\t\nfile\tv\tTV\t\t\nscrew\tn\tN\tBOLT (TN)\told name\n"
    )
    _, rows, out = lint("File the endpoints. Remove the screw.\n", terms=terms)
    assert not any(r[2] in ("file", "endpoints") for r in rows), out
    assert ("1", "not-approved", "screw") in rows, out
    assert "BOLT (TN) (repo dictionary: old name)" in out, out
    _, rows, out = lint(
        "The job runs the endpoint.\n",
        profile=head + "job\tn\tTN\t\t\nendpoint\tn\tTN\t\t\n",
        terms=head + "job\tn\tN\tTASK (n)\t\n",
    )
    assert not any(r[2] == "endpoint" for r in rows), out
    assert ("1", "not-approved", "job") in rows and "TASK (n)" in out, out
    # A word with a digit, such as S3, is one word, so a phrase that holds it can match
    bucket = head + "s3 bucket\tn\tTN\t\t\nbucket\tn\tN\tS3 bucket\t\n"
    _, rows, out = lint("Remove the S3 bucket.\n", profile=bucket)
    assert not any(r[2] in ("bucket", "s3 bucket", "s") for r in rows), out
    _, rows, out = lint("Remove the bucket.\n", profile=bucket)
    assert ("1", "not-approved", "bucket") in rows and "S3 bucket" in out, out
    # A phrase cannot match past the end of a line, so the last word gets its own check
    valve = head + "check valve\tn\tTN\t\t\n"
    _, rows, out = lint("Remove the check\nvalve.\n", profile=valve)
    assert ("1", "pos", "check") in rows, out
    _, rows, out = lint("Remove the check valve.\n", profile=valve)
    assert not any(r[2] in ("check", "check valve") for r in rows), out
    _, rows, out = lint("Remove the screw.\n", "--terms", "/nonexistent.tsv")
    assert not rows, out

    _, _, out = lint("Utilize the screw; now.\n", "--explain")
    assert "entry\tutilize\tv\tN\t\tUSE (v)" in out, out
    assert "rule\tR8.1 No semicolons." in out, out
    assert not any(row.startswith("entry\tscrew") for row in out.splitlines()), out


if __name__ == "__main__":
    test()
    print("ok")
