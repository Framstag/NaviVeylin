# Design — the structure rules, the ratchet and the documents that own them

## Context

This change carries the part of `package-structure-as-five-kinds` that did not land on 2026-11-14. The
rationale of the whole plan — the feature cake, the 2026-11-09 measurement, the ArchUnit elimination and the
`map` ↔ `route` cycle — is the archived change's `design.md`
(`openspec/changes/archive/2026-11-14-package-structure-as-five-kinds/design.md`), and this page does not
reproduce it. What is here is what a worker needs: where the declaration lives, which rule answers which
kind edge, where the ratchet's exemptions come from, where the check runs, and which document owns the
structure.

Read with `proposal.md` (what this change lands) and the archive of the first slice (what landed before it).

## Decisions

### D1 — One declaration, and a row owns an import by its longest prefix

`architecture/structure.tsv` is the single machine-readable description: one row per package, its module,
its kind, the feature it mirrors and what it may import. The check resolves an import against the rows by
**longest declared prefix**, not shortest: `com.naviveylin.core` is a `concept` row and
`com.naviveylin.core.search` a `feature` row, so the shorter answer would read every feature import as a
concept import and the disjunction rule would silently never fire. The case that pins it is
`FeatureRuleTest#nestedRowOwnsTheImportItPrefixes`, and the archive `2026-11-15-package-structure-rules-and-suite`
records the mutation that proved it (the row resolution flipped from longest to shortest, which no other
case caught).

Rejected: a rule file per package (rejected — the point is that no package is written into prose); a
convention over names with no declaration (rejected — `:auto` is one 78-file package, so a name proves
nothing).

### D2 — The baseline is the only exemption, and it is shrink-only

A violation is either fixed by moving the file or exempted by a row in `architecture/baseline.tsv`: the
file, the rule and the owning change. An entry whose file no longer violates its rule **fails**, so the
ratchet cannot rot in place; an annotation in the source is not an escape hatch, because the check reads the
declaration and the baseline and nothing the code says about itself. A rule that judges a declaration row
rather than a file names the row instead of a path, which is why the file has a four-column form as well.

Rejected: a warning-only first landing (rejected — 23 exemptions over 11 purity and 4 disjunction files is a
number a reader can drive down, and a warning is a number nobody does); a per-rule limit on exemptions
(rejected — it prices the ratchet by count instead of by the file that owes the move).

### D3 — The check is a prerequisite of every module's unit-test task and one gate suite

`app`, `auto` and `core` each make their test tasks depend on `:architecture:test`, so a focused run of one
class on a violating tree cannot report a pass — the hook lives in the three `build.gradle.kts` files beside
the comment that names the rule, and `StructureHookTest` is the case that reads it. The check is also a suite
of the gate (`guidelines/BuildEvidence.md` §4b), so the same violation fails a change's own gate rather than
only CI.

Rejected: CI only (rejected — the loop's gate would hand a violating tree to a reviewer as green); a
pre-commit hook (rejected — it is a local preference, and this project's proof is the gate).

### D4 — `guidelines/Structure.md` owns the structure; `Design.md` §1 stops restating it

The guideline carries six sections — the five kinds, the rule set, adding a package, the ratchet and how it
shrinks, migrating one feature, and what the suite cannot prove — each rule written as `**Rule: <name>**`
beside the measurement that proved it, with `guidelines/Structure.why.md` holding the measurements. The
`AGENTS.md` Documentation-Map row and `tools/doc-routes.json` route it, and `guidelines/Design.md` §1 routes
to the declaration instead of enumerating packages in prose — the sentence that named `:core` "shared,
Android-lean logic" while 11 of its files import `android.graphics` is the reason the ownership moved.

Rejected: keeping the package list in `Design.md` (rejected — a declared set with no owner decays, and this
one had); a second copy in `AGENTS.md` (rejected — the module table names modules, and the packages are the
declaration's).

### D5 — The pilot is its own item, not a task in this change's file set

The `favourites` migration is worked as tracker items of its own (#873 landed the two port interfaces; the
file move is a later item), and it changes `architecture/structure.tsv`'s rows only when files move. This
change's tasks name the pilot so the plan is complete, but a worker handed this change does not move a file
that no open item owns.

Rejected: folding the migration in (rejected — six files change package and eleven test files follow, which
is a diff and a review of its own).

## State of the plan, 2026-11-17

The boxes in `tasks.md` are the plan as it was written. The epic that owns them (`#838`) declares that each
child records its progress **on the tracker rather than in `tasks.md`**, because `.gitignore:76` makes
`openspec/changes/*/` uncommittable — so an unticked box here is not evidence of undone work. What landed,
and where its evidence is:

- the declaration, the reader and the first three rules — archive `2026-11-14-package-structure-as-five-kinds`;
- the three feature rules, the violation message and two falsifications — archive
  `2026-11-15-package-structure-rules-and-suite`, carried by #869;
- the baseline, the remaining kind rules, the test-task hook, the gate suite and the fail-closed arms —
  #867, #868, #870, #871, with the classes `LayerRules`, `StructureRules`, `Baseline`, `StructureHookTest`,
  `StructureBaselineTest`, `StructureDeclarationTest`, `StructureScopeTest` and `GateSuiteListTest` in
  `architecture/src`;
- the documents — #872, commit `27dfa87f`: `guidelines/Structure.md`, `guidelines/Structure.why.md`, the
  `AGENTS.md` row, the `tools/doc-routes.json` routes, `guidelines/Design.md` §1, `guidelines/Metrics.md` and
  `guidelines/UI.md`;
- the pilot's ports — #873, closed as fixed by its own change.

**Every requirement this change's delta declared is in the corpus** — `openspec/specs/package-structure/` (11
requirements) and `openspec/specs/architecture-test-suite/` (9) — so the delta here is the plan's own record and
not a set of changes still owed: `openspec validate package-structure-rules-and-suite --strict` passes, and its
`[INFO]` lines say the rest — *"Archive would refuse this delta: … ADDED failed for header … already exists"* for
every requirement, because #867, #868, #869 and #872 already shipped them. Re-declaring them in a **second**
change directory is the collision issue #931 names (two changes describing one requirement, where archiving one
makes the other unarchivable); here both halves are already true, which is why this change has nothing left to
archive and why the tracker item that names it (#872) is expected to be read as landed rather than worked again.
What the delta was written against is preserved in the archives `2026-11-14-`, `2026-11-15-package-structure-
as-five-kinds` and `2026-11-15-package-structure-rules-and-suite`.

What is left is the pilot's file move and the run's recorded numbers (tasks 7.1, 8.1–8.3, 9.1–9.2), and the
one owner-only repository setting (task 5.2).

## Open decisions

none

The two questions this page could have left open — where the check runs, and who owns the document — are D3
and D4, and both are taken above with the alternative that lost.
