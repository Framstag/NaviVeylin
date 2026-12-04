# Design — one shape, one answer, five names kept

## Context

`proposal.md` states the failure the five greps allow. The five readers live in `tools/loop/evidence.sh` and are read by
sixteen sites in `tools/loop/run.sh`. The core exists (`tools/loop/core/`, `fccaebcd`), compiles once per digest, and
answers one JSON document per call (design D2).

## Decisions

### D1 — one verb, five names, so no call site moves

Alternatives:

- **Rewrite the sixteen call sites to read the document directly** (rejected): a change of the protocol's shape and of
  its callers at once, and the case that would guard it would be measuring two things.
- **One verb per reader** (rejected): five JVM starts per report where one answers all five facts, which is the cost
  `Bounds.java` and `Budget.java` were built to avoid.

Chosen: `report` answers `{bytes, complete, verdict, gate, changeAnswered, lastLine}` in one call, and each of the five
shell readers keeps its name and signature and asks for the one field it always answered:

```
report_verdict()  → loop_core report --file "$1" | jq -r '.verdict'
last_line()       → loop_core report --file "$1" | jq -r '.lastLine'
answer_complete() → loop_core report --file "$1" | jq -r '.complete'   (second argument: the closing-line regex)
gate_answered()   → the same, plus the two bound fields
change_answered() → .changeAnswered
```

`answer_complete` takes the closing-line regex its caller passes, so the phase's own closing line stays the caller's
fact; the verb answers `complete` against the shape every phase shares — a non-empty file that ends with the newline the
adapter prints — and the caller's regex decides which closing line it wants.

### D2 — the shape is the file's, and `role` names the closing line it expects

`--role` selects the closing line a phase is asked for: a reviewer's report closes on `VERDICT:`, the change child's on
`LOOP-DIFF-READY`/`LOOP-GATE`/`LOOP-VERDICT`, the gate child's on `LOOP-GATE`/`LOOP-VERDICT`. A role the verb does not
know is a usage refusal, never a silent `complete:false`.

### D3 — `lastLine` is the child's own words, never a report line

The reader it replaces prints the last non-blank line whatever it is, because the child that never got to work the item
prints a complaint instead of a verdict (#212). The verb keeps that: `lastLine` is the last non-blank line, and it is
`""` for an empty file.

### D4 — a 0-byte report is `complete:false` in one documented line

The falsifiable case the item names: a phase's report is 0 B and its child exited 0, so `report` answers
`complete:false` — the reading #827 paid for, in one place instead of five.

## Risks / Trade-offs

- **A JVM start per reader call, sixteen times** → each call is one process, but `loop_core` compiles once per digest
  and the call replaces a `grep`+`sed` chain that re-read the file three times; measured cost is a start, not a read.
- **A reader whose regex the verb does not model** → its signature is kept and its regex still decides, so a caller's
  own closing line cannot be lost to the shared shape.
- **The shell no longer has the answer in a variable** → it asks `jq` for one field of one document, which is the
  pattern `bounds`/`budget` already use.

## Migration Plan

1. `core/Report.java` and its case `core#theReportShapeIsOneAnswer` (declared in `CaseList.java`).
2. The five bodies in `evidence.sh` become one call each; the sixteen call sites do not move.
3. The suite's own reader cases (`report#…`, `run#…`) are the regression net: they must pass unchanged.

Rollback: revert the commit; the readers return to bash and every call site is untouched by construction.

## Open decisions

none
