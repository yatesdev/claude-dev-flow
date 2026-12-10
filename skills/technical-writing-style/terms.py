import argparse
import os
import shutil
import sys
import tempfile

HEADER = ['word', 'pos', 'status', 'use_instead', 'note']
STATUS = ('TN', 'TV', 'N')


def read(path):
    if not os.path.exists(path):
        return []
    with open(path) as f:
        rows = [l.rstrip('\n').split('\t') for l in f if l.strip()]
    return [r + [''] * (len(HEADER) - len(r)) for r in rows[1:]]


def write(path, rows, backup):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    fd, tmp = tempfile.mkstemp(dir=os.path.dirname(path))
    with os.fdopen(fd, 'w') as f:
        for r in [HEADER] + sorted(rows):
            f.write('\t'.join(r) + '\n')
    os.replace(tmp, path)
    if backup:
        os.makedirs(os.path.dirname(backup), exist_ok=True)
        shutil.copyfile(path, backup)


def main():
    ap = argparse.ArgumentParser(description='Edit a repo dictionary for the STE lint.')
    ap.add_argument('--file', required=True)
    ap.add_argument('--backup')
    sub = ap.add_subparsers(dest='cmd', required=True)
    add = sub.add_parser('add')
    add.add_argument('word')
    add.add_argument('pos')
    add.add_argument('status', choices=STATUS)
    add.add_argument('use_instead', nargs='?', default='')
    add.add_argument('note', nargs='?', default='')
    rm = sub.add_parser('remove')
    rm.add_argument('word')
    rm.add_argument('pos', nargs='?')
    sub.add_parser('list')
    a = ap.parse_args()

    rows = read(a.file)
    if a.cmd == 'list':
        for r in rows:
            print('\t'.join(r))
        return
    if a.cmd == 'add':
        if a.status == 'N' and not a.use_instead:
            sys.exit('status N needs use_instead')
        word = a.word.strip().lower()
        if '\t' in ''.join([word, a.pos, a.use_instead, a.note]):
            sys.exit('fields cannot contain tabs')
        rows = [r for r in rows if (r[0], r[1]) != (word, a.pos)]
        rows.append([word, a.pos, a.status, a.use_instead, a.note])
    else:
        word = a.word.strip().lower()
        left = [r for r in rows if not (r[0] == word and a.pos in (None, r[1]))]
        if len(left) == len(rows):
            sys.exit(f'{word} is not in {a.file}')
        rows = left
    write(a.file, rows, a.backup)
    print(f'{a.cmd}: {word} ({len(rows)} terms)')


if __name__ == '__main__':
    main()
