import sys, re

src, out_sum, out_det = sys.argv[1:4]
lines = open(src).read().split('\n')
start = next(i for i, l in enumerate(lines) if i > 1700 and re.match(r'^\s*Section 1 – Words\s*$', l))
end = next(i for i, l in enumerate(lines) if i > start and re.match(r'^\s*Part 2 – Dictionary\s*$', l))

NOISE = re.compile(r'^\s*(ASD[- ]STE100 Simplified Technical English|Blank Page|2025-01-15|Issue 9\s+Part 1.*|Page 1-\d+-\d+\s+Part 1.*Issue 9)\s*$')
body = [l.rstrip() for l in lines[start:end] if not NOISE.match(l)]

SEC = re.compile(r'^\s*Section (\d) [–-] (.+?)\s*$')
RULE = re.compile(r'^\s*(?:Rule (\d+\.\d+)|(GR-\d+))\s+(.*)$')
CONT = re.compile(r'^\s{10,}\S')

summary, detail = [], []
mode, cur, seen = None, None, set()
for l in body:
    m = SEC.match(l)
    if m:
        summary.append(f'\n## {m.group(1)} {m.group(2)}')
        detail.append(f'\n# Section {m.group(1)} {m.group(2)}')
        mode, cur, seen = 'sum', None, set()
        continue
    r = RULE.match(l)
    if r:
        rid = 'R' + r.group(1) if r.group(1) else r.group(2)
        if mode == 'sum' and rid in seen:
            mode = 'det'
        if mode == 'sum':
            seen.add(rid)
            cur = [rid, r.group(3)]
            summary.append(cur)
        else:
            cur = [f'## {rid}', r.group(3)]
            detail.append(cur)
        continue
    t = l.strip()
    if cur and t and CONT.match(l):
        cur[1] += ('; ' if t.startswith('- ') else ' ') + t.lstrip('- ')
        continue
    cur = None
    if mode == 'det':
        detail.append(l)

def one(x):
    return f'{x[0]} {re.sub(r"\s+", " ", x[1].replace(":;", ":").replace(".;", ";")).strip()}' if isinstance(x, list) else x

with open(out_sum, 'w') as f:
    f.write('# ASD-STE100 Issue 9 rules. One line per rule. Full text and examples: rules-detail.md\n')
    f.write('\n'.join(one(x) for x in summary) + '\n')

text = '\n'.join(('\n' + one(x)) if isinstance(x, list) else x for x in detail)
with open(out_det, 'w') as f:
    f.write('# ASD-STE100 Issue 9 rules, full text\n' + re.sub(r'\n{3,}', '\n\n', text).strip('\n') + '\n')
