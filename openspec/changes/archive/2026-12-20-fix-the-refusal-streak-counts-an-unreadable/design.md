# Design — an unreadable tracker is no refusal in the streak

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7d

## Root cause

`Budget.decide` (`tools/loop/core/Budget.java:183-197`) tests only `result` and `stopReason` for each of the last N
records. A tracker read that failed is recorded by `tools/loop/worktree-arm.sh:84` as `blocked` with
`--verdict unreadable` and no `stopReason`; it therefore matches the refusal streak although it started no child
and reached none of the gate, the provider and the tree the streak's prediction is about.

## The single fix

In `Budget.decide`, read `verdict` beside `result` and `stopReason` and treat `"unreadable".equals(verdict)` as not
a refusal, exactly as `"bound".equals(stopReason)` already is:

```java
String verdict = Json.stringOr(item, "verdict", "");
if (!"blocked".equals(result) || "bound".equals(stopReason) || "unreadable".equals(verdict)) {
    streak = false;
    break;
}
```

The javadoc on `Budget` and the comment beside `cmd_next_head` in `tools/loop/state-queue.sh` state the same
clause. The guideline paragraph in `guidelines/Backlog.recipes.md` section 7d and the requirement in
`openspec/specs/agent-issue-loop/spec.md` change from "such a record is a refusal" to "spends no place in the
refusal streak", and a run whose tracker answers nothing ends on `queue empty`.

Alternatives eliminated by the evidence:

- Raising `LOOP_REFUSAL_STREAK_STOP` buys the same minutes only by making every real refusal streak longer, which
  the issue records as not proposed and the key was derived to avoid.
- A separate outage counter (`LOOP_TRACKER_UNREACHABLE_MAX`) adds a second stop condition and state surface when
  the existing verdict already identifies the record; the issue reserves it only for a run that must not walk the
  queue at all.
- Recording the failure as `cut` would change the writer's result arm and conflate a tracker outage with a phase
  the run's own bound ended, which the same streak already reads differently.

## Blast radius

One core predicate, one comment, one guideline paragraph, one spec requirement + two scenarios, one case + index
row, one mutation row and three layout bounds. The case `state#aBlockAtTheRunsBoundIsNoRefusal` exercises the sibling `bound` exemption and
stays green; the new case pins both the exemption and that refusals after an outage still stop the run.
