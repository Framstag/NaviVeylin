# `guidelines/Backlog.md` holds no dated measurement in its normative layer

LOOP-ROUTE: guidelines/BacklogTooling.recipes.md §9

## Why

**The condition, verified in the tree** at base `2a309685e0125b7b6708fc2aaf651ac4ad2247ef` (2026-12-29). The
`normative-purity` row of `tools/sensors/metrics/doc-context.sh` reports `guidelines/Backlog.md` for the token
`measured` — two lines, one condition (fingerprint `46de26602562ba7c5856fdc9164d8762b2654a57194b92cb53154a0ea8d8bf89`):

```
$ SENSORS_ID=normative-purity SENSORS_ROOT="$PWD" SENSORS_THRESHOLD=1 SENSORS_CONDITIONS='[]' \
    SENSORS_ROW='{"id":"normative-purity","scope":"normative-purity","threshold":1,"comparison":"boolean",\
"consecutive":2,"class":"improvement","fingerprint":{"fields":["document","token"]}}' \
    bash tools/sensors/metrics/doc-context.sh
{"document":"Backlog","token":"measured","fingerprint":"46de2660…","measurement":"92","verdict":"violation", …}
{"document":"Backlog","token":"measured","fingerprint":"46de2660…","measurement":"121","verdict":"violation", …}
```

The item's recorded line 91 is line 92 on this base; line 92 reads
`from the tracker (`issues_declared_types`) and refuse an unknown name with `type-opaque` (measured 2026-11-12: the`
and line 121 reads
`although `parent` and `subIssues.totalCount` were both correct (measured 2026-11-14, issue #911). Any type the account`
(`evidence/sensor-on-HEAD.log`).

**Root cause.** `guidelines/Backlog.md` is the normative layer of its concern and carries the dated measurements
that belong to `guidelines/Backlog.why.md`, so it states both the rule and the evidence that produced it.

**Owning requirement.** `documentation-ownership` "A guideline document carries one kind of text": the normative
rules in `<Concern>.md`, their rationale in `<Concern>.why.md`, the procedure in `<Concern>.recipes.md`.

**Red test.** `evidence/red-probe.sh` — `tests=3 failures=2` on HEAD
(`evidence/red-on-HEAD.xml`, `evidence/red-on-HEAD.log`):

- `purity#theBacklogDocumentHoldsNoMeasuredFigure` fails: Backlog.md carries 2 dated measurements.
- `purity#theRationaleCompanionCarriesTheMeasurement` fails: Backlog.why.md carries neither measurement nor a §3
  anchor.
- `purity#theBacklogDocumentKeepsItsRules` passes (counter-case): the rule statements and refusal paths remain in
  Backlog.md.

**Surface.** 2 lines in 1 normative file edited, 1 anchor with 2 bullets in its companion, 0 cases or fixtures
realigned — `./tools/look.sh 'measured' --path guidelines/Backlog.md` (`LOOK: 2 matches in 1 files`), and
`tools/sensors/tests/sensor-cases.sh` reads only fixture documents for the row, not `guidelines/Backlog.md`.

## What changes

Move the two dated measurements out of `guidelines/Backlog.md` §3 into `guidelines/Backlog.why.md` under a new
`## §3 What the tracker holds — why` anchor, leaving every rule statement and refusal path intact.

This is a non-breaking documentation edit. Rollback is `git revert` of the one commit.

## Impact

- `guidelines/Backlog.md` §3 — two parenthetical measurements removed.
- `guidelines/Backlog.why.md` — new §3 anchor carrying the same measurements and issue provenance.
- No requirement text, no route row, no compiled file and no test suite case changes.
