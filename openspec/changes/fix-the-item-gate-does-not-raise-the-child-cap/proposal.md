# The item gate does not raise the child cap

## Why

Issue **#1826**. `tools/loop/child.sh` answered a child's wall-clock bound with the **larger** of two
recorded numbers:

```sh
floor="${LOOP_CHILD_MAX_SECONDS:-2700}"   # 45 min
owes="${LOOP_ITEM_GATE_SECONDS:-0}"       # 120 min
if [ "$owes" -gt "$floor" ]; then printf '%s\n' "$owes"; else printf '%s\n' "$floor"; fi
```

The two measure different things — one phase, and one item's whole gate — and the max() let the item's
gate raise the ceiling of every child. With this project's values (`loop.conf:182` 2700, `loop.conf:461`
7200) every child was given **7200 s**, so the 45-minute bound never fired.

Measured 2026-12-29 and 2026-12-30:

- `#1790` (epic `#1789`) was cut three times with `the child exceeded 7200 s`; its own event stream shows
  the child polling its own gate in `sleep 600` loops (`thinking: "Gate still running (gradle tests). Need
  poll again sleep ~600"`) — the behaviour `prompts/worker.md:65-66` forbids in so many words.
- `#1551` and `#1795` ended the same way; `#1826`'s own attempt was cut by the ceiling it exists to remove.
- **438 cuts against 68 closures** in the window, and three hours in which the loop landed nothing.
- The promise at `loop.conf:1103` — that a child outlasting `LOOP_CHILD_MAX_SECONDS` **blocks** the item
  instead of being retried — could not fire at all, because no child could outlast a bound that was raised.

## What changes

The cap becomes the **phase's own** bound, and only a role that records its own key may raise it. The gate
phase keeps what an item's gate owes through `LOOP_CHILD_MAX_SECONDS_WORKER_GATE=7200`, because a gate child
ended inside its item's cost is a green change the run pays for and then discards — the measurement that
motivated the max() in the first place (`child.sh:19-22`: one gate round of a `tools/loop/**` item cost
971 s over 23 suites, an item owed 2 704 s against the 2 700 s constant, and the child was ended 8 s after
its green `gate-summary.xml`).

## Impact

- `tools/loop/child.sh` — `child_cap <role>`, the role's own key through `loop_core bounds`, and
  `child_cap_key` so the transcript names the bound that ended a child.
- `tools/loop/loop.conf` — the gate role's own key, and the comments that named the old max().
- `tools/loop/run.sh`, `tools/loop/shared.tsv` — the run's header names each role's bound; the now-unused
  `child_max` verb leaves the shared declaration.
- `tools/loop/tests/cases/child.sh`, `loop-case-index.sh`, `loop-mutations.sh`, `layout.tsv` — the case, its
  declaration and its mutation record.
