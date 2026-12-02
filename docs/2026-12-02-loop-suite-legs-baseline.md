# The loop suite's legs — the baseline a module split must beat

**Goal.** Freeze what a change to one engine file costs in the loop's own suite, so that the planned split of
`tools/loop/**` into disjunct modules has a number to beat and a way to be checked — instead of the claim that a
split "narrowed the legs".

**Date.** 2026-12-02, on `fe84b0d1` plus the mutation-harness change of the same branch. Re-take with the recipe
below after every step of the split.

**Short answer.** The selection axis already exists and is enforced — a case declares the files it reaches
(`  # files: …`), the suite selects by file (`--files`, `--from-git`), and `driver#everyCaseDeclaresTheFilesItCanReach`
re-derives the declaration from each body, its helper calls and the tree. What is wide today is not the taxonomy but
**a handful of shared files**: `tools/tooling.json` and `tools/pi-child-events.sh` are declared by 456 and 467 of the
609 cases, so *any* edit to either owes the whole suite (15 min). The engine scripts that a module split will break up
are the second group: `run.sh` 13.1 min, `leftovers.sh` 12.6, `child.sh` 12.4, `evidence.sh` 12.4, `loop.conf` 4.1.
The split can move the second group and cannot move the first; both are measured here.

## The measurement

| source | what it gives |
|---|---|
| `openspec/changes/archive/2026-12-01-the-suite-prices-its-set-before-it-runs/evidence/suite-run-2.log` | one recorded full run: **607 cases at 7 workers**, per-case figures on every `PASS` line, 942.4 s wall, **6 113.6 s summed case time** → **6.49×**. 609 cases are declared today, so two carry no figure and no leg counts them |
| the tree's own declarations | 3 354 `# files:` rows over **88 files**, from `case_<group>_<name>() {` bodies in `tools/loop/tests/cases/*.sh` and `tools/loop/tests/loop-cases.sh` |

A leg is the selection a change to that one file owes, projected as `summed case time ÷ 6.49`. It is a projection
from one recorded run on the measured host, not a measurement of that leg; the split makes it smaller, never larger,
because a case's declaration can only leave a file it no longer reaches.

| file a change touches | cases it owes | projected wall |
|---|---|---|
| `tools/pi-child-events.sh` | 467 | 15.1 min |
| `tools/tooling.json` | 456 | 15.0 min |
| `tools/loop/run.sh` | 235 | 13.1 min |
| `tools/loop/leftovers.sh` | 222 | 12.6 min |
| `tools/loop/evidence.sh` | 219 | 12.4 min |
| `tools/loop/child.sh` | 220 | 12.4 min |
| `tools/loop/tests/fixtures/scenarios/` | 244 | 11.5 min |
| `tools/loop/loop.conf` | 148 | 4.1 min |
| `tools/loop/state.sh` | 199 | 3.3 min |
| `tools/loop/report.sh` | 89 | 2.9 min |
| `tools/loop/worktree.sh` | 68 | 1.9 min |
| `tools/loop/prompts/` | 31 | 1.5 min |
| `tools/loop/lib.sh` | 66 | 1.2 min |
| `tools/loop/tests/loop-selftest.sh` | 66 | 0.5 min |
| `tools/loop/tests/loop-cases.sh` | 89 | 0.5 min |
| `tools/loop/prescreen.sh` | 50 | 0.5 min |
| `tools/loop/gate.sh` | 51 | 0.4 min |
| `tools/loop/loop-clean.sh` | 13 | 0.4 min |

Distribution over all 88 files: **8 legs ≥ 4 min, 6 legs between 1 and 4 min, 74 under 1 min.** The full set is
942 s (15.7 min), so a change to `worktree.sh` today owes an eighth of the suite and a change to `state.sh` a fifth —
while a change to `run.sh` owes 83 % of it.

## The recipe (re-take this after every step of the split)

```bash
# 1. the per-case figures of the last recorded full run (any `loop-selftest.sh --times` log does)
log=openspec/changes/archive/2026-12-01-the-suite-prices-its-set-before-it-runs/evidence/suite-run-2.log
mkdir -p .pi/tmp/baseline
grep -E '^PASS ' "$log" | sed -E 's/^PASS (.*) \(([0-9.]+) s\)$/\1\t\2/' > .pi/tmp/baseline/priced.tsv

# 2. the declarations of the tree as it stands (the scan `split-cases.sh`/`chunk-cases.sh` use, without reading a body)
awk '
/^case_[A-Za-z0-9]+_[A-Za-z0-9_]+\(\) \{/{fn=$0; sub(/\(.*/,"",fn); sub(/^case_/,"",fn); g=fn; sub(/_.*/,"",g); nm=fn; sub(/^[a-z0-9]+_/,"",nm); want=1; next}
want && /^  # files: /{ sub(/^  # files: /,""); k=split($0,t," "); for(i=1;i<=k;i++) print t[i]"\t"g"#"nm; want=0 }
' tools/loop/tests/cases/*.sh tools/loop/tests/loop-cases.sh > .pi/tmp/baseline/decl.tsv

# 3. the legs (6.49 = the recorded run's summed case time ÷ its wall; re-derive it if the pool changes)
awk -F'\t' 'NR==FNR{p[$1]=$2; next}{f[$1]++; if ($2 in p) {c[$1]++; s[$1]+=p[$2]}} END{for(k in f) printf "| `%s` | %d | %.1f min |\n", k, f[k], s[k]/6.49/60}' \
  .pi/tmp/baseline/priced.tsv .pi/tmp/baseline/decl.tsv | sort -t'|' -k4 -rn
```

