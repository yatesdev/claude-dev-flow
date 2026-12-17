import argparse
import csv
import os
import re
import sys
from collections import defaultdict

TN = re.compile(r"([A-Za-z][A-Za-z -]*?) \((?:TN|TV)\)")
FORM = re.compile(r"\b[A-Z][A-Z'-]*(?: [A-Z][A-Z'-]*)*\b")
WORD = re.compile(r"[A-Za-z][A-Za-z'’-]*[A-Za-z]|[A-Za-z]")
CONTRACTION = re.compile(r"(n't|'re|'ll|'ve|'m|'d)$")
SKIP = re.compile(r'`[^`]*`|https?://\S+|\]\([^)]*\)|\b[A-Z][A-Z0-9]+-\d+\b|\S*/\S*')
HEADING = re.compile(r'^\s*\*\*[^*]+\*\*:?\s*$')
BADPOS = defaultdict(set)
PROSE = ('markdown', 'md', 'text', 'txt')
LIST = re.compile(r'^\s*([-*+]|\d+[.)]|#+)\s')
SUFFIXES = [('ies', 'y'), ('es', ''), ('s', ''), ('ied', 'y'), ('ed', ''), ('ed', 'e'), ('d', ''), ('ing', ''), ('ing', 'e')]


def keys(word):
    m = re.match(r'^(.*?)\s*\((.*?)\s*\)$', word)
    if not m:
        return [word]
    head, inner = m.group(1), m.group(2)
    if inner.startswith('or '):
        return [head, inner[3:]]
    if head in inner.split():
        return [inner]
    return [head, f'{head} {inner}']


def load(data):
    ok, bad, forms, tech = defaultdict(set), defaultdict(list), set(), set()
    with open(os.path.join(data, 'dictionary.tsv')) as f:
        for r in csv.DictReader(f, delimiter='\t', quoting=csv.QUOTE_NONE):
            for k in keys(r['word']):
                if r['status'] == 'A':
                    ok[k].add(r['pos'])
                    forms.update(x.lower() for x in FORM.findall(r['forms']))
                else:
                    BADPOS[k].add(r['pos'])
                    if r['meaning_or_alt'] and r['meaning_or_alt'] not in bad[k]:
                        bad[k].append(r['meaning_or_alt'])
            for t in TN.findall(r['meaning_or_alt']):
                ws = t.lower().split()
                tech.update(' '.join(ws[i:]) for i in range(len(ws)))
    for f in forms:
        ok.setdefault(f, set())
    for t in tech:
        if t in bad and t not in ok:
            bad[t] = [f'only as a technical noun or verb (R1.5, R1.12); else'] + bad[t]
        else:
            ok.setdefault(t, set())
    return ok, bad


def load_terms(path, ok, bad):
    with open(path) as f:
        for r in csv.DictReader(f, delimiter='\t', quoting=csv.QUOTE_NONE):
            w = r['word'].lower()
            if r['status'] in ('TN', 'TV'):
                ok[w].add(r['status'])
                bad.pop(w, None)
            elif r['status'] == 'N':
                ok.pop(w, None)
                BADPOS[w] = {r['pos']}
                bad[w] = [f"{r['use_instead']} (repo dictionary{': ' + r['note'] if r.get('note') else ''})"]


def na(w, bad):
    pos = ', '.join(sorted(p for p in BADPOS[w] if p))
    return (f'not approved as {pos}: ' if pos else '') + ' / '.join(bad[w])


def check_word(w, ok, bad):
    if w in ok:
        if w in bad:
            return 'pos', f"approved only as {', '.join(sorted(ok[w]))}; else {' / '.join(bad[w])}"
        return None
    if w in bad:
        if bad[w][0].startswith('only as a technical'):
            return 'tn-only', bad[w][0] + ' ' + ' / '.join(bad[w][1:])
        return 'not-approved', na(w, bad)
    stems = [(w[:-len(s)] + r, s) for s, r in SUFFIXES if w.endswith(s) and len(w) - len(s) >= 2]
    stems += [(w[:-3], 'ed') for _ in [0] if w.endswith('ed') and len(w) > 4 and w[-3] == w[-4]]
    stems += [(w[:-4], 'ing') for _ in [0] if w.endswith('ing') and len(w) > 5 and w[-4] == w[-5]]
    for stem, s in stems:
        if stem in bad and stem not in ok:
            return 'not-approved', na(stem, bad)
    for stem, s in stems:
        if stem in ok:
            return None if s in ('s', 'es', 'ies') else ('form', f'not a listed form of {stem.upper()} (R1.4, R3.5)')
    if '-' in w:
        return None if all(check_word(p, ok, bad) is None for p in w.split('-') if p) else ('unknown', '')
    return 'unknown', 'technical noun or verb? else not in dictionary'


