#!/usr/bin/env bash
# Directed SCCs of the same-package reference graph of com.naviveylin.core's root files.
set -uo pipefail
cd "$(dirname "$0")/core/src/main/java/com/naviveylin/core" || exit 1
DECL='^(public |internal |private |protected |abstract |open |sealed |data |value |annotation |expect |actual |external |inline |suspend |operator |const |lateinit )*(class|interface|object|enum class|fun interface|typealias|fun|val|var)[[:space:]]+[A-Za-z_][A-Za-z0-9_]*'
: > /tmp/e.tsv
: > /tmp/o.tsv
for f in *.kt; do
  while IFS= read -r t; do [ -n "$t" ] && printf '%s\t%s\n' "$t" "$f" >> /tmp/o.tsv; done \
    < <(grep -oE "$DECL" "$f" | sed -E 's/.*[[:space:]]([A-Za-z_][A-Za-z0-9_]*)$/\1/' | sort -u)
done
for f in *.kt; do
  while IFS= read -r t; do
    [ -n "$t" ] || continue
    owner=$(awk -v t="$t" '$1 == t { print $2; exit }' /tmp/o.tsv)
    [ -n "$owner" ] && [ "$owner" != "$f" ] || continue
    grep -qE "(^|[^A-Za-z0-9_])$t([^A-Za-z0-9_]|$)" "$f" || continue
    printf '%s\t%s\n' "$f" "$owner" >> /tmp/e.tsv
  done < <(cut -f1 /tmp/o.tsv | sort -u)
done
sort -u /tmp/e.tsv -o /tmp/e.tsv
python3 - <<'PY'
import collections, sys
edges = collections.defaultdict(set)
nodes = set()
for line in open('/tmp/e.tsv'):
    a, b = line.rstrip('\n').split('\t')
    edges[a].add(b); nodes.add(a); nodes.add(b)
import os
for f in os.listdir('.'):
    if f.endswith('.kt'): nodes.add(f)
index = {n: i for i, n in enumerate(sorted(nodes))}
adj = [sorted(edges[n]) for n in sorted(nodes)]
# Tarjan
idx = [0]*len(nodes); low = [0]*len(nodes); on = [False]*len(nodes); stack = []; comps = []; counter = [0]
def strong(v):
    idx[v] = low[v] = counter[0]; counter[0] += 1
    stack.append(v); on[v] = True
    for w in adj[v]:
        wi = index[w]
        if idx[wi] == 0:
            strong(wi); low[v] = min(low[v], low[wi])
        elif on[wi]:
            low[v] = min(low[v], idx[wi])
    if low[v] == idx[v]:
        comp = []
        while True:
            w = stack.pop(); on[w] = False; comp.append(sorted(nodes)[w])
            if w == v: break
        comps.append(comp)
for v in range(len(nodes)):
    if idx[v] == 0: strong(v)
comps.sort(key=len, reverse=True)
print("files:", len(nodes), "edges:", sum(len(v) for v in edges.values()), "SCCs:", len(comps))
for c in comps:
    print(f"  {len(c):3d}  {' '.join(c)}")
PY
