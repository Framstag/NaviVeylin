## Why

A child's answer is read by grepping its prose. Five readers hold that reading in one file, sixteen call sites in
`run.sh` depend on them, and the loop's typed core has no verb that reads a report — so the *shape* of a report has no
owner outside bash. Every reader re-derives it, and a shape none of them expected prints nothing rather than failing:

- `tools/loop/evidence.sh:68` `report_verdict` — the `VERDICT:` word
- `:79` `last_line` — the child's own last words when it wrote no report line
- `:90` `answer_complete` — whether the answer arrived whole
- `:101` `gate_answered` — whether the gate phase answered at all
- `:116` `change_answered` — whether the change phase carries a line the arms read

Measured 2026-10-20 and 2026-11-07, twice on the same failure: a round-2 report that ended mid-word (`… and the
post-restore gre`) was read as a refusal and cost a worker round on work that had passed (#224); and a 0-byte
`worker-report.md` was read as "reported success" because the arms read absence as content (#827). Both are one shape
question asked by five greps that do not agree on the answer.

## What changes

The core gains one verb, on the pattern `Bounds.java` and `AgentCommand.java` already set — one JVM start, one JSON
document:

```
loop-core report --file <report> --role <phase>
→ {bytes, complete, verdict, gate, changeAnswered, lastLine}
```

The five bodies in `evidence.sh` become one `loop_core report` each. **Their names and signatures stay**, so the sixteen
call sites in `run.sh` do not move: this is a change of one implementation, not of the protocol's shape.

## What it does not change

The prompt's contract, the keys a report carries, and every reading the run acts on. A report the old readers read as
`PASS` is `PASS`; an answer the old readers called cut is `complete:false`. The change is where the shape is decided,
not what it decides.

## Supersedes

Nothing. `openspec/changes/the-core-reads-the-verdict/` held no artifact when this was authored (an empty
`specs/agent-issue-loop/` and nothing else), which is the open fact #952 records.
