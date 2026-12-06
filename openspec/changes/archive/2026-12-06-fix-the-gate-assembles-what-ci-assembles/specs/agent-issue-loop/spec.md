## ADDED Requirements

### Requirement: The gate packages what the pipeline's build step packages

The compiled step SHALL NOT be a test invocation alone. The profile SHALL name the packaging invocation the
pipeline's build step runs in `LOOP_GATE_PACKAGE_CMD`, the gate SHALL owe it by every path
`LOOP_GATE_COMPILED_PATTERNS` makes compiled, and it SHALL run alone, after the compiled step and before the
suites, so that a tree the pipeline would refuse is refused by the run instead of by `main`.

The packaging invocation SHALL be an invocation of its own: the build refuses `-PjvmTestsOnly` beside a packaging
task by name (`app/build.gradle.kts`), so a profile that carries the property and the packaging in one command is
refused rather than obeyed.

#### Scenario: A packaging task the pipeline runs is owed by the compiled paths

- **WHEN** the pipeline's build step runs a Gradle packaging task, and a change touches a path
  `LOOP_GATE_COMPILED_PATTERNS` matches
- **THEN** the gate's plan SHALL name that packaging task's command beside the compiled test invocation
- **AND** the packaging command SHALL NOT carry `-PjvmTestsOnly`, which the tree refuses beside a packaging task
- **Case**: `gate#theCompiledStepPackagesWhatThePipelinePackages`
