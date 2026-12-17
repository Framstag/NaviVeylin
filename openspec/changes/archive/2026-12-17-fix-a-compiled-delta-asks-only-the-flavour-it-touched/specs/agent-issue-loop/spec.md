## ADDED Requirements

### Requirement: A compiled path owes the command the profile names for its own tree

The gate SHALL read `LOOP_GATE_COMPILED_CMD` as one command, or as a `;`-separated list of `<glob>|<command>` pairs in
the profile's own order: a compiled path SHALL owe the first pair whose glob matches, once per distinct command, and a
value carrying no `|` SHALL keep meaning one command owed by every compiled path. The pre-flight SHALL owe every
command the value names, once each.

#### Scenario: A compiled path owes the first pair its tree matches

- **WHEN** the profile writes `LOOP_GATE_COMPILED_CMD` as a pair for one flavour's source set followed by a `*` pair, and
  a delta's only compiled path is under that source set, and then a delta's only compiled path is under the shared tree
- **THEN** the plan names the flavour's task alone for the first delta and never the `*` pair's command, and names the
  `*` pair's command for the second
- **Case**: `gate#aCompiledPathAsksTheCommandItsTreeOwns`

#### Scenario: The pre-flight owes every compiled command the profile names

- **WHEN** the profile writes `LOOP_GATE_COMPILED_CMD` as two pairs and the gate is asked for the base-red measurement
  narrowed to the second pair's command
- **THEN** the measurement keeps that command rather than refusing it as one no pair of the profile owes, because the
  pre-flight owes every pair and not the delta's
- **Case**: `gate#theBaseRedOwesEveryCompiledCommand`
