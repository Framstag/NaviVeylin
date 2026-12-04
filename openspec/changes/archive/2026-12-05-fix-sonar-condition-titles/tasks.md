# Tasks

## 1. The case that fails on HEAD

- [x] 1.1 `sensors#aConditionTitleNamesItsRule` in `tools/sensors/tests/sensor-cases.sh`: eight maintainability
      rules yield eight titled conditions whose titles are pairwise distinct and name their rule; three
      reliability rules likewise; and the claim still carries the count and the paths.
- [x] 1.2 Falsification — `evidence/red-on-head-titles.log`, the case against the pre-fix scripts:

      $ bash tools/sensors/tests/sensor-selftest.sh --case 'sensors#aConditionTitleNamesItsRule'
      no two conditions of one row share a title, or the tracker's list cannot be read: sonar-maintainability: rule=java:S1186 findings=5 severity=HIGH
      {"rule":"java:S1186",…,"title":"the rule's open findings are at or above the maintainability floor",…}
      {"rule":"java:S1192",…,"title":"the rule's open findings are at or above the maintainability floor",…}
      FAIL sensors#aConditionTitleNamesItsRule
      exit=1

      The count assert passes on HEAD (eight conditions), so the title is what the case catches.

## 2. The fix

- [x] 2.1 `tools/sensors/metrics/sonar-maintainability.sh`: the violation filing's sixth argument — the title —
      becomes `"$rule: maintainability findings at or above the floor"`, and the sentence with the count and
      the paths stays seventh, the claim.
- [x] 2.2 `tools/sensors/metrics/sonar-reliability.sh`: the same swap, `"$rule: reliability findings at or
      above the floor"`.
- [x] 2.3 `tools/sensors/metrics/sonar-duplication.sh` is left as it is: one condition to a row, so its title
      can collide with nothing. Named here so the omission reads as a decision.
- [x] 2.4 Review note taken: `sonar-reliability.sh`'s header now carries the same title-versus-claim paragraph
      `sonar-maintainability.sh` does, and its "the text names the files" reads "the claim names the files".
- [x] 2.5 Review note taken: the case asserts each title is exactly the rule and the row's sentence
      (`^[A-Za-z]+:S[0-9]+: <row> findings at or above the floor$`), so a count or a file added to a name is a
      failure, not a mutation nobody notices.

## 3. Evidence

Logs are in `evidence/`, each the command's own output.

- [x] 3.1 `red-on-head-titles.log` — the case against `88ecf3ce`'s two metric scripts (the fix commit is
      `6c8339e5`): `no two conditions of one row share a title …`, `FAIL sensors#aConditionTitleNamesItsRule`,
      `exit=1`. The count assertion passes there (eight conditions), so the title is what the case catches.
- [x] 3.2 `green-titles.log` — the same case on the fixed tree: `PASS`, `exit=0`.
- [x] 3.3 `mutations-titles.log` — `MUTATION 4.13: … red under the mutation, green after the restore` and the
      same for `4.14`; `sensor-mutations: 1 behaved, 0 did not` twice.
- [x] 3.4 `selftest-titles.log` — the whole suite, `102` pass, `0` fail, `exit=0`.
- [x] 3.5 `review-1-approved.md` — the independent read-only review, self-contained, its report verbatim. Its
      verdict is APPROVE; the notes it raised are taken below, and the one it left open (other rows still
      emitting a constant title) is out of this change's scope and named in the proposal's Impact section.

## 4. The eleven items already filed

- [x] 4.1 Renamed 1195–1205 from each item's own `<!-- condition: {"rule":…} -->` marker, under the same rule
      the rows now use. No item was filed, closed, reopened or relabelled.
- [x] 4.2 Verified the rename does not disturb the rows: `sensors_issue_for_fingerprint`
      (`tools/sensors/lib.sh:490`) matches `<!-- fingerprint: … -->` in the body, never the title, so the next
      tick annotates these items instead of filing new ones.

## 5. Validation

- [x] 5.1 `openspec validate fix-sonar-condition-titles --strict`
- [x] 5.2 `bash tools/check-doc-routes.sh` — `all 357 section references resolve, all 8 skill references
      resolve`; `bash tools/check-portability.sh` — `OK — 72 engines and 9 templates name no project value`. The
      delta touches no compiled file, so no build and no Gradle suite is owed.