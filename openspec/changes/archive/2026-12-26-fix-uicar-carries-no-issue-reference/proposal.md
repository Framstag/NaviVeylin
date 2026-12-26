# Proposal — the normative car document carries no issue reference

LOOP-ROUTE: guidelines/UICar.md §3a

## Why

**Root cause.** `guidelines/UICar.md:126` states the rule that the favourites row's other deadline is the
observation itself, and appends `(issue #995)` to the rule's own sentence. A normative document states rules and
their refusal paths; the provenance that produced a rule is the companion's, not the rule's. The `normative-purity`
row of `tools/sensors/metrics/doc-context.sh` therefore files the reference as a condition on `UICar` with the
token `issue`, and the normative layer is left holding a fact it must not.

**The evidence on the base.** On the run's base `31f3d0a7`, `guidelines/UICar.md:126` reads
`  623–1719 ms. **The row's other deadline is the observation itself** (issue #995):` — the row's own scan of that
line is `126\tissue` (`evidence/sensor-on-HEAD.txt`). The red case
`docpurity#theUICarDocumentCarriesNoIssueReference` fails on HEAD with
`FAIL  docpurity#theUICarDocumentCarriesNoIssueReference — UICar.md carries 1 issue reference(s)`
(`evidence/red-on-HEAD.log`, XML `tests=3 failures=1`). The reference is one occurrence in one file.

**The move the sensor asks for is already made.** `guidelines/UICar.why.md:14` already carries
`Issue #995, the same screen's other stall:` and `:15` names `FavoriteRepository.init` — the rationale the removed
reference pointed at. Nothing is lost by deleting the reference; the companion already holds it.

**Owning requirement.** `openspec/specs/documentation-ownership/spec.md:642` — "A normative document carries no
rationale and no procedure": a normative document SHALL NOT carry an `issue #N` reference, and a declared check
reports each occurrence with the file and the line.

**Owning guideline section.** `guidelines/UICar.md` section 3a, "Map renderer startup (never on the host thread)",
whose rule carries the offending reference.

## What changes

| file:line | today | after |
|---|---|---|
| `guidelines/UICar.md:126` | `**The row's other deadline is the observation itself** (issue #995):` | `**The row's other deadline is the observation itself**:` |

surface: 1 site in 1 file — `git show HEAD:guidelines/UICar.md | grep -nE 'issue #[0-9]'` prints one line, and the
row's own scan (`evidence/sensor-on-HEAD.txt`) prints `126\tissue`.

## Spec delta: none, and why

The requirement is not restated: `documentation-ownership`' "A normative document carries no rationale and no
procedure" already says a normative document SHALL NOT carry an `issue #N` reference, and this change removes one.
A delta would repeat the requirement verbatim and merge no sentence the tree does not already carry, so this change
edits the guideline directly (`skip_specs: true`) and the `normative-purity` row is what measures it.

## Impact

- **Affected files.** `guidelines/UICar.md` — one line, the reference removed and nothing else changed. No other
  file, module, resource or manifest is touched.
- **Affected guidelines.** `guidelines/UICar.md` (the edited document) and its companion `guidelines/UICar.why.md`,
  which already states the rationale and is unchanged.
- **Additive or breaking.** Neither: it is a documentation-purity repair. The rule's normative sentence keeps every
  word; only its provenance pointer leaves.
- **Rollback.** Re-append `(issue #995)` to `guidelines/UICar.md:126`; the tree returns to the base.
