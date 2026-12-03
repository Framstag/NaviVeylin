## Why

A review round carries two routes and nothing put them beside each other. The worker names the guideline section it
worked against in its report's `LOOP-ROUTE:` line (issue #1081), and the reviewer derives its own reading set from the
diff with `bash tools/check-rule-routes.sh --diff` (issue #1113's map) — but no figure compared the two. So a change
written against one section and graded against another passed with the misroute invisible: the report counted that a
route resolved, never that it was the route the round was graded by, and the one question a reader asks of a completed
item — did the guideline make the change correct, or only well described — had no number.

Measured on the items of the 2026-11/12 runs: `report.sh` counted the share of items whose route resolves (issue #1113)
and printed it as one figure; the reviewer's answer was read for its verdict, its blocking count and its findings, and
its reading set was read by nobody.

## What changes

`tools/loop/lib.sh` gains the comparison: `loop_route_set` reads the `doc §id` pairs a report or a change directory
carries, `loop_route_text` words one side of a difference, and `loop_route_divergence` composes the one line both
sides are named in. `tools/loop/run.sh` compares the round's two sets once the round's answer has arrived and hands
the line to `state.sh done --route-divergence`, which records it as `metrics.routeDivergence` (one line, or `null`
where the sets agreed or one side named nothing). `tools/loop/report.sh` prints it beside the route count:
`route divergence: 1 of 1 reviewed item(s) · #21 worker §5 · reviewer §7`.

The reviewer's skeleton (`tools/loop/prompts/reviewer.md`, item 7) now asks for the set it derived, one
`LOOP-ROUTE:` line per section, so an answer names the set it graded by rather than leaving the run guessing.

## What it does not change

The verdict, the blocking count, the round budget and every arm that decides an item's outcome: no arm reads the
divergence, exactly as none reads `metrics.gateRepeat` or `metrics.repeatReads`. A round whose two sets agree, or
whose reviewer named none, closes the way it closed before, and a state written before the field existed prints no
line at all rather than a `0 of 0` that would read as a comparison somebody made.

## Supersedes

None. The item is one of the three open children of #895 (`run-event-stream-is-typed`'s neighbourhood), and the other
two — #952 (the verdict parsed from prose) and #908's remaining two thirds (the bounds, the spend) — are untouched.