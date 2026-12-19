# The engine's commands are split by verb family, so a child reads the family it changes

## Why

- **Observed** ✗: `tools/loop/state.sh` was 1 821 lines and `tools/loop/run.sh` 2 408, and a child that opened the two
  before reasoning had spent ~75 000 of a 250 000-token window on two files.

- **Evidence** ⊨: the six `too-wide` items of the night of 2026-12-18 each changed one or two files (`#1474` 2 527 s,
  `#1475` 1 839 s, `#1479` 1 029 s, `#1481` 1 090 s, `#1484` 1 559 s, `#1471` at 184 584 tokens), and whole-file reads of
  `run.sh`, `state.sh` and `child.sh` are ~101 000 tokens — 40 % of the stop.

- **Mechanism** ⊨: `state.sh` is a verb table whose families were already separate in the file: the queue, the item's
  record, the run's own counters, and the readers a report needs. The seam existed and only the file did not say so.

- **What is not split** ⊨: `run.sh` stays one entry. Its boundary arm is a call site of the arm files it already
  sources (`close-arm.sh`, `gate-arm.sh`), so moving 40 lines out of it would buy a reader nothing.

## What changes

- `tools/loop/state.sh` becomes the entry: the docstring, the profile's settings, the `--slot` parse and the verb table —
  177 lines where there were 1 821.
- Five family files carry the verbs: `state-common.sh` (resolution, the digest, the write, the two readers a report and
  an item share), `state-readers.sh` (the stream folded into metrics, the report table), `state-queue.sh` (`next`,
  `tick`, `next-head`, `queue`, `projection`), `state-run.sh` (`init`, `show`, `get`, the base's red, `stop`, `hold`,
  the lock, `score-landings`) and `state-item.sh` (`start`, `step`, `done`, the change copy, the resume, the two
  refusals).
- Two engine rules learn that a second entry exists: the layout's order is one list whose **head** is what `run.sh`
  sources and whose later block a second entry sources (a row no script sources is refused), and the print-site rule
  reads the entry's chain rather than every ordered row — the state's answers are a CLI's lines, not the run's.

## Impact

- No case's name, id or selection changes; `tools/tooling.json`'s case-name check is the proof.
- `layout.tsv`: five new rows with bounds, orders 11–15, and the functions each file owns; `state.sh`'s bound falls from
  1 821 to 177 and its owners list moves with its functions.
- `shared.tsv`: regenerated from the suite's own derivation, because ~50 reader sets changed and five assigners are new.
- `loop-mutations.sh`: 36 records retargeted at the file that now holds the line each mutates.
