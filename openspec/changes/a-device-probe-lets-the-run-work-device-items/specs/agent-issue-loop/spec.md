# Spec Delta — agent-issue-loop

## MODIFIED Requirements

### Requirement: Running an agent elsewhere is a configuration, not a rewrite

The run SHALL be able to start its agent processes somewhere other than the host — a sandboxed or isolated
environment — by changing the configured command alone, and SHALL NOT depend on such an environment being
present. An item needing a device SHALL get the device verdict unless the project declares a probe that answers;
its exit status and the slot it runs in SHALL be all the run reads, and an EMPTY declaration SHALL keep the
verdict.

#### Scenario: The run works with no isolation environment installed

- **WHEN** the run is started on a machine with no sandbox tooling
- **THEN** it works, because the sandbox is one possible value of the configured command
- **Case**: `core#theAgentCommandChainIsOneAnswer`

#### Scenario: The environment holds no tracker credential

- **WHEN** an agent process runs, wherever it runs
- **THEN** it cannot write to the tracker: the run's script owns every write, and the process is given a
  prepared package rather than credentials
- **Case**: none — no case asserts an absence; the property is the run's write path, which is
  `tools/issues/*` and never a child's, and `portability` reads the engine for a credential of its own

#### Scenario: Work needing a device stays on the host

- **WHEN** an item's remaining evidence needs a device attached to the host and the project declares no device
  probe, or declares one that answers no
- **THEN** that is recorded as a device verdict and not attempted inside the agent's environment
- **Case**: `prescreen#deviceItemIsAVerdictNotWork`

#### Scenario: A device the project answers for

- **WHEN** the project declares `checks.deviceAttached` and that probe answers for the slot the run is in
- **THEN** the item is offered like any other, the verdict it had is the verdict it keeps, and the probe's own line
  becomes its evidence, naming the device
- **Case**: `prescreen#aDeviceTheProjectAnswersIsWork`

#### Scenario: A device the probe refuses for this slot

- **WHEN** the probe answers no, because the host has no device or because the device belongs to another slot
- **THEN** the item is a device verdict again, and the probe's line is the evidence beside it
- **Case**: `prescreen#aDeviceTheProbeRefusesStaysAVerdict`
