# Fix: a condition's title names the rule it is filed for

## Why

The two analysis rows filed eleven items whose titles were, all but the rule, the same sentence — `the rule's
open findings are at or above the maintainability floor`, eight times, and `… the reliability floor`, three
times. The tracker's list therefore read as one item repeated eleven times, and a reader had to open every
body to learn which rule each item finishes. The shipped requirement already forbids this — "A filing's title
names the drift it reports" says a title "SHALL NOT be a constant string shared by the row's conditions" — but
its scenarios name only the drift, size and red-main rows, so nothing failed when the analysis rows did it.

The cause is argument order, not intent. `sensors_emit` takes `<fingerprint> <measurement> <verdict>
<fields-json> [baseline] [title] [claim]`: the sixth argument is the title, the seventh the claim the body
opens with. All three analysis rows passed the constant sentence sixth and the informative one seventh, so the
detail landed in the body and the constant became the name. `metrics/source-size.sh:59` — the row the existing
scenario's case pins — passes them the right way round, which is why that row was never wrong.

## What changes

- `metrics/sonar-maintainability.sh`, `metrics/sonar-reliability.sh`: the violation filing's title becomes
  `<rule>: <row> findings at or above the floor`. The rule is the condition's own identity, so the title is
  distinct per item by construction; the count and the files stay in the claim, because the item survives a
  shrinking rule and a number in a name would stop being true.
- `tests/sensor-cases.sh`: `sensors#aConditionTitleNamesItsRule` asserts both rows' titles are as many as
  their conditions, distinct, and that each names its rule — and that the claim still carries the count and the
  paths, so the fix did not move the detail into the name.
- `tests/sensor-mutations.sh`: entries 4.13 and 4.14 collapse each row's title to a constant, which makes the
  new case red and proves it is evidence.

The eleven items already filed are renamed by the same rule, `<rule>: <row> findings at or above the floor`,
read from each item's own `<!-- condition: … -->` marker. Renaming does not break the row's dedupe: a condition
is found by the `<!-- fingerprint: … -->` marker in the body, never by the title, so the next tick annotates
these items rather than filing eleven more.

## Impact

- Affected specs: `backlog-sensors` (one added scenario under "A filing's title names the drift it reports").
- Affected code: `tools/sensors/metrics/sonar-maintainability.sh`, `tools/sensors/metrics/sonar-reliability.sh`,
  `tools/sensors/tests/sensor-cases.sh`, `tools/sensors/tests/sensor-mutations.sh`.
- Not changed: `metrics/sonar-duplication.sh`. That row holds one condition — the project's duplicated-line
  density — so its constant title names the one item it can file and can collide with nothing.
- Not changed, and found by the review: `metrics/doc-context.sh` (three conditions in one row — a normative
  document, a rationale/procedure token, a routed section), `conditions/pr-conflicts.sh` and
  `conditions/broken-scan.sh` still pass a constant title while emitting one condition per document, PR or
  job. That is the same defect in rows this change does not touch, and no OPEN item carries the old title
  today (`sensor/document-size`, `sensor/routed-section-size`, `sensor/normative-purity` have none;
  `sensor/pr-conflicts` and `sensor/broken-scan` carry only their record). It is a finding of its own, not a
  widening of this one: the file to change and the case to pin differ per row.
- Not changed, and left as history: the items filed before the earlier title fix
  (`2026-11-26-fix-a-filing-title-names-what-drifted`) still carry the titles that fix replaced — `#297–300`,
  `#670`, `#835`, `#852`, `#671–672`, `#1019`, `#1086`, `#198…986`. All are CLOSED, so no reader sees them in a
  list; renaming closed history would rewrite the record of what was filed.
- Tracker: issues 1195–1205 renamed; no item filed, closed or relabelled.