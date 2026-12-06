# Fix: ten rules a guideline states are reached by no glob

- LOOP-ROUTE: guidelines/BacklogTooling.md §9

## Why

**Observed.** `bash tools/check-rule-routes.sh` exits 1 on this base (`47712cbd`) with `10 rule(s) are reached by no
glob` and `0 glob(s) match no tracked path`, so exactly one of the three invariants the check carries is broken, and
the CI step that runs it first (`.github/workflows/build.yml:587`, the `Offline gates` job) is red on it alone. The
run's own log, kept as `evidence/red-on-head.log`:

```
::error file=tools/doc-routes.json::the rule "a check's own read asks for its own set." in BacklogTooling.md is reached by no glob — a rule no change is told to obey
::error file=tools/doc-routes.json::the rule "the item a check files carries what its row declares." in BacklogTooling.md is reached by no glob — a rule no change is told to obey
::error file=tools/doc-routes.json::the rule "a case that could not write is the host's failure and not the change's, and the suite refuses to start on a root that cannot hold its fixtures (issue #1154)." in BuildGate.md is reached by no glob — a rule no change is told to obey
::error file=tools/doc-routes.json::the rule "a self-test selection is priced from what its cases last cost, and one that cannot fit its bound is refused before it is paid (issue #1146)." in BuildGate.md is reached by no glob — a rule no change is told to obey
::error file=tools/doc-routes.json::the rule "a destination that no surface words is read from `tools/route-steps.sh`." in BuildNative.md is reached by no glob — a rule no change is told to obey
::error file=tools/doc-routes.json::the rule "a screen's wait for its own store is bounded, and the spent bound is a state with an exit." in UICar.md is reached by no glob — a rule no change is told to obey
::error file=tools/doc-routes.json::the rule "the car's preferences are two levels, one list each." in UICar.md is reached by no glob — a rule no change is told to obey
::error file=tools/doc-routes.json::the rule "dark mode's two rows split by scope." in UI.md is reached by no glob — a rule no change is told to obey
::error file=tools/doc-routes.json::the rule "a surface write reaches the running map as it is made." in UIPhone.md is reached by no glob — a rule no change is told to obey
::error file=tools/doc-routes.json::the rule "BROWSE applies no vehicle anchor preset to any map overlay." in UIPhoneMap.md is reached by no glob — a rule no change is told to obey
```

**The mechanism, in one sentence.** A rule is obeyed only because some route's `rules[]` carries it
(`tools/check-rule-routes.sh:119` builds `map_reached` from `.routes[].rules[]?`, and `:226` reports the rules the map
omits), and these ten were written into their guidelines while the map was never extended — so the sentence a change
is told to read is absent from the reading set of every path that would reach its document.

**What the item delivers.** Ten rule entries in `tools/doc-routes.json`, each added to the `rules[]` of the route
whose glob already carries its document, in the map's own form `"<Doc>.md §<N> \"<name>.\""`: two to
`guidelines/BacklogTooling.*` (`§9`), two to `guidelines/BuildGate.*` (`§2c`), one to `guidelines/BuildNative.*`
(`§10k`), and five to the `guidelines/UI*.md` route (`UICar.md §3`, `UICar.md §3c`, `UI.md §8d`, `UIPhone.md`
section 20, `UIPhoneMap.md` section 7). No guideline document changes and the check itself changes no line.

**The red test.** `routes#everyRuleOfThisTreesMapReachesEveryRuleItsGuidelinesState` in
`tools/tests/check-rule-routes-selftest.sh` — a case that runs the check over *this* tree's map and corpus, because the
drift it names cannot exist inside a fixture: a fixture writes its map and its corpus together, so a rule the corpus
gained and the map was never extended for is a fact about this tree only. Written and run before the map was
repaired it reports `FAIL … expected exit 0 containing 'named rule(s) are reached', got exit 1` with the ten rules
named; it is green after the ten entries, alone and inside the suite (`evidence/green-case.log`,
`evidence/selftest.log`).

**Surface.** `tools/loop/measure.sh` names this delta's pathspec and the checks it owes:

```
LOOP-MEASURE-PATH tools/doc-routes.json
LOOP-MEASURE-PATH tools/tests/check-rule-routes-selftest.sh
LOOP-MEASURE-CHECK tools/check-rule-routes.sh
LOOP-MEASURE-CHECK tools/tests/check-rule-routes-selftest.sh
LOOP-MEASURE-CHECK tools/mutate.sh --mutations tools/tests/check-rule-routes-mutations.json --list
LOOP-MEASURE-SUITE cases=630 cmd=tools/loop/tests/loop-selftest.sh --list
```

and one further write the case owes: a sixth mutation in `tools/tests/check-rule-routes-mutations.json`, because the
case reads this tree's own data and no code mutation can make it fail.
