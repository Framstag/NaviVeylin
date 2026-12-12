# Design — the outcome classifier is a core verb

## The root cause

The ten class functions are the whole of a block's verdict: which class stopped the item and the one sentence a person
reads on it. They were written as shell beside the entry (`tools/loop/evidence.sh`), one function per class, every fact
read through `step_input_field` (issue #1316), so the verdict is a function of the record and nothing else — and yet the
only way to ask for it is to source the engine.

## The single fix

The function moved behind the entry:

- `tools/loop/core/Classify.java` carries the classes, their sites and their sentences. It takes the record as
  `--field name=value` pairs, refuses a name outside the record's twenty-five (a typo would otherwise answer a sentence
  built on nothing), refuses a class it does not carry and a site the class does not know, and prints either the two
  lines `step_classify` reads (`--verdict`) or one JSON object.
- `tools/loop/evidence.sh` keeps the entry: `class_core` expands the record into those pairs and prints the core's
  answer, and each `class_<name>` is one line that hands its site over. `step_classify` is untouched — it fills the
  record, refuses a class no function answers for, refuses a site whose answer is empty, and calls `block()`.
- `LoopCore.dispatch` gains one arm. Nothing else about the boundary moves: one verb per invocation, one document on
  stdout, the exit codes every loop script shares.

## The wording is the reason this is a faithful move

A class that rewords its sentence changes what a person reads on a blocked item, so the sentences were moved **byte for
byte** and the move is proved by parity, not by review: for all nineteen sites and six variants of the record (nothing
carried, everything carried, a round-1 record, a child that exited 0, no attribution, no rounds), the shell entry the
engine ships and the core answer the identical two lines — 114 comparisons, 0 differences
(`evidence/shell-parity.log`).

## The blast radius

- `step_classify` and its nineteen call sites: unchanged call shape, unchanged exit codes, unchanged globals.
- `block-classes.tsv`: every `<class> <site>` a site calls is still spelled at the file that calls it, so
  `block#theClassifierAnswersEverySiteThatBlocks` reads the same table.
- `layout.tsv`: `evidence.sh` keeps its bound (1 548 lines against 1 100 now — the bound refuses growth only) and gains
  one owned name, `class_core`.
- `tools/check-portability.sh`: the core's classifier names ten classes, and one of them (`unverified`) is also a status
  label this project declares. The class names are the engine's own vocabulary (`tools/loop/block-classes.tsv` declares
  the same ten rows), so the file joins the printed exclusion list beside `CaseList.java` rather than the engine reading
  a project's configuration to learn the protocol's words. The leak check, its 31-case self-test and the foreign-project
  run all pass (`evidence/portability-selftest.log`).

## The base commit's own red

`step#uncommittedAndRefusedAreFunctionsOfTheRecord` is red at the base commit `cf8f84f2` and red before this change:
it asserts `refused gate-closed -> refused|refused`, a label `class_refused` has not written since the wording of that
arm changed in #1317 (`evidence/red-on-base.log`). The change does not touch the sentence; it repairs the stale
expectation to the sentence the arm writes — the same sentence the core now answers — and gives its probe the engine
directory `evidence.sh` sources its library from, which the probe built from a file path and no shell can resolve.

## Rollback

Revert the commit: the ten functions' bodies return to `evidence.sh` (the diff is their bodies against ten one-line
entries) and the core's verb becomes unreachable code. Nothing in the engine's state, its records or its archived
changes depends on where the sentence is computed.

## Alternatives the evidence eliminated

- **Keep the functions in shell and add a core verb beside them**: two owners of one sentence, which is the drift the
  block-class work (#1316, #1317) exists to remove; the parity harness would then prove two implementations agree rather
  than prove a move.
- **Make the class names configuration the core reads** (`tools/loop/block-classes.tsv`): the names are the protocol's
  vocabulary, and a core that parses a project file to answer a decision the protocol owns would be configuration where
  code belongs — and would add a second reader of a table whose one reader is `block_class_refusals`.
- **Move `step_classify` too** (the record filling, the refusals and `block()`): `block()` writes the item's result and
  is the arms' own boundary; moving it is the *next* step of #1173, not this one, and would rewrite nineteen call sites
  in one diff.
