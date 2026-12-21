## ADDED Requirements

### Requirement: A chain of single-call turns carries a batch nudge in the request

After `LOOP_BATCH_NUDGE_TURNS` consecutive single-call assistant turns, a child's request SHALL append one line asking to batch independent reads, greps and sed calls, in the request only, never the stored transcript. A two-call turn SHALL break the chain; `0` or an absent key SHALL leave every request unchanged. Each such request SHALL append one `LOOP-BATCH-NUDGE` record line beside the event stream; the adapter SHALL read the key from `tools/loop/loop.conf`, handing `0` when absent.

#### Scenario: Three single-call turns carry the nudge, and a two-call turn does not

- **WHEN** a child's request is built from a transcript of three consecutive assistant turns that each carried one
  tool call, and again from three turns that carry two tool calls, from a chain a two-call turn breaks, and with the
  recorded key `0`
- **THEN** the first request carries one appended line `[LOOP-BATCH-NUDGE: 3 single-call turns — batch independent
  reads/greps/sed into one turn]`, the session's own transcript still holds its messages unchanged, each request that
  carried the line appends one `LOOP-BATCH-NUDGE` record line, and the two-call, broken-chain and zero-key requests
  carry no nudge and append no record line
- **Case**: `repeat#aThirdSingleCallTurnAddsTheNudge`

#### Scenario: The key the adapter hands is the one the project records

- **WHEN** the adapter starts a child with the project's `tools/loop/loop.conf`, and again with a configuration that
  records no `LOOP_BATCH_NUDGE_TURNS`
- **THEN** the child's environment carries the number the project recorded for `LOOP_BATCH_NUDGE_TURNS`, and a
  configuration that records no such key hands `0`
- **Case**: `adapter#theChildIsStartedWithTheResultBound`
