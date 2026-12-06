# Design

## Root cause

The shipped corpus has one reader (`tools/check-openspec-hygiene.sh:178`) and that reader asks about `## Purpose`
only. A requirement's length is a fact only the OpenSpec validator holds, and the validator's finding is a
WARNING that a `MODIFIED` block does not meet while it is a delta. The bound is therefore read once, at the wrong
moment, by a pass that a `MODIFIED` block never reaches: the text is measured before it lands (as `ADDED`) or
never (as `MODIFIED`, in every archive since).

## The single fix

One pass in the same script, over the same `find "$root/openspec/specs" -name spec.md` the `## Purpose` class
already walks (nested capabilities included):

- a requirement's body is the text between its `### Requirement:` line and the next heading, stripped of its
  surrounding whitespace; its length is that text's characters, a line break counting one — the measure
  `openspec validate --specs` reports, so the number printed beside the path is the index its
  `requirements[n]` warning names;
- a body over 500 characters is over the bound;
- the count of over-bound bodies is compared with `architecture/openspec-requirement-bound.baseline`;
- a count above the baseline is a `::error::` naming each over-bound requirement as `path:index (N characters)`,
  where the index is its zero-based position among the file's requirements — the same index the validator prints;
- the count and the baseline are printed on every run, pass or fail.

No baseline file, or one that is not a number, reads as `0` — a tree with no recorded baseline refuses every
over-bound requirement rather than excusing them.

On this base the pass counts 289 bodies over the bound where the validator reports 290 warnings. The one
difference is a requirement in the last position of its file, whose trailing scenarios the validator reads into
the requirement's own text; `AGENTS.md` bounds the body and not its scenarios, so the pass stops at the next
heading of any level. 289 is therefore the baseline this change records.

## Why a count and not named entries

`guidelines/Structure.md` §4 gives the structure ratchet named `(file, rule)` entries because every unmigrated
file has an owning change. These 289 texts have no owner: nobody owes a trim, and inventing a change per text
would be 289 promises. The shape §4 keeps is the one that matters here — a machine-readable count that only
decreases, printed on every pass, and the only exemption.

## Alternatives eliminated by the evidence

- **Trimming the 289 texts.** Each trim judges which sentence is an example or an edge case that belongs in a
  scenario; no single edit settles the corpus and it regrows on the next `MODIFIED` archive. Eliminated by the
  measurement that all 289 findings are the same warning.
- **A workflow step running `openspec validate --specs --strict`.** It states no ratchet: on this base it is 95
  failed items and 290 identical warnings with no count, so a change that adds one more is indistinguishable
  from the wall. Eliminated by the base measurement.
- **A per-requirement baseline file.** It records accepted debt with no owner and no shrink property, which is
  the shape §4 explicitly refuses ("a list that only grows is a record of accepted debt").
- **Reading the bound on `MODIFIED` deltas in the validator.** Not this tree's to change, and a `MODIFIED` block
  is legitimately the shipped text kept whole; the defect is that nothing reads it after the archive.

## Blast radius

`tools/check-openspec-hygiene.sh` (one class, no argument change), one new baseline file, one new selftest case
plus one fixture helper, one sentence in `AGENTS.md`, one sentence in `guidelines/Structure.md` §4. No
requirement text is edited. A tree whose count is at the baseline is green; the base of this change is at it by
construction, so the pass lands green.

## Rollback

Delete the class from the script and the baseline file; the selftest case and the two sentences go with it. No
data, schema or artifact changes, so nothing else reads the baseline.

## Open decisions

None. The item settles the shape (a count, printed on every pass, refused above the baseline, naming the file and
the index), and §4 settles the shrink property.
