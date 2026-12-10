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


def lint(text, *args):
    with tempfile.TemporaryDirectory() as d:
        with open(os.path.join(d, 'dictionary.tsv'), 'w') as f:
            f.write(FIXTURE)
        p = subprocess.run(
            [sys.executable, '-I', os.path.join(HERE, 'lint.py'), '--data', d, *args],
            input=text, capture_output=True, text=True,
        )
    rows = {tuple(l.split('\t')[:3]) for l in p.stdout.splitlines()}
    return p.returncode, rows, p.stdout


def test():
    code, rows, out = lint('Utilize the screws.\n')
    assert ('1', 'not-approved', 'utilize') in rows, out
    assert 'USE (v)' in out, out
    assert not any(r[2] == 'screws' for r in rows), out
    assert code == 1

    code, rows, out = lint('Remove the screw; it is able to fall.\n')
    assert ('1', 'semicolon', ';') in rows, out
    assert ('1', 'not-approved', 'able') in rows, out
    assert ('1', 'unknown', 'fall') in rows, out
    assert not any(r[2] in ('is', 'remove') for r in rows), out

    _, rows, out = lint('You utilized it.\nDue to the screw, make sure.\n')
    assert ('1', 'not-approved', 'utilized') in rows, out
    assert ('2', 'not-approved', 'due to') in rows, out
    assert not any(r[2] in ('make', 'sure', 'make sure') for r in rows), out

    _, rows, out = lint('Removing the screw.\nYou can\'t.\nCheck the screw.\n')
    assert ('1', 'form', 'removing') in rows, out
    assert ('2', 'contraction', "can't") in rows, out
    assert ('3', 'pos', 'check') in rows, out

    long = ' '.join(['screw'] * 24) + ' (a b c d).\n'
    _, rows, out = lint(long, '--max-words', '25')
    assert not any(r[1] == 'long' for r in rows), out
    _, rows, out = lint(long, '--max-words', '24')
    assert ('1', 'long', '25 words') in rows, out

    code, rows, out = lint('The `fooBar` API-123 screw.\n```\nutilize\n```\nSee https://x.io/utilize now.\n')
    assert not any(r[2] in ('fooBar', 'foobar', 'utilize', 'api') for r in rows), out
    assert code == 0 or all(r[1] == 'unknown' for r in rows), out

    _, rows, out = lint('---\nname: utilize\n---\nUtilize it.\n')
    assert ('4', 'not-approved', 'utilize') in rows, out
    assert not any(r[0] == '2' for r in rows), out

    _, rows, out = lint('File the defect.\n')
    assert ('1', 'tn-only', 'file') in rows, out
    assert not any(r[2] == 'defect' for r in rows), out


if __name__ == '__main__':
    test()
    print('ok')
