# Design — one fold, one object, one line per figure

## Context

See `proposal.md` — Why. The predecessor's constraints hold: the boundary stays, the compile path exists, and
`tools/loop/**` may name no project value.

## Decisions

### D1 — `spend` folds the stream once, and the report prints its answer

Alternatives:

- **`spend` answering per question** (turns, then tokens, then context) (rejected): four calls per item where one
  fold answers all four, and the report would then order its own arithmetic again.
- **Leave the fold in `jq`** (rejected): `tools/loop/state.sh:1333-1583` is the largest single block of the stringly
  protocol (249 lines, one call site at `:1061`), and the context worst case is a `max` over a stream — the kind of
  expression that is right until a rotation changes the stream's shape.

Chosen: one verb, one object, one line per figure unchanged in `report.sh`. A rotated record is read as the lower
bound it is, and the object says so rather than silently reporting a smaller maximum.

## Risks / Trade-offs

- **A figure changes by rounding** → the report's lines are compared byte-for-byte on a fixture stream, so a change is
  red, not discovered in a report a person reads.
- **A rotated stream reports a smaller maximum** → `spend` names the rotation in its object and the report's line
  gains the same note it already has for a rotated child stream.

## Migration Plan

1. `spend` and its two Java cases over a fixture stream and a rotated one.
2. `report.sh`'s spend lines read the verb; before/after reports compared with `diff`.
3. The rotation note in the report's line.

Rollback: revert the commit; the report's text is unchanged.

## Open decisions

none
