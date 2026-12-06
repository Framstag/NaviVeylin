# Design: the map gains the ten rules its guidelines already state

- LOOP-ROUTE: guidelines/BacklogTooling.md §9

## Root cause

One mechanism: the ten rules were written into their guidelines and `tools/doc-routes.json` was never extended. The
check derives "reached" only from `.routes[].rules[]?` (`tools/check-rule-routes.sh:119`), so a rule stated in a
document whose route omits it is reached by no glob whatever its document's `sections[]` says — the `sections[]`
arrays of four of these five routes do not even name the section the rule sits in
(`guidelines/BuildGate.*` lists `§2a` alone, `guidelines/BuildNative.*` only sections 10 and 12). Nothing else in the tree can
report it: the drift is data, and no fixture can hold it, because a fixture writes its map and its corpus together.

## The single fix

Ten entries added to `rules[]`, in the map's own form, on the route whose glob already carries the document:

| document | rule (verbatim, as the check prints it) | section |
|---|---|---|
| `BacklogTooling.md` | a check's own read asks for its own set. | §9 |
| `BacklogTooling.md` | the item a check files carries what its row declares. | §9 |
| `BuildGate.md` | a self-test selection is priced from what its cases last cost, and one that cannot fit its bound is refused before it is paid (issue #1146). | §2c |
| `BuildGate.md` | a case that could not write is the host's failure and not the change's, and the suite refuses to start on a root that cannot hold its fixtures (issue #1154). | §2c |
| `BuildNative.md` | a destination that no surface words is read from `tools/route-steps.sh`. | §10k |
| `UICar.md` | a screen's wait for its own store is bounded, and the spent bound is a state with an exit. | §3c |
| `UICar.md` | the car's preferences are two levels, one list each. | §3 |
| `UI.md` | dark mode's two rows split by scope. | §8d |
| `UIPhone.md` | a surface write reaches the running map as it is made. | section 20 |
| `UIPhoneMap.md` | BROWSE applies no vehicle anchor preset to any map overlay. | section 7 |

Each section id is the `##` heading the statement sits under, taken from the document's own heading list
(`tools/look.sh '^## ' --path guidelines/<file>.md`). The five UI entries go to the one route whose glob is
`guidelines/UI*.md`; the other five to the routes named `guidelines/BacklogTooling.*`, `guidelines/BuildGate.*` and
`guidelines/BuildNative.*`.

The rule names are copied from the check's own report rather than re-transcribed from the documents, so the map's
string and the corpus's extracted name are the same bytes: the extraction joins a multi-line `**Rule: …**` span with
single spaces (`tools/check-rule-routes.sh:89-108`), which is why the two `BuildGate.md` names — stated over two and
three lines in the document — arrive on one line here.

## The case, and what proves it can fail

`routes#everyRuleOfThisTreesMapReachesEveryRuleItsGuidelinesState` runs
`tools/check-rule-routes.sh --root "$root"` over this tree and expects exit 0 carrying `named rule(s) are reached`,
which the check prints only on the passing path (`tools/check-rule-routes.sh:128`, `:271`). It is the only case in the
suite that reads this tree's own data, so it is also the only one no code mutation can falsify: the falsification is
the map's own data, and it is the sixth record in `tools/tests/check-rule-routes-mutations.json` — one rule's name
reworded, so the guideline states a rule the map no longer reaches. Run alone it reports
`RED(exit 1) … GREEN(exit 0) restored` (`evidence/mutation-every-stated-rule.log`).

## Blast radius

`tools/doc-routes.json` is the map three things read: the rule-route check (the invariant this change repairs), the
derived reading set a review is graded against (`--diff`), and `tools/check-doc-routes.sh`'s route table. The change
adds rule names inside four existing routes and adds no route, no glob and no section id, so no glob is widened, no
document changes route, and `0 glob(s) match no tracked path` still holds. What moves is the derived reading set for
paths those four globs cover: a change touching `guidelines/UICar.md` or the car source now also derives the two car
rules that were unreachable before. The count the passing check prints is the corpus's own — `all 670 named rule(s)
are reached` (`tools/check-rule-routes.sh:275-276` counts `$tmp/allrules`, the extracted corpus) — so it is 670 before
and after, and what this change moves is how many of the 670 are reached: ten to none unreached.

No compiled file is touched: the gate's steps are the two shell scripts and the mutation file's parse, and no Gradle
task is owed.

## Rollback

Removing the ten lines restores the tree to the base state, in which the check exits 1 with the same ten rules — the
defect this change names and nothing worse. The case, its mutation and the scenario would then be red together, so
the revert is a `git revert` of one commit with no data to migrate.

## Alternatives the evidence eliminated

- **Teach the check to warn instead of fail.** The invariant is the item: a rule no change is told to obey is the
  defect, and a warning leaves `Offline gates` green on it while the sentence stays unreachable.
- **Reach the ten from the source routes** (`app/src/main/java/**` and siblings) instead of the documents' own routes.
  The check reports reached-ness per document, and a rule reached only from a source route leaves an edit to its own
  document deriving nothing for it — the failure `routes#aGuidelineEditDerivesItsOwnDocument` already guards.
- **Put the case in a fixture.** A fixture writes its map and its corpus together, so the map lagging its corpus is
  not a state a fixture can hold; that is why the sibling case copies this tree's map and corpus into a throwaway git
  tree and why this one reads them where they stand.
- **Repair the documents instead** (delete or restate the ten rules). They state real rules the tree keeps; the map is
  the artifact that was never extended, and deleting guideline text to satisfy a data file inverts which of the two is
  the record.
