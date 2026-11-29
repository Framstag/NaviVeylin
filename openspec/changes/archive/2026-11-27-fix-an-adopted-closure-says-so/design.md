# Design — the fact the record was missing

## One flag, one key, both halves of the join

An adoption differs from an authored closure in exactly one thing a reader needs: nobody on this run worked it. The
record already names the merge it took (`merged.branch`, `merged.commits`, `merged.evidence`, `merged.sha`), so the
missing half is one boolean beside it, written by the one writer both adoption paths go through.

1. **The flag.** `state.sh done --adopted yes` (`tools/loop/state.sh:845`) is the only value the parser takes; any
   other value is a usage error settled before `patch_state` writes anything (`tools/loop/state.sh:985`), because
   `--adopted maybe` recorded as true would be a record asserting something nobody said.
2. **The builder.** A new record carries `adopted:(if $adopted == "" then null else true end)` beside `merged`
   (`tools/loop/state.sh:1101`) — present and `null` when the flag was absent, never omitted, so a record made today
   has one shape and a reader needs no `has()` test to tell today's authored closure from a state older than the
   field.
3. **The join.** A second account of the same item merges only the fields it names, so the fact is carried in both
   directions there: `| .adopted = (if $adopted == "" then .adopted else true end)`
   (`tools/loop/state.sh:1131`). An account carrying the flag sets it on a record that has none; an account carrying
   nothing keeps what the first record wrote. Dropping either half loses the adoption the moment the item is recorded
   a second time.
4. **The writer.** `adopt_finished_attempt` passes `--adopted yes` on its one `loop_state done` call
   (`tools/loop/leftovers.sh:66`). Both adoption call sites — `run.sh`'s pre-screen arm and `leftovers.sh`'s own —
   come through it, so the flag is written in one place and a case reads that it is written once.

## The alternatives this record eliminates

- **Reading `adopted` out of the note.** Rejected: the note is a sentence a second account appends to, and the 7
  measured rows show the word arriving with the leftover file list attached to it. No reader can tell the fact from
  the prose, and a note that once said "adopted" cannot be un-said by a later correction.
- **A second record kind for adoptions.** Rejected: the report, the closure count and the per-item readers all read
  `.items` as one array of one shape; a second shape is a second reader in each of them, which is #1065's cost, not
  this one's.
- **`false` for a closure a child worked.** Rejected: a state written before the field existed must keep the reading
  it has (`null`), so the key's absent-value is `null` and `true` is the only assertion anyone makes.
- **Trimming `state.sh` by 18 lines to fit the old bound.** Rejected by the item's recorded decision: the case's own
  assertions need ~9 net lines, so the offset would come from prose a reviewer cannot price, and the red returns
  within an item or two. The bound is a recorded size guard meant to be re-measured when a change legitimately grows
  the file, so it moves once, with its reason in the note cell.
