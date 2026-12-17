import sys, re, csv
from collections import defaultdict

src, out = sys.argv[1], sys.argv[2]
pages = defaultdict(list)
for r in csv.DictReader(open(src), delimiter='\t', quoting=csv.QUOTE_NONE):
    if r['level'] == '5':
        pages[int(r['page_num'])].append((float(r['left']), float(r['top']), r['text']))

POS = r'(n|v|adj|adv|pron|art|prep|conj|prefix)'
ENTRY = re.compile(r'^(.+?) \(' + POS + r'\)(.*)$')

start = min(p for p, ws in pages.items() if any(t == 'abaft' and x < 120 for x, y, t in ws))
entries, cur, sub, other = [], None, None, False

def lines_of(words):
    words.sort(key=lambda w: (w[1], w[0]))
    out = []
    for x, y, t in words:
        if out and abs(out[-1][0] - y) < 3:
            out[-1][1].append((x, t))
        else:
            out.append([y, [(x, t)]])
    return [(y, ' '.join(t for _, t in sorted(ws)), min(x for x, _ in ws)) for y, ws in out]

for p in sorted(pages):
    if p < start:
        continue
    ws = pages[p]
    hdr = {t: x for x, y, t in ws if y < 85 and t in ('Word', 'Approved', 'STE', 'Non-STE')}
    if len(hdr) < 4:
        continue
    b = [hdr['Approved'] - 6, hdr['STE'] - 6, hdr['Non-STE'] - 6]
    cols = [[], [], [], []]
    for x, y, t in ws:
        if y < 88 or y > 720 or (t == 'Page' and any(w[2] == 'Blank' and abs(w[1] - y) < 2 for w in ws)) or t == 'Blank':
            continue
        cols[sum(x >= v for v in b)].append((x, y, t))
    rows = []
    for c in range(1, 4):
        for y, txt, _ in lines_of(cols[c]):
            rows.append((y, c, txt))
    margin = hdr['Word']
    blocks = []
    for y, txt, x in lines_of(cols[0]):
        if blocks and (x > margin + 2 or y - blocks[-1]['last'] <= 14):
            b0 = blocks[-1]
            b0['txt'] += ('' if re.search(r'[A-Za-z]-$', b0['txt']) else ' ') + txt
            b0['last'] = y
        else:
            blocks.append({'y': y, 'last': y, 'txt': txt})
    for bl in blocks:
        rows.append((bl['y'] - 6, 0, bl['txt']))
    rows.sort()
    if sub:
        sub['c1y'] = sub['maxy'] = -100
        sub['gap'] = [None, None, None]
    last_c1 = None
    for y, c, txt in rows:
        if c == 0:
            m = ENTRY.match(txt)
            w, pos, rest = (m.group(1), m.group(2), m.group(3)) if m else (txt, '', '')
            cur = {'word': w, 'pos': pos, 'col1': [rest.strip(' ,')], 'subs': []}
            entries.append(cur)
            sub = None
            other = False
            continue
        if cur is None:
            continue
        if c == 1 and (txt.startswith('For other') or txt == 'meanings, use:'):
            other = True
            continue
        if c == 1:
            if sub is None or (y - sub['c1y'] > 14 and y > sub['maxy'] + 4):
                sub = {'c': [['Other meaning, use:'] if other else [], [], []], 'c1y': y, 'maxy': y, 'gap': [None, None, None]}
                cur['subs'].append(sub)
            sub['c1y'] = y
        if sub is None:
            sub = {'c': [[], [], []], 'c1y': y, 'maxy': y, 'gap': [None, None, None]}
            cur['subs'].append(sub)
        k = c - 1
        prev = sub['gap'][k]
        if prev is not None and y - prev > 16 and sub['c'][k]:
            sub['c'][k].append('|')
        sub['c'][k].append(txt)
        sub['gap'][k] = y
        sub['maxy'] = max(sub['maxy'], y)

def j(parts):
    s = ' '.join(parts)
    s = re.sub(r'\s*\|\s*', ' | ', s)
    s = re.sub(r'(\w)- (\w)', r'\1-\2', s)
    return re.sub(r'\s+', ' ', s).strip(' |')

with open(out, 'w') as f:
    f.write('word\tpos\tstatus\tforms\tmeaning_or_alt\tste_example\tnon_ste_example\n')
    for e in entries:
        st = 'A' if e['word'].upper() == e['word'] else 'N'
        forms = j(e['col1'])
        if ',' not in forms and re.fullmatch(r"[A-Z'-]+( [A-Z'-]+)+", forms):
            forms = ', '.join(forms.split())
        for s in e['subs'] or [{'c': [[], [], []]}]:
            f.write('\t'.join([e['word'].lower(), e['pos'], st, forms] + [j(x) for x in s['c']]) + '\n')
print(len(entries), 'entries', file=sys.stderr)
