# Spec Delta — agent-issue-loop

## ADDED Requirements

### Requirement: The loop's protocol values are read and written by one core

The run's state, a child's verdict, the bounds that apply to a role, the spend of a run and the budget's decision SHALL each be read and written through one typed core, and no script SHALL re-derive a value the core answers. The core SHALL be the only place the protocol's vocabulary is spelled.

#### Scenario: The state is written and read by the core

- **WHEN** a run records an item's result and a later reader asks for the run's counts
- **THEN** both go through the core, and the counts equal what the state holds, item by item
- **Case**: `core#theStateIsWrittenByTheCore`

#### Scenario: A verdict is one object, not a line to grep

- **WHEN** a child's answer carries a verdict line and when it carries none
- **THEN** the core answers one object naming the verdict and the line it was read from, or `unsupported-shape` with the bytes it read
- **Case**: `core#aVerdictIsOneObjectNotProse`

#### Scenario: A state the core cannot read is refused

- **WHEN** the state file holds a field the schema does not declare, or lacks one it requires
- **THEN** the core exits 3 naming the field and the file, and writes nothing
- **Case**: `core#theStateAReadCannotParseIsRefused`

#### Scenario: The vocabulary is spelled in one file

- **WHEN** the suite reads the engine for the protocol's own words — a verdict value, a mechanism, a bound name
- **THEN** every spelling is in the core, and a script that spells one fails the case
- **Case**: `core#theVocabularyIsSpelledOnce`

### Requirement: The core is compiled once per source digest, and a missing compiler is one refusal

The core SHALL be compiled on demand with a JDK 17 or newer, into a cache keyed by the digest of its own sources, so a second call with the same sources compiles nothing. A host without a usable compiler SHALL produce one refusal naming the requirement, not a partial run.

#### Scenario: The digest is the cache key

- **WHEN** the core is compiled, then called again with its sources unchanged
- **THEN** the second call compiles nothing and the cache directory the digest names is reused
- **Case**: `core#theDigestIsTheCompileKey`

#### Scenario: One compile serves the whole suite

- **WHEN** a suite of several cases each calls the core
- **THEN** exactly one compile happens, at the first case that asks, and the summary names it once
- **Case**: `core#oneCompilePerDigest`

#### Scenario: No compiler is one refusal

- **WHEN** the compiler on `PATH` is absent or refuses the release the core needs
- **THEN** the engine prints one line naming the JDK it requires and exits 1, and no item is started
- **Case**: `core#aMissingCompilerIsOneRefusal`

### Requirement: A verb answers one JSON document, and a malformed input is a refusal

Each verb SHALL answer exactly one JSON document and nothing else on stdout. An input it cannot read SHALL be refused with exit 3 and the field named; a verb SHALL NOT answer a partially parsed value.

#### Scenario: The answer is one document

- **WHEN** any verb answers
- **THEN** stdout is one JSON document that parses as a whole, and no second document or free text follows it
- **Case**: `core#theAnswerIsOneJsonDocument`

#### Scenario: A malformed input is a refusal

- **WHEN** a verb is handed a document that is not JSON, or one whose required field is absent
- **THEN** it exits 3 naming the field, and stdout stays empty
- **Case**: `core#aMalformedInputIsARefusal`

#### Scenario: No partial parse reaches a caller

- **WHEN** a document parses up to a field and fails after it
- **THEN** the verb answers nothing usable, so a caller cannot read half a state as a state
- **Case**: `core#noPartialParseOnFailure`

### Requirement: The engine's command line and exit codes are unchanged by the core

Every script SHALL keep the command line it accepts, the exit codes it returns (including the hold's 6) and the human text it prints, whether or not it consults the core. A case SHALL be able to select and drive the engine as it did before the core existed.

#### Scenario: The exit codes are the same

- **WHEN** the same run is driven with the core behind the scripts
- **THEN** every script exits the value it exited before, and the hold still exits 6
- **Case**: `core#theExitCodesAreUnchanged`

#### Scenario: One call per phase

- **WHEN** a run drives one item through its phases
- **THEN** the core is invoked once per phase and not once per value, and the count is visible in the run's record
- **Case**: `core#oneCallPerPhase`

#### Scenario: No case needs a new boundary

- **WHEN** the suite runs after the core is behind the scripts
- **THEN** no case's body changed for the core, and each still drives scripts by command line
- **Case**: `core#noCaseNeedsANewBoundary`

### Requirement: The core is an engine file, so the portability check and the case list read it

The core SHALL name no project value and SHALL be read by the portability check as every other engine file is. Its cases SHALL declare it the way a case declares the script it drives.

#### Scenario: A project value in the core is refused

- **WHEN** a core file names a value the project profile declares
- **THEN** the portability check fails and names the file and the value's source
- **Case**: `core#thePortabilityCheckReadsTheCore`

#### Scenario: The core's cases declare the core

- **WHEN** the suite reads a `core#` case's declared files
- **THEN** the declaration names the core directory, and a declaration that omits it fails the case-list check
- **Case**: `core#aProjectValueInTheCoreIsRefused`

### Requirement: The core's cases are the core's own, and the suite lists them with the shell's

A core case SHALL exist in the core's own case list, and the suite SHALL ask that list rather than a second spelling of it. Both lists SHALL be pooled, selected and summarised as one, so a core case is never a case that exists but does not run.

#### Scenario: The core lists its own cases

- **WHEN** the suite starts
- **THEN** it asks the core for its case list and runs every case that list names, and a case defined in the core but absent from the list fails the case-list check
- **Case**: `core#theCoreListsItsOwnCases`

#### Scenario: One summary carries both sources

- **WHEN** a suite run ends
- **THEN** its summary counts the core's cases and the shell's together, and a case selected by name runs whichever source holds it
- **Case**: `core#oneSummaryCarriesBothSources`

#### Scenario: A core case declares the files it can reach

- **WHEN** the core lists a case that carries no declared files
- **THEN** the case-list check fails and names the case, rather than reading it as owed for every delta
- **Case**: `core#aCoreCaseDeclaresItsFiles`
