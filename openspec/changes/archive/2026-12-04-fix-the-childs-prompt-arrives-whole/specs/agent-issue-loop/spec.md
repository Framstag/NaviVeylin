## MODIFIED Requirements

### Requirement: A child's tool results are bounded and a trim is named

A result a child's tool returns SHALL enter that child's context whole only while it is no longer than the bound
the project records (`LOOP_TOOL_RESULT_MAX_CHARS`); above it, the result SHALL be replaced by its first
`<bound>` characters and one line naming the tool, the size the result had, the bound it was cut to and how to read
the rest. That call SHALL be `ctx_read`'s range call alone — no shell range read — so the notice a child reads and the
phase prompt that quotes it are one string. The trim SHALL be recorded once, with the tool and both sizes, beside the
child's own event stream in the
item's directory, so a reader of the item can re-read the range the notice names. The bound SHALL be applied where a
result passes from the tool to the child — not by asking the child to read less — and `0` SHALL mean no bound.

Two classes SHALL be held above that bound. Gate and evidence output SHALL be held at `GATE_EVIDENCE_BOUND`, keeping
both its ends. The path the adapter hands a child as its own prompt SHALL be held to that file's own length: the
adapter SHALL name the path it started the child with in `LOOP_CHILD_PROMPT`, and a read of exactly that path — the same
path under the key the repeat-read arm compares — SHALL be handed over whole, so the one file every child must read is
no longer paged. A path that is not that one SHALL be cut at the recorded bound even when its content is the same, and
an adapter started with no prompt SHALL exempt nothing.

#### Scenario: A result above the bound is trimmed and named

- **WHEN** a child's tool returns more characters than the recorded bound
- **THEN** the first `<bound>` characters are handed over unchanged, no character of the result past the bound
  reaches the context, and one line names the tool, the size it had, the bound and how to read the rest — which is
  `ctx_read`'s range call alone, with no shell range read beside it
- **Case**: `trim#aResultAboveTheBoundIsTrimmedAndNamed`

#### Scenario: A result at or under the bound is handed over whole

- **WHEN** a child's tool returns at most the recorded bound
- **THEN** the result reaches the context byte for byte, with no notice and no record, so the bound costs nothing
  to the nine results in ten the archive measured under it
- **Case**: `trim#aResultUnderTheBoundIsHandedOverWhole`

#### Scenario: A result between the recorded bound and the one it replaced arrives cut

- **WHEN** a child's tool returns more characters than the project records but fewer than a bound it recorded before
- **THEN** the result is cut at the recorded bound and named, so the number the file holds and not an earlier one
  decides what the child is handed
- **Case**: `trim#aResultBetweenTheNewBoundAndTheOldOneArrivesCut`

#### Scenario: The trim is recorded for the item

- **WHEN** a result is trimmed
- **THEN** one line names the tool, the size it had and the bound it was cut to, beside the child's event stream in
  the item's directory, so a reader of the item can re-read the range instead of trusting a cut line
- **Case**: `trim#theTrimIsRecorded`

#### Scenario: Every child is started with the bound

- **WHEN** an agent process is started for an item
- **THEN** its argv loads the file that applies the bound, immediately before the mode words, and that file is a
  hook on the tool result rather than a flag the agent happens to accept
- **Case**: `adapter#theChildIsStartedWithTheResultBound`

#### Scenario: A child reads its own prompt in one read

- **WHEN** the adapter starts a child with a prompt longer than the recorded result bound, and that child reads the
  path it was handed
- **THEN** the adapter names that path in `LOOP_CHILD_PROMPT`, the read is handed over whole — its tail included and
  with no cut notice — and a file of the same length under another path is still cut at the recorded bound
- **Case**: `adapter#theBoundExemptsTheChildsPrompt`