## The bound the split should meet

1. **No module file leaves a leg above 4 min projected.** Today the engine files above it are `run.sh` 13.1,
   `leftovers.sh` 12.6, `evidence.sh` 12.4, `child.sh` 12.4 and `loop.conf` 4.1; `state.sh` (3.3) and every file the
   suite's own tooling owns are already inside it.
2. **No module file is declared by more than ~150 cases.** Today `run.sh` (235) and `state.sh` (199) are the two above
   it; `worktree.sh` (68) is what a narrow module looks like.
3. **Nothing in the split raises a leg.** The declarations are re-derived per step, so a step that moves a shared
   helper into a module file without moving its callers widens that module's leg instead of narrowing `run.sh`'s.
4. **The two universal files are not part of the split** and need their own decision:
   `tools/tooling.json` (9 550 bytes, 17 top-level sections) and `tools/pi-child-events.sh`. Splitting
   `tooling.json` per section (`tools/tooling/<section>.json`, each loader reading its own) is the one structural move
   that turns their 15 min into a leg per section; it is independent of the module split and worth doing either way.

## Checks per step, instead of the whole suite

A module move touches no behaviour; what it can break is the *selection*, and that is two cases:

```bash
bash tools/loop/tests/loop-selftest.sh --case 'driver#everyCaseDeclaresTheFilesItCanReach'
bash tools/loop/tests/loop-selftest.sh --case 'driver#aDeclarationNamingAnUnknownFileFails'
```

They cost ~3 s against the suite's 15.7 min. The full suite and the mutation pass are still owed once, at the end of
the change that owns `tools/loop/**`.

## The other number a `tools/loop/**` change pays

The mutation pass (`tools/loop/tests/loop-mutations.sh`) holds **484 records**, and a record used to be two full
single-case suite invocations. Measured on the same host (loaded, 2026-12-02), a six-record selection:

| harness | wall |
|---|---|
| before (green run per record, serial) | 12.9 s |
| after (green runs deferred to the end, one per distinct case, pool of 4) | 8.5 s |

Predicted full pass: **~3.4 h before, ~2.2 h after** (484 records; the red runs stay serial because they need the
mutated tree, the greens now run once per case in a pool — 350 distinct cases for the 484 records). The harness states
what a pass cost on its last line (`loop-mutations: N record(s), G green run(s) of Q queued — red … s, green … s,
total … s`) and `[<ms> ms]` beside each result is that record's red run with its restore.

## The next change this unlocks: the red half of the pass, in parallel

The red runs are serial because a mutation is applied **in place** to the one engine tree, so two records cannot be
in flight at once. That is a property of the harness (`one_mutation` mutates `$engine/$rel`), not of the suite:
`loop-selftest.sh` takes no repository lock for one named `--case`, and the shape was measured on 2026-12-02 with the
loop idle — four cheap cases (`check#…`, `look#…`, two `trim#…`) started simultaneously: 4/4 pass, 2 s wall; then three
that do real work (`state#secondRunRefusesWithExit5` at 20 s, `worktree#refusesWhenMainAdvanced`,
`worktree#oneBranchPerItemOffTheBase`): 3/3 pass, 26 s wall, which is the slowest case rather than the sum. No
collision on the shared tree, on `.pi/tmp`, or on the engine's lock files.

So the change is a harness shape, not a suite feature: **one engine copy per worker** (the layout `--engine` already
requires and `loop-mutations-selftest.sh` already builds, with `tools/issues` and `tools/gate-attribute.sh` linked
beside it), the record's mutation applied to the worker's copy, the case run with `LOOP_ENGINE` pointing at it, and the
output buffered per worker and printed in record order so a pass reads the same however fast its workers are. Two
properties follow, and both are worth stating in the change: the project's own engine tree is never mutated, so a
killed pass has nothing to restore (today only the EXIT trap stands between a SIGKILL and a mutated `run.sh` in the
tree), and the pool width is the one number that sets the cost — 486 records at ~18 s each, six workers, ≈ **40 min**
instead of 2.4 h, with the greens already pooled.

What such a change owes: a case that two records really overlap (a marker each worker writes, read by the pass), a case
that a red is attributed to its own record when its neighbour finishes first, a case that the real engine is
byte-identical after a pass whatever its width, and a mutation per invariant — the pool's guard, the attribution, and
the copy. The measurement above is the evidence the design rests on; the suite shapes it must not break are
`driver#theSuiteRunsItsCasesInAPool` and `driver#aPoolWiderThanTheHostIsRefused`.

## What this document is not

It is not routed: `docs/` holds dated studies, and this one is read beside the split's own change, not as a rule. It
carries no invariant of its own — it is the measurement a later claim about a leg has to rest on, and it is re-taken
rather than remembered.
