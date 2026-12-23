"""Test terms.py, the CLI that edits a repo or profile dictionary."""

import os
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
HEAD = "word\tpos\tstatus\tuse_instead\tnote\n"


def terms(*args: str) -> subprocess.CompletedProcess[str]:
    """Run terms.py.

    Args:
        *args: The arguments for terms.py.

    Returns:
        The completed process, with stdout and stderr as text.
    """
    return subprocess.run(
        [sys.executable, "-I", os.path.join(HERE, "terms.py"), *args],
        capture_output=True,
        text=True,
    )


def read(path: str) -> str:
    """Read a file.

    Args:
        path: The path of the file.

    Returns:
        The text of the file.
    """
    with open(path) as f:
        return f.read()


def test() -> None:
    """Test add, replace, remove, list, the errors, and the backup copy."""
    with tempfile.TemporaryDirectory() as d:
        f = os.path.join(d, "a", "repo-dictionary.tsv")
        b = os.path.join(d, "bak", "r.tsv")
        opts = ("--file", f, "--backup", b)

        p = terms(*opts, "add", " Endpoint ", "n", "TN")
        assert p.returncode == 0 and p.stdout == "add: endpoint (1 terms)\n", p
        assert read(f) == HEAD + "endpoint\tn\tTN\t\t\n"
        assert read(b) == read(f)

        assert terms(*opts, "add", "leverage", "v", "TV").returncode == 0
        p = terms(*opts, "add", "leverage", "v", "N", "USE (v)", "old")
        assert p.stdout == "add: leverage (2 terms)\n", p
        assert terms(*opts, "add", "leverage", "n", "TN").returncode == 0
        assert terms(*opts, "add", "api", "n", "TN").returncode == 0
        want = HEAD + (
            "api\tn\tTN\t\t\n"
            "endpoint\tn\tTN\t\t\n"
            "leverage\tn\tTN\t\t\n"
            "leverage\tv\tN\tUSE (v)\told\n"
        )
        assert read(f) == want and read(b) == want, read(f)

        p = terms(*opts, "add", "utilize", "v", "N")
        assert p.returncode == 1 and p.stderr == "status N needs use_instead\n", p
        p = terms(*opts, "add", "a\tb", "v", "TV")
        assert p.returncode == 1 and p.stderr == "fields cannot contain tabs\n", p
        assert read(f) == want

        p = terms("--file", f, "list")
        assert p.returncode == 0 and p.stdout == want.removeprefix(HEAD), p

        p = terms(*opts, "remove", "Leverage", "v")
        assert p.stdout == "remove: leverage (3 terms)\n", p
        assert "leverage\tn\tTN" in read(f) and "leverage\tv" not in read(f)
        p = terms(*opts, "remove", "endpoint")
        assert p.stdout == "remove: endpoint (2 terms)\n", p
        assert terms(*opts, "add", "leverage", "v", "TV").returncode == 0
        p = terms(*opts, "remove", "leverage")
        assert p.stdout == "remove: leverage (1 terms)\n", p
        assert read(f) == HEAD + "api\tn\tTN\t\t\n" and read(b) == read(f)

        p = terms(*opts, "remove", "endpoint")
        assert p.returncode == 1 and p.stderr == f"endpoint is not in {f}\n", p
        p = terms(*opts, "remove", "api", "v")
        assert p.returncode == 1 and p.stderr == f"api is not in {f}\n", p

        missing = os.path.join(d, "none.tsv")
        p = terms("--file", missing, "list")
        assert p.returncode == 0 and p.stdout == "", p
        assert not os.path.exists(missing)


if __name__ == "__main__":
    test()
    print("ok")
