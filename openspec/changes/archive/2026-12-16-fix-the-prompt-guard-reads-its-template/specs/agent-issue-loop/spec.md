# fix-the-prompt-guard-reads-its-template — delta

## ADDED Requirements

### Requirement: The prompt's bound is measured where the pool cannot move it

The shell suite SHALL give every case a scratch root whose path length does not depend on the pool slot, so that the
figure `run#theWorkerPromptFitsItsBudget` reads against `LOOP_WORKER_PROMPT_MAX_BYTES` moves with the worker prompt's
template and with nothing a run's own tree chooses.

#### Scenario: A case's scratch root is the same length in every slot

- **WHEN** a case runs in one slot of the suite's pool, and ten of the composed worker prompt's substitutions are
  absolute paths under the scratch root that case's trees are built in
- **THEN** the directory the driver names for that slot carries a fixed width, so the same case renders the prompt
  with the same byte count in a one-digit slot and in a two-digit one
- **AND** a slot directory whose name is not its own zero-padded number is refused by name, so a driver that goes back
  to naming the slot in the width of its number is a red case and not a bound that moves with the host's core count
- **Case**: `driver#aCasesScratchRootIsTheSameWidthWhateverTheSlot`
