# Design — the worktree phase and the item's start are one arm, and its edges are values

- LOOP-ROUTE: guidelines/Backlog.md §7

## The root cause

`tools/loop/tests/loop-cases.sh`'s `phases_owner_refusals` reads a row's `owner` as "an engine script the layout
table carries, that is not the entry, and whose `owns` cell holds at least one function", and nothing more. So the
`worktree` row was green while naming `worktree.sh`, a CLI the phase calls rather than a body that performs it, and
the bodies it should have named stood in the entry — `run.sh:761-769` (the run's tree) and `run.sh:972-1182` (each
item's start, the region the item cites as `run.sh:807-1219` on its own base). Every `run.sh:<line>` in this change
names the base commit `fb1841cc`, which is the tree those two regions stood in; the entry this change leaves carries
them at `worktree-arm.sh`'s two functions.

The item's start could not simply be moved as it stood: it ends its work with `continue` and `break`, and bash does
not carry those through a function call. The probe the change records is

```
f(){ break; }; n=0; while true; do f; n=$((n+1)); [ "$n" -gt 2 ] && break; done
→ "break: only meaningful in a for-, while- or until-loop", and the loop ran on
```

so a verbatim lift would have turned every stop condition into a silent "take the next item".

## The single fix

The region becomes a function of `tools/loop/worktree-arm.sh` that returns the loop's three outcomes, and the entry
keeps the loop itself.

| the arm returns | the entry does | what stood there |
|---|---|---|
| `0` | carries on with the item's own sites | falling off the region's end |
| `1` | `continue` | `continue` at the unreadable item and at the two adoption arms |
| `2` | `break` | `break` after the memory-floor stop, the not-clean stop, and the two record failures |

The `progress` sites stay in the entry (`progress worktree`, `progress item`), which is the shape the phase table is
read for: `phases_sites` scans the entry, and `phases.tsv`'s `statuses` cell names the kinds those sites print.

## Why not the alternatives

- **A file the row names without a body** (`worktree.sh` today) — the row exists to let a reader find the body from
  the table, and a CLI a phase shells out to answers nothing.
- **A verbatim lift with the `continue`/`break` inside** — measured above: the edges are not the function's, so each
  one becomes a no-op and a run whose item fails to start takes the next item instead of stopping.
- **Splitting the tree creation from the item's start into two files** — both are the worktree phase's subject (the
  tree the run builds in and the branch each item owns), the item names them as one unit, and a second file would
  owe a second row in both tables for one phase.

## The tables, and what reads them

- `layout.tsv` gains the arm's row; `owns` holds both functions and `kinds` is `-` because the arm prints no
  `progress` of its own.
- `phases.tsv`'s `worktree` row keeps its `reads`/`writes`/`statuses`/`order` and changes only `owner`.
- `shared.tsv` gains the arm as a reader of the names the body reads and declares `worktree_phase`; `branch`'s
  assigner moves with the assignment, and `run.sh` stays a reader of it because the site prints it.

## Blast radius, and what the reviewer should check

Files: 7 (two tables, the arm, the entry, the mutation set, the cases file, the case index). Nothing in the arm's
functions is new prose: they are the deleted region's text plus the ten return values, which is what the change's own
evidence compares. The arm's preamble is the one line of code the region did not carry: it sources `child.sh`, because
the memory floor's `host_free_mib` is defined there and `driver#aCallToALaterFilesFunctionFails` refuses a call to a
function of a file the caller has not sourced; the entry sourced it at order 4 before either region ran, so this adds
no behaviour.
