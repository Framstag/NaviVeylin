## ADDED Requirements

### Requirement: A step that is stopped rather than running is named before its bound

A gate SHALL name, on its console and in its log, a step whose process group holds a process that is alive but not
running — the state `/proc` reports as `T` — once per step, as soon as a look of its wave poll reads that state,
instead of leaving the step unmentioned until its bound ends it. The bound SHALL remain the only thing that ends such a
step: the line names a fact, it does not end the step, and the step is still the overrun the tally records.

#### Scenario: A stopped step is named once, and the bound still ends it

- **WHEN** a step's command has not ended, it has written no status file, its clock has not reached
  `LOOP_GATE_STEP_MAX_SECONDS`, and a process of its group is in state `T`
- **THEN** one line names the step, the state that was read and the bound that will end it, and no second line is
  printed for that step, while the bound still ends it and the step is still counted as an error of the overrun
- **Case**: `gate#aStoppedStepIsNamedBeforeItsBound`
