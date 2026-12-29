## ADDED Requirements

### Requirement: The profile narrows a compiled delta by module and spans back to the whole command

The project's profile SHALL name per-module `<glob>|<command>` pairs above its `*` fallback, so a delta whose
compiled paths lie in one module's source tree SHALL owe that module's task alone. A delta whose compiled paths match
more than one pair — two modules, or a module tree beside a build file only the `*` pair claims — SHALL owe the last
pair's command.

#### Scenario: A delta inside one module asks only that module's task

- **WHEN** the project's profile names one pair per module above a `*` fallback, and a delta's only compiled path is a
  package move under one module's source tree
- **THEN** the plan names that module's task and never the whole-repository command
- **Case**: `gate#aCompiledPackageMoveAsksOnlyItsModule`

#### Scenario: A delta spanning two modules asks the whole command

- **WHEN** the profile names one pair per module above a `*` fallback, and a delta's compiled paths are under two modules
  or under one module beside a build file
- **THEN** the plan names the `*` fallback's whole-repository command and neither module's task
- **Case**: `gate#aCompiledDeltaSpanningModulesAsksTheWholeCommand`
