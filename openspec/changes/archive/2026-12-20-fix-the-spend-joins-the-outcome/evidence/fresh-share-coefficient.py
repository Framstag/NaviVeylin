#!/usr/bin/env python3
"""Fresh-share coefficient over the loop's archive JSON (`tools/loop-spend.py --json`).

Usage: python3 openspec/changes/archive/<date>-fix-the-spend-joins-the-outcome/evidence/fresh-share-coefficient.py <archive.json>

The archive JSON is produced by:
    python3 tools/loop-spend.py --items .pi/issue-loop/items --json > <archive.json>
"""
import json
import math
import statistics
import sys

with open(sys.argv[1], encoding='utf-8') as fh:
    data = json.load(fh)

rows = []
for it in data['perItem']:
    billed = it['tok'] + it['out']
    if billed <= 0:
        continue
    fresh = it['inp'] + it['out']
    rows.append(dict(issue=it['issue'], result=it.get('result') or 'unknown',
                     attempts=it.get('attempts') or 0,
                     share=fresh / billed, done=1.0 if it.get('result') == 'done' else 0.0))

n = len(rows)
shares = [r['share'] for r in rows]
dones = [r['done'] for r in rows]
mean_s = sum(shares) / n
mean_d = sum(dones) / n
num = sum((s - mean_s) * (d - mean_d) for s, d in zip(shares, dones))
den = math.sqrt(sum((s - mean_s) ** 2 for s in shares) * sum((d - mean_d) ** 2 for d in dones))
r = num / den if den else 0.0

med = statistics.median(shares)
lo = [x for x in rows if x['share'] < med]
hi = [x for x in rows if x['share'] >= med]
p_lo = sum(x['done'] for x in lo) / len(lo)
p_hi = sum(x['done'] for x in hi) / len(hi)
p = sum(dones) / n
se = math.sqrt(p * (1 - p) * (1 / len(lo) + 1 / len(hi)))

print(f'items n={n} done={mean_d * 100:.1f}% mean_fresh_share={mean_s * 100:.3f}%')
print(f'pearson r(fresh share, done) = {r:.3f}')
print(f'median={med * 100:.2f}% below n={len(lo)} mean={sum(x["share"] for x in lo) / len(lo) * 100:.2f}% done={p_lo * 100:.1f}%')
print(f'above n={len(hi)} mean={sum(x["share"] for x in hi) / len(hi) * 100:.2f}% done={p_hi * 100:.1f}%')
print(f'gap={(p_lo - p_hi) * 100:.1f} points; one standard error={se * 100:.1f} points; z={abs(p_lo - p_hi) / se:.1f}')

for result in ('done', 'blocked', 'cut', 'skipped', 'unknown', 'falsified'):
    rs = [x for x in rows if x['result'] == result]
    if not rs:
        continue
    print(f'per item {result:10} n={len(rs):3} mean_fresh_share={sum(x["share"] for x in rs) / len(rs) * 100:.1f}%'
          + f' mean_attempts={sum(x["attempts"] for x in rs) / len(rs):.2f}')
