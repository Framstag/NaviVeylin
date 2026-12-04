# Design — the child's own prompt arrives whole

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7b

## The two arms the item named, and which one is taken

The item offers (a) exempt the child's prompt path at `GATE_EVIDENCE_BOUND` or above, or (b) start the child with the
prompt's text instead of its path. **(a) is taken**, and not at `GATE_EVIDENCE_BOUND` but at the prompt's own size.

- **(b) is a larger change with a worse failure mode.** The child's first message is a path in every phase, and
  `tools/loop/child.sh` builds it for the worker, the gate child, the tail and the reviewer alike; handing the text
  instead moves the prompt into the command line (an argument bound of its own), loses the path the child's own
  `ctx_read` ranges quote, and leaves `LOOP_CHILD_SESSION`, which is derived from the prompt's basename, with nothing
  to derive from. It also removes a read the item did not ask to remove: the item's own bound is "the read is one, not
  seven".
- **(a) at the prompt's size, not at 4 000.** A 16 386 B prompt at `GATE_EVIDENCE_BOUND` would be cut too. The class
  needs the file's own length, and that length is already bounded above by `LOOP_WORKER_PROMPT_MAX_BYTES` (30 000,
  `tools/loop/loop.conf`), so the exemption cannot be unbounded. `childPromptBound` therefore reads the prompt it was
  given and returns `text.length` — one `readFileSync` per call that touches that path, which is the read the child
  was making anyway, made once by the adapter that already has the file.

## Why the class is one path and not a name pattern

The adapter knows the exact path it wrote and hands over; a pattern (`*/worker-prompt*.md`) would exempt a fixture, a
copy, or another item's prompt that a case or a child laid in scratch — a class a child can widen by naming a file.
So the comparison is `readKey(path) === readKey(LOOP_CHILD_PROMPT)`, the same keyed comparison the repeat-read arm
uses (`tools/pi-trim-result.mjs:334`), and the case asserts the negative arm: a byte-identical file under another name
is still cut at the recorded bound.

## Where it fails closed

`LOOP_CHILD_PROMPT` unset, empty, or a path that no longer exists returns `0`, and `bound = Math.max(bound, 0)` is the
recorded bound — the behaviour before this change. A child started by hand (`bash tools/pi-child-events.sh …`) gets the
same exemption as one started by the run, because the adapter computes the variable from its own argument rather than
from anything the run exports.

## The bound it does not move

`LOOP_TOOL_RESULT_MAX_CHARS` stays 2 000 and `GATE_EVIDENCE_BOUND` stays 4 000: the item's own bound is explicit that
the result bound is right, and this change adds a class beside it. `LOOP_REVIEW_INPUT_MAX_BYTES` is a separate input —
the diff a round is handed — and is not touched.
