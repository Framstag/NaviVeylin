# agent-issue-loop — deltas

## ADDED Requirements

### Requirement: A worker prompt names the engine's bookkeeping rules before the gate

The worker prompt SHALL name the engine's three bookkeeping rules: a file past its `tools/loop/layout.tsv` bound has
its row raised in the same commit with the reason beside the number; a case needs its arm in
`tools/loop/tests/loop-case-index.sh` and its row in its cases file; a moved shared name needs
`tools/loop/shared.tsv` regenerated from `layout_shared_awk … rows`. A row raised without its reason SHALL be refused.

#### Scenario: The worker prompt names the bookkeeping rules before the gate

- **WHEN** the worker's prompt is rendered for an item
- **THEN** it names the three bookkeeping rules, the command that regenerates `shared.tsv`, and that a row raised
  without its reason is refused
- **Case**: `prompt#theBookkeepingRulesAreInThePrompt`