def lint(lines, ok, bad, max_words, ignore=()):
    out = []
    phrases = sorted((k for k in list(ok) + list(bad) if ' ' in k), key=lambda k: -len(k.split()))
    fence, count, start = None, 0, None

    def close():
        nonlocal count, start
        if count > max_words:
            out.append((start, 'long', f'{count} words', f'max {max_words} (R5.1, R6.3)'))
        count, start = 0, None

    for n, raw in enumerate(lines, 1):
        if raw.lstrip().startswith('```'):
            if fence:
                fence = None
            else:
                fence = 'prose' if raw.strip()[3:].strip().lower() in PROSE else 'code'
            close()
            continue
        if fence == 'code':
            continue
        line = SKIP.sub(' ', raw)
        heading = HEADING.match(line)
        if not line.strip() or LIST.match(line) or line.lstrip().startswith('|') or heading:
            close()
        for m in re.finditer(r'\([^)]*\)|\S+', line):
            tok = m.group()
            if re.search(r'[A-Za-z0-9]', tok):
                count += 1
                start = start or n
            if re.search(r'[.!?:]["\')\]]*$', tok):
                close()
        if heading:
            close()
        if ';' in line:
            out.append((n, 'semicolon', ';', 'no semicolons (R8.1)'))
        for p in ignore:
            line = re.sub(re.escape(p), ' ', line, flags=re.I)
        words = [(m.group().replace('’', "'"), m.start()) for m in WORD.finditer(line)]
        i = 0
        while i < len(words):
            w = words[i][0]
            low = w.lower()
            hit = None
            for p in phrases:
                size = len(p.split())
                if ' '.join(x.lower() for x, _ in words[i:i + size]) == p:
                    hit = p
                    break
            if hit:
                if hit in bad and hit not in ok:
                    out.append((n, 'not-approved', hit, na(hit, bad)))
                i += len(hit.split())
                continue
            i += 1
            if CONTRACTION.search(low):
                out.append((n, 'contraction', low, 'write in full (R4.2)'))
                continue
            low = re.sub(r"'s$", '', low)
            if (w.isupper() and len(w) > 1) or re.search(r'[a-z][A-Z]', w):
                continue
            r = check_word(low, ok, bad)
            if r:
                out.append((n, r[0], low, r[1]))
    close()
    return out


def explain(data, rows):
    words = {r[2] for r in rows if r[1] in ('not-approved', 'pos', 'tn-only')}
    with open(os.path.join(data, 'dictionary.tsv')) as f:
        for line in f:
            if line.split('\t', 1)[0].lower() in words:
                print('entry\t' + line.rstrip('\n'))
    codes = {c for r in rows for c in re.findall(r'R\d+\.\d+', r[3])}
    path = os.path.join(data, 'rules.md')
    if codes and os.path.exists(path):
        with open(path) as f:
            for line in f:
                if line.split(' ', 1)[0] in codes:
                    print('rule\t' + line.rstrip('\n'))


def main():
    ap = argparse.ArgumentParser(description='Lint prose against ASD-STE100.')
    ap.add_argument('--data', required=True)
    ap.add_argument('--terms', action='append', default=[],
                    help='profile or repo dictionary; repeatable, a later file overrides; a missing file is skipped')
    ap.add_argument('--max-words', type=int, default=25)
    ap.add_argument('--ignore', action='append', default=[], help='phrase the house style requires; repeatable')
    ap.add_argument('--explain', action='store_true',
                    help='after the results, print the dictionary entries and rule lines that they cite')
    ap.add_argument('file', nargs='?')
    a = ap.parse_args()
    ok, bad = load(a.data)
    for t in a.terms:
        if os.path.exists(t):
            load_terms(t, ok, bad)
    text = open(a.file).read() if a.file else sys.stdin.read()
    lines = text.splitlines()
    if lines and lines[0] == '---' and '---' in lines[1:]:
        end = lines.index('---', 1)
        lines = [''] * (end + 1) + lines[end + 1:]
    seen, rows = set(), []
    for r in lint(lines, ok, bad, a.max_words, a.ignore):
        if r not in seen:
            seen.add(r)
            rows.append(r)
    for r in sorted(rows, key=lambda r: r[0]):
        print('\t'.join(map(str, r)))
    if a.explain:
        explain(a.data, rows)
    sys.exit(1 if any(r[1] != 'unknown' for r in rows) else 0)


if __name__ == '__main__':
    main()
