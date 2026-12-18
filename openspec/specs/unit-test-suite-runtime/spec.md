# unit-test-suite-runtime Specification

## Purpose

The JVM unit-test suites of the project's modules run to completion in a single invocation inside a
declared, bounded fork budget, and nothing a test creates — background work, retained bitmaps, native
surfaces — outlives that test, so a suite's result is attributable per class and reproducible from a
fresh checkout.

## Requirements

### Requirement: Test-created components release their background work

Every unit test that constructs a component owning long-lived background work — its own coroutine
scope, timers, render loops, a native surface or a large retained bitmap — SHALL release that
component before the test method returns. No background work, retained bitmap or native surface
created by a finished test SHALL remain alive for the remainder of the JVM run.

#### Scenario: Component released when the test returns

- **WHEN** a unit test constructs such a component and the test method returns
- **THEN** the component has been shut down and none of its background jobs is still active

#### Scenario: Every instance of a test class is released

- **WHEN** a test class constructs such a component in its per-test setup for many test methods
- **THEN** every instance that class created is released, including instances whose test method never
  exercised a shutdown path itself

#### Scenario: Shutdown is idempotent

- **WHEN** a test method shuts such a component down itself and the test teardown shuts the same
  instance down again
- **THEN** no exception is raised and the test result is unaffected

#### Scenario: A leak fails the test instead of staying silent

- **WHEN** a component constructed by a test still has active background work after the teardown
  attempt
- **THEN** the test fails, so the leak is attributable to that test class rather than surfacing later
  as an out-of-memory failure of unrelated classes

#### Scenario: Retained render buffers become reclaimable

- **WHEN** a component that retained a rendered bitmap is shut down
- **THEN** the retained bitmap is released and no longer reported by the component's own buffer state

### Requirement: Module unit-test suite completes in a single invocation

The unit-test suite of a module SHALL complete in a single Gradle test invocation within the module's
declared fork budget, writing one result XML per executed test class. A run SHALL NOT require
splitting test classes across multiple invocations, and the suite SHALL also complete in a single
invocation when the coverage instrumentation agent is attached.

#### Scenario: Auto module suite in one invocation

- **WHEN** `:auto:testDebugUnitTest` is executed as one invocation at the module's declared fork budget
- **THEN** all of the module's test classes execute, one result XML exists per executed class, and the
  run completes without `OutOfMemoryError`

#### Scenario: App module suites in one invocation per flavor

- **WHEN** `:app:testMobileDebugUnitTest` or `:app:testAutomotiveDebugUnitTest` is executed as one
  invocation at the module's declared fork budget
- **THEN** all of that flavor's test classes execute, one result XML exists per executed class, and no
  test fails because the JVM ran out of headroom mid-suite

#### Scenario: Coverage report generated in one invocation

- **WHEN** the aggregated coverage report tasks are executed for the Kotlin modules
- **THEN** the same test suite completes in that single invocation and the module's coverage report is
  produced

#### Scenario: Documented procedure needs no batching

- **WHEN** the documented test procedure in `guidelines/Build.md` is followed for a module
- **THEN** it prescribes a single invocation and does not require an operator to split test classes
  into batches

#### Scenario: Failures stay attributable

- **WHEN** a test class in the suite fails
- **THEN** the failure is reported for that class with its own result XML, and the run does not end in
  a memory failure that leaves the suite without per-class results

### Requirement: Unit-test fork budget is declared and bounded

A module whose unit-test suite cannot complete within the build plugin's default fork heap SHALL
declare its fork budget in that module's build script: a heap ceiling and, when a single fork cannot
hold the suite, a fork cadence that bounds the peak. The declared values SHALL apply to a fresh
checkout without local configuration and SHALL be accompanied by the measurement that justifies them.

#### Scenario: Declared budget is applied to the fork

- **WHEN** a module's unit tests run
- **THEN** the test JVM is launched with the declared heap ceiling and a fresh JVM is started at the
  declared fork cadence

#### Scenario: Peak memory stays inside the declared bound

- **WHEN** the declared fork cadence is reached during a suite run
- **THEN** the remaining test classes continue in a fresh JVM and the heap of a single fork stays
  within the declared ceiling

#### Scenario: Budget is reproducible from a fresh checkout

- **WHEN** a fresh checkout runs the module's unit tests without any local Gradle configuration
- **THEN** the same fork budget applies

#### Scenario: Budget values are justified by a measurement

- **WHEN** a module's declared fork budget is introduced or changed
- **THEN** `guidelines/Build.md` records the suite, the class and test counts, and the measured heap
  headroom that justify the declared values

### Requirement: Unit-test parallelism is declared and result-preserving

A module SHALL declare, together with its fork budget, how many test JVMs may execute concurrently, and
that declaration SHALL apply to a fresh checkout without local configuration. A suite executed with the
declared number of concurrent JVMs SHALL write one result XML per executed class and SHALL report the
same failing classes as the same suite executed in a single JVM.

#### Scenario: Declared concurrency applies to a fresh checkout

- **WHEN** a module's unit tests run
- **THEN** at most the declared number of test JVMs run concurrently and each is launched with the
  declared heap ceiling

#### Scenario: The failure set is unchanged by concurrency

- **WHEN** a module's suite runs with the declared number of concurrent JVMs
- **THEN** its failing classes are exactly the failing classes of the same suite run in a single JVM

#### Scenario: Per-class results survive concurrency

- **WHEN** test classes execute in concurrent JVMs
- **THEN** every executed class has its own result XML and the run ends with a verdict rather than a
  memory failure or a lost result file

#### Scenario: Declared concurrency is justified by a measurement

- **WHEN** a module's declared concurrency is introduced or changed
- **THEN** the module's budget note and `guidelines/Build.md` record the concurrency, the wall time and
  peak memory measured at it, and the failure set observed at that concurrency

### Requirement: A unit test controls the time its subject waits on

A unit test SHALL decide its outcome from the behaviour under test and from time it controls, never from
wall-clock elapsed time or a real-thread wait. A case whose subject decides from a time window SHALL
advance an injected time source or the test scheduler instead of sleeping; a case that awaits a state
change SHALL await the observable state on that scheduler instead of a deadline computed from the system
clock.

#### Scenario: Injected time instead of a real clock

- **WHEN** a case exercises behaviour that depends on a staleness or throttle window
- **THEN** the case advances the injected time source past that window and the behaviour is observed
  without the case waiting for real time to elapse

#### Scenario: Awaiting state, not a deadline

- **WHEN** a case awaits a state change published by a component that works off the test thread
- **THEN** the case drives the work on the test scheduler and awaits the observable condition
- **AND** no test helper computes a deadline from the system clock or paces itself with a sleep

### Requirement: A module's failure set is independent of host load and concurrency

The module's failing classes SHALL be the same whether its suite runs on an idle host or a loaded one, at the declared
concurrency or in a single JVM. A case whose assertion reads rows a screen builds from a value the screen resolves
asynchronously SHALL await that slice — its rows, their order and its page row — and SHALL NOT await a proxy of it, such
as the loading row disappearing: on a loaded host the two hops land in either order, so the proxy is met by a template
built before the answer.

#### Scenario: Load does not change the failure set

- **WHEN** the module's suite runs at the declared concurrency while the host is otherwise loaded
- **THEN** the failing classes are exactly those of the same suite run on an idle host in a single JVM

#### Scenario: A formerly flaky case is decided by its subject

- **WHEN** the previously load-dependent cases run inside the full module suite
- **THEN** each is green in a forced repeated run whose tallies are recorded, and none of them passes
  or fails on the strength of elapsed real time

#### Scenario: The awaited car-list slice is the one the host's capacity builds

- **WHEN** the stored search history lands before the host's row capacity answer does, so the screen publishes a
  template built from the Car App Library's default 6 rows
- **THEN** the template a case waits on SHALL be the slice the host's capacity builds — `query-1 … query-8` with
  `More (3)` — and never the default-bound `query-1 … query-6` with `More (5)`
- **Case**: `auto: SearchHistoryScreenTest.theLoadedSliceIsTheHostsCapacitySlice`

### Requirement: Wall-clock waits in test sources are refused by a build check

A unit test or test helper SHALL NOT pace itself with a fixed sleep, SHALL NOT compute an await
deadline from the system clock, and SHALL NOT block a thread on a condition an injected time source or
the test scheduler can drive. A build check SHALL refuse those patterns in every test-bearing module,
naming the file and line. The check has no exception list: a wait that cannot be converted SHALL be
replaced by driving the seam, never declared as an allowed wait.

#### Scenario: A new fixed sleep fails the build

- **WHEN** a test source paces a case with a fixed sleep
- **THEN** the check fails the build and names the offending file and line

#### Scenario: A system-clock deadline loop fails the build

- **WHEN** a test helper awaits a condition until a deadline computed from the system clock
- **THEN** the check fails the build and names the offending helper

#### Scenario: Converting a wait keeps the behaviour covered

- **WHEN** a waiting case is converted to advance an injected time source or the test scheduler
- **THEN** the case exercises the same behaviour as before, with its result decided by that controlled
  time rather than by elapsed real time

#### Scenario: The refused patterns stay refused

- **WHEN** the check is run against the test sources of the test-bearing modules
- **THEN** it names every remaining wait it finds and passes only for the sources that contain none

### Requirement: A Compose case starts from a repaired sandbox

A `:app` Compose test class SHALL repair the Robolectric sandbox's Compose dispatcher and its snapshot-apply
notifications before its Compose rule runs, because both are sandbox-wide state that outlives a test while the
callbacks that drain them do not.
A Compose case SHALL NOT fail because a previously finished case in the same sandbox left that dispatcher
believing a dispatch is in flight, or left the sandbox's `GlobalSnapshotManager` unable to send an apply
notification, and the repository SHALL fail a run that adds a Compose test class without that repair.

#### Scenario: A Compose case follows a plain case that wrote Compose state

- **WHEN** a non-Compose case writes a Compose snapshot state in a sandbox where a Compose case has already run
- **AND** that case ends without the paused main looper draining the dispatch the write posted
- **THEN** the next Compose case in that sandbox still reaches idle, and its `setContent` does not spend an
  idling budget it cannot satisfy
- **AND** the state the repair leaves behind is the state a fresh sandbox is in, so the repair cannot be
  observed by the case it precedes

#### Scenario: A Compose case follows a sandbox that can no longer send apply notifications

- **WHEN** the sandbox's `GlobalSnapshotManager` has lost the consumer coroutine that carries out
  `Snapshot.sendApplyNotifications()`, so its once-per-write latch is stuck and it never sends again
- **AND** a Compose case writes a snapshot state while it attaches its view, which is the write the sandbox
  cannot notify about
- **THEN** the case still reaches idle, because the repair applies what is pending and replaces that
  notification with a kick per global write that carries no latch of its own, so a kick the per-test reset
  drops is re-posted by the next write

#### Scenario: The stranded work is dropped, not run

- **WHEN** the repair finds the sandbox's dispatcher armed
- **THEN** it drops the work stranded by the finished case and clears the dispatcher's scheduled-dispatch flags
- **AND** it does not resume that work, because resuming a finished case's continuation touches that case's
  torn-down objects and fails the case it is meant to protect

#### Scenario: A class without the repair fails the run that adds it

- **WHEN** a Compose test class is added to `:app` without declaring the sandbox repair before its Compose rule
- **THEN** the run's own text check names the file, so the invariant does not depend on a reviewer noticing it
- **AND** no test needs to be executed for that verdict

#### Scenario: The repair does not hide a genuinely stuck composition

- **WHEN** a Compose case cannot idle for a reason of its own — an infinite composition loop, or a further
  sandbox-wide condition the repair does not cover
- **THEN** the case fails with its own idling diagnosis, and the repair is not read as evidence that the suite
  cannot produce that failure

### Requirement: A published work state is true when it is read

A component that publishes a state for a test to await SHALL publish a state that is true of the moment the
case reads it: work handed to the component SHALL take it out of the state a case treats as idle, the
transition SHALL be made under the lock the reader takes, and a case that must know a piece of work is
*finished* SHALL await the finished work's own state rather than the component's idleness.

#### Scenario: Handed work is not an idle worker

- **WHEN** a case hands the component work that does not signal the worker, after parking it, and then asks
  whether it is parked
- **THEN** the answer is not parked, so a case that reads the component's output on that answer reads it
  after the work was taken up rather than before

#### Scenario: A reader and the transition share one lock

- **WHEN** the transition out of the state and the reader's question are inspected
- **THEN** both happen under the same lock, so no reader observes the state of a moment the worker has
  already left

#### Scenario: A flush is awaited as a flush

- **WHEN** a case must know that a flush has happened before it reads the file
- **THEN** it awaits the flush's own published state — a count of finished batches, which only grows — rather
  than the worker being idle, which is also false while the flush's tail is still pending and which a stale
  flag used to answer before this requirement

### Requirement: A diagnostics assertion is attributed to the lines its own case wrote

A case that asserts on the diagnostics log SHALL decide its result from the lines its own subject wrote, and
SHALL NOT decide it from the whole contents of the configured file: the target `DiagnosticsLog.initForTest`
installs is process-wide, so work another class left running logs into it while the case holds it, and a count,
a `single()` or a whole-file substring measures those lines too. A case identifies its own lines by the tag or
marker only its subject's message carries.

#### Scenario: A foreign line does not decide the fallback case

- **WHEN** a line another class logged is in the file while the unusable-stored-source case asserts the
  fallback line's text and the absence of a coordinate
- **THEN** the case passes on its own line; an own line that carried a coordinate, that was duplicated or
  missing, or that named a value other than the stored one would fail it
- **Case**: `SettingsStorageSourceTest.unknownStoredSourceFallsBackToBuiltIn`

#### Scenario: A foreign line is not counted as a post

- **WHEN** a line another class logged is in the file while the host-send case asserts that one post was
  recorded
- **THEN** exactly the one `HOST NOTIF post` entry is counted
- **Case**: `NotificationHostSendLoggingTest.aPostIsRecordedWithItsContentAndTimestamp`

#### Scenario: A sequence of posts is counted as posts

- **WHEN** a line another class logged is in the file while the case asserts that two posts produced two
  entries
- **THEN** exactly the two `HOST NOTIF post` entries are counted
- **Case**: `NotificationHostSendLoggingTest.everyPostAddsExactlyOneEntry`

#### Scenario: A foreign line is not a fallback line

- **WHEN** a line another class logged is in the file while the repository-without-a-URL case asserts its own
  fallback line
- **THEN** exactly the one `repository source without a base URL` entry is asserted on
- **Case**: `SettingsStorageSourceTest.repositorySourceWithoutAUrlFallsBackToBuiltIn`

#### Scenario: A foreign line is not a fault record

- **WHEN** a line another class logged is in the file while the confined-fault case reads the record it
  expects
- **THEN** the single `ENGINE_FAULT_TAG` record is the one asserted on
- **Case**: `EngineFaultHandlerTest.aConfinedFaultIsRecordedWithOriginAndStackTraceAndPublishedOnce`

#### Scenario: A foreign line is not a second fault record

- **WHEN** a line another class logged is in the file while the case asserts that a throwing publish still
  left exactly one record
- **THEN** exactly the one `ENGINE_FAULT_TAG` record is counted
- **Case**: `EngineFaultHandlerTest.aThrowingPublishCannotEscapeTheHandlerAndTheRecordStillLands`

#### Scenario: A foreign line is not a fault record for the file assertion

- **WHEN** a line another class logged is in the file while the logcat-and-file case asserts the record
  reached the file
- **THEN** exactly the one `ENGINE_FAULT_TAG` entry is counted in the file
- **Case**: `EngineFaultHandlerTest.theHandlerMirrorsToLogcatAndTheRecordReachesTheFile`

#### Scenario: A foreign line is not a surface entry

- **WHEN** a line another class logged is in the file while the surface-lifetime case asserts one adopt and
  one release
- **THEN** exactly the two `HOST surface` entries are counted, in that order
- **Case**: `SessionCarSurfaceHostTest.surfaceLifetimeIsRecordedForDiagnosis`

#### Scenario: A foreign line is not the calculation record

- **WHEN** a line another class logged is in the file while the route-calculation case asserts its own entry
  reached the file
- **THEN** exactly the one `ROUTE calc done:` entry is counted in the file
- **Case**: `NavigationEngineCalculationStateTest.theEndOfACalculationIsRecordedWithoutCoordinates`

#### Residual paths outside this change

The rule binds the scenarios above and every case added or converted after them. Four shapes that predate the
change still decide from the whole file and keep their shape here; naming them keeps the rule's scope honest:

- `app/src/test/java/com/naviveylin/ui/route/RouteGeometryTest.kt:110` — `.last { }` on the shared `ROUTE` tag
- `app/src/test/java/com/naviveylin/navigation/NavigationEngineRerouteTest.kt:486` — `single { }` on the shared
  `REROUTE` tag, which a foreign line makes throw
- `auto/src/test/java/com/naviveylin/auto/CarHostGuardsTest.kt:69` — a whole-sink negative,
  `entries().none { it.contains("rejected") }`
- `auto/src/test/java/com/naviveylin/auto/SessionLogTest.kt:70` — the same negative shape on `geo:1.0,2.0`

Scenarios 5–7 attribute at tag level (`ENGINE_FAULT_TAG`), the weakest form the rule allows: a foreign record
carrying that tag would still be counted.

### Requirement: A test class that loads the JNI stub declares no sandbox pin

A test source file in a module that ships the host JNI stub (`src/test/jniLibs/libosmscout_client_java.so`) that
loads that stub SHALL NOT pin a Robolectric sandbox: no line-anchored `@Config(… sdk …)` and no
`@GraphicsMode(…)` on such a file. A run that adds such a pin SHALL fail, naming the file and the line.

#### Scenario: A stub-loading class that pins a sandbox fails the case

- **WHEN** the test sources of the stub-shipping modules are read and one file names the `com.framstag.libosmscout.client`
  package (whose `OSMScoutClient` static initializer calls `System.loadLibrary`) while declaring a line-anchored
  `@Config(… sdk …)` or `@GraphicsMode(…)`
- **THEN** the case fails and its message names the file, the line and the annotation it found
- **Case**: `JniStubSandboxRuleTest.noTestClassThatLoadsTheStubPinsTheSandbox`

#### Scenario: Both stub modules are read

- **WHEN** the case scans the `:app` and `:auto` test sources
- **THEN** each module root contributes at least one file, so neither root can go unread and leave the first
  scenario passing on an empty list
- **Case**: `JniStubSandboxRuleTest.everyStubModuleIsScanned`

#### Scenario: The detector reports a pinned stub-loading class

- **WHEN** the detector is given a fixture that imports the client package and declares a line-anchored
  `@Config(sdk = …)`
- **THEN** it reports exactly one finding and that finding names the fixture's line
- **Case**: `JniStubSandboxRuleTest.aPinnedStubLoadingClassIsReported`

#### Scenario: The detector reports a stub-loading class that pins a graphics mode

- **WHEN** the detector is given a fixture that imports the client package and declares a line-anchored
  `@GraphicsMode(GraphicsMode.Mode.NATIVE)` and no `@Config(… sdk …)`
- **THEN** it reports exactly one finding and that finding names the fixture's line, so the second refused form
  is measured rather than stated only
- **Case**: `JniStubSandboxRuleTest.aGraphicsModeOnAStubLoadingClassIsReported`

#### Scenario: A pinned class that loads no stub is allowed

- **WHEN** the detector is given a fixture that declares a line-anchored `@Config(sdk = …)` and names no client
  package
- **THEN** it reports no finding, so the rule does not forbid a sandbox pin as such
- **Case**: `JniStubSandboxRuleTest.aPinnedClassThatLoadsNoStubIsAllowed`

#### Scenario: A qualifier on a stub-loading class is allowed

- **WHEN** the detector is given a fixture that imports the client package and declares
  `@Config(qualifiers = "de")` with no sdk argument
- **THEN** it reports no finding, because a qualifier is applied per test and starts no second sandbox, so the
  locale cases stay legal
- **Case**: `JniStubSandboxRuleTest.aQualifierOnAStubLoadingClassIsAllowed`

#### Scenario: The unpinned engine class keeps its cases in the default sandbox

- **WHEN** the engine class that used to pin SDK 34 runs in the suite with no sandbox annotation on the class
- **THEN** its six cases still pass, so removing the pin changed no measured behaviour; which SDK level the
  default sandbox resolves to is not asserted here
- **Case**: `NavigationEngineAcquisitionTest.acquire_withRoute_startsNavigation`

Scope of the case, so the claim is not wider than the evidence: the scan reads `*.kt` files under each
stub-shipping module's `src/test/java`, so a module-wide sandbox pinned in `src/test/resources/robolectric.properties`
(`:auto` carries `sdk=34` there) is outside this requirement, and so is a file that reaches the stub without
naming the client package. The case lives in `:app`, so a `:auto`-only test run enforces nothing on `:auto`
sources; the gate runs both modules.

### Requirement: A test source declares the opt-in its experimental time control needs

A unit-test or test-helper source that imports a `kotlinx.coroutines.test` declaration outside the pinned
library's stable set — `runTest`, `TestScope`, `TestDispatcher`, `StandardTestDispatcher`,
`TestCoroutineScheduler` — SHALL name `ExperimentalCoroutinesApi` in an `@OptIn` or `@file:OptIn`
declaration, which the compiler otherwise demands at every call site. A test case SHALL refuse such a source
and name it, with no exception list. The rule is the counterpart of `guidelines/Build.md` §4.

#### Scenario: A test source without the declaration is named

- **WHEN** a test source imports and calls the experimental time control without naming the opt-in
- **THEN** the case fails and names that source — exercised by
  `CoroutinesTestOptInGateTest.aTestSourceThatUsesTheExperimentalTimeControlWithoutTheOptInIsNamed`

#### Scenario: The test-bearing sources need no missing-opt-in warning

- **WHEN** the case is run against the test sources of the units the four unit-test compile tasks cover
  (`:app`, `:auto`, `:core`)
- **THEN** it reports no source — an imported experimental name that is never called is a finding too, so
  such an import is dropped rather than declared — exercised by
  `CoroutinesTestOptInGateTest.everyTestSourceThatUsesTheExperimentalTimeControlDeclaresTheOptIn`

### Requirement: A test that builds the search-history repository wires its I/O hop

Every unit test or test helper that constructs a `SearchHistoryRepository` SHALL point that repository's I/O hop
(`defaultDispatcher`) at a dispatcher the test drives. The repository SHALL keep its production value
(`Dispatchers.Default`) and its production ordering: the repair is confined to test sources.

#### Scenario: Every construction in the module's test sources is wired

- **WHEN** the test sources of every test-bearing module are read and the repository's construction is found in
  them
- **THEN** every construction names a dispatcher the test drives and none is reported
- **Case**: `SearchHistoryDispatcherRuleTest.noTestLeavesTheSearchHistoryRepositoryIoHopOnAProductionDispatcher`

#### Scenario: A chained wiring is accepted

- **WHEN** a construction points the hop at the test's dispatcher through a chained `.also { … }` or
  `.apply { … }` on the construction itself
- **THEN** the check accepts it, so the form the repair writes is the form the check reads
- **Case**: `SearchHistoryDispatcherRuleTest.aChainedWiringIsAllowed`

#### Scenario: A property wired later in the same file is accepted

- **WHEN** a test assigns the repository to a property and points that property's hop at the test's dispatcher
  later in the same file — the form the class setup methods already use
- **THEN** the check accepts it, so the rule does not force one spelling on every test class
- **Case**: `SearchHistoryDispatcherRuleTest.aNameWiredLaterInTheFileIsAllowed`

### Requirement: An unwired search-history hop is refused from the sources alone

A host check over the test sources SHALL refuse a `SearchHistoryRepository` construction that leaves its I/O hop
at the repository's production value, and its finding SHALL name the file and the line.

#### Scenario: A construction that leaves the hop at the production value is refused

- **WHEN** a test source constructs the repository and never names the hop's dispatcher
- **THEN** the check fails and its finding carries the file, the line and the construction, so the site can be
  repaired without running the suite
- **Case**: `SearchHistoryDispatcherRuleTest.anUnwiredConstructionIsReported`

#### Scenario: A module whose sources disappear fails the check

- **WHEN** a declared test-source root no longer exists — a module was renamed or removed
- **THEN** the check fails instead of scanning nothing, so the invariant cannot be lost silently
- **Case**: `SearchHistoryDispatcherRuleTest.everyTestBearingModuleIsScanned`

Scope of both requirements, so the claim is not wider than the case: the obligation binds
`SearchHistoryRepository`'s hop only. The sibling seams of the same shape — `FavoriteRepository.kt:101`,
`MapCanvasViewModel.kt:431`, `RoutePanelViewModel.kt:228`, `AddressBookViewModel.kt:62` (all named
`defaultDispatcher`) and `MemoryPressureResponder.kt:87` (named `dispatcher`) — are outside it: this change
neither sweeps their tests nor reads them, and extending the guard to them is a separate item. The scan reads `*.kt` under each test-bearing module's
`src/test/java`, so a construction that lives in another module or is reached by reflection is outside it; and
the check lives in `:app`, so a `:auto`-only run enforces nothing on `:auto` sources.

### Requirement: A row count is read only once the screen's page capacity is known

A case that asserts how many rows a `DiagnosticsScreen` page holds SHALL await the page the connected
host's capacity builds, never the publication of the entries alone. A case SHALL assert over the rows its own
case wrote, never over a whole diagnostics window the screen also writes into. A case that builds such a
screen SHALL release it before it returns.

#### Scenario: The count waits for the host's capacity

- **WHEN** a case asserts how many rows the diagnostics screen's page holds, and the fake host reports a
  capacity other than the library default
- **THEN** the case SHALL await the page built from the host's capacity, so the count it reads is the page
  the host displays and not the default the screen starts from
- **Case**: `DiagnosticsScreenTest#theDiagnosticsListFitsTheHostsCapacity`

#### Scenario: A page's count waits for its own screen's capacity

- **WHEN** a page row is opened and the case counts the rows of the page it opened
- **THEN** the case SHALL await that page's host-built rows before asserting them, so the page it counts is
  the one the host displays
- **Case**: `DiagnosticsScreenTest#thePageRowOpensTheNextSliceOfTheWindow`

#### Scenario: The newest-first order is asserted over the case's own entries

- **WHEN** the diagnostics window holds the entries the case wrote plus a measurement line the screen wrote
  after them
- **THEN** the case SHALL assert the disclosure opens the list and its own entries follow newest-first, and
  SHALL NOT assert the window's total
- **Case**: `StartupScreensTest#diagnosticsScreenShowsNewestFirst`

### Requirement: A helper that awaits a state fails by naming it

A test helper that awaits an observable state SHALL NOT return the state it holds when its hang-guard window
expires: the expiry SHALL fail the case with a message that names the awaited state and the state that was
observed, so an unmet precondition is never reported at the call site as a count or a value mismatch.

#### Scenario: An awaited state that never arrives fails by name

- **WHEN** a case awaits an observable state through a helper and the helper's hang-guard window expires
  before the state arrives
- **THEN** the case fails with a message naming the awaited state and the state observed at expiry, rather
  than returning a state its call site compares as if the awaited state had arrived
- **Case**: `StartupScreensTest#awaitRowsNamesTheStateThatNeverArrived`

### Requirement: A coordinate check decides on the record's fields, not on the line's timing numbers

A case that asserts a diagnostics record carries no coordinate SHALL decide it from the fields the record's own
marker introduces, and SHALL NOT decide it from a substring of the whole line: the reader prefixes every line
with `[yyyy-MM-dd HH:mm:ss.SSS]`, whose `ss.SSS` field reads `13.412` at second `:13`, and a record also carries
its own measurements (`duration=13ms`, `deviation_m=40.0`) — so a clock reading or a measurement satisfied the
check and the case's result was decided by elapsed real time (issue #728).

#### Scenario: A stamp that reads like a coordinate is not one

- **WHEN** the calculation record is read from a file whose stamp is `[2026-11-03 13:41:13.412]` and whose
  `duration=` field is `13ms`
- **THEN** the case decides on the record's own key set and on the coordinate shape of each field value, and
  stays green
- **Case**: `NavigationEngineCalculationStateTest.theEndOfACalculationIsRecordedWithoutCoordinates`

#### Scenario: A distance field is not a position

- **WHEN** the reroute record's `deviation_m=` value is a decimal distance and the line's stamp carries seconds
  `52` with milliseconds `5xx`
- **THEN** the case decides on the record's own `offroute_ms`, `confirm_ms` and `deviation_m` fields, and stays
  green
- **Case**: `NavigationEngineRerouteTest.aConfirmedRerouteWritesTheLatencyDiagnosticLine`

#### Scenario: A coordinate in the record still fails the case

- **WHEN** a position field is interpolated into the calculation record
- **THEN** the case fails, naming the field the schema does not allow
- **Case**: `NavigationEngineCalculationStateTest.theEndOfACalculationIsRecordedWithoutCoordinates`

### Requirement: A finished case's screen is joined before Main is restored

A unit-test rule that installs `Dispatchers.Main` SHALL stop every car screen the finished case built and SHALL wait
until that screen's scope is complete before it calls `Dispatchers.resetMain()`. The wait SHALL re-run the caller's
drain — the case's test scheduler and the paused main looper — instead of blocking the thread that owns that
scheduler, SHALL be bounded, and SHALL fail the case when the bound expires.

#### Scenario: The screen of a finished case is stopped before the next case installs Main

- **WHEN** a case leaves a coroutine of a screen it built dispatching on `Dispatchers.Main`, and the case's body
  returns
- **THEN** the screen's scope is no longer active when the next case installs its Main dispatcher
- **AND** `Dispatchers.Main` is usable in that next case, raising no
  `Dispatchers.Main is used concurrently with setting it`
- **Case**: `MapScreenTeardownTest#bTheFinishedCasesScreenIsStoppedBeforeMainIsRestored`
  (`auto/src/test/java/com/naviveylin/auto/map/MapScreenTeardownTest.kt:128`)

#### Scenario: The teardown waits for a cancel that returns immediately

- **WHEN** the finished case's screen holds work at a point its `cancel()` cannot interrupt
- **THEN** the teardown returns only after that work has completed
- **AND** the registry reports no screen of the finished case outliving its teardown
- **Case**: `MapScreenTeardownTest#bTheFinishedCasesScreenIsStoppedBeforeMainIsRestored`
  (`auto/src/test/java/com/naviveylin/auto/map/MapScreenTeardownTest.kt:128`)

### Requirement: A finished case's ViewModel is joined before Main is restored

A unit-test rule that installs `Dispatchers.Main` SHALL stop every `MapCanvasViewModel` the finished case built and
SHALL wait until its `viewModelScope` is complete before it calls `Dispatchers.resetMain()`. The wait SHALL re-run
the caller's drain — the case's test scheduler — instead of blocking the thread that owns that scheduler, SHALL be
bounded, and SHALL fail the case when the bound expires.

#### Scenario: The ViewModel of a finished case is stopped before the next case installs Main

- **WHEN** a case leaves a coroutine of a `MapCanvasViewModel` it built dispatching on `Dispatchers.Main`, and the
  case's body returns
- **THEN** the ViewModel's `viewModelScope` is no longer active when the next case installs its Main dispatcher
- **AND** `Dispatchers.Main` is usable in that next case, raising no
  `Dispatchers.Main is used concurrently with setting it`
- **Case**: `MapCanvasViewModelTeardownTest#bTheFinishedCasesViewModelIsStoppedBeforeMainIsRestored`
  (`app/src/test/java/com/naviveylin/platform/map/MapCanvasViewModelTeardownTest.kt:101`)

#### Scenario: The teardown waits for a cancel that returns immediately

- **WHEN** the finished case's `MapCanvasViewModel` holds work at a point its `cancel()` cannot interrupt
- **THEN** the teardown returns only after that work has completed
- **AND** the registry reports no ViewModel of the finished case outliving its teardown
- **Case**: `MapCanvasViewModelTeardownTest#bTheFinishedCasesViewModelIsStoppedBeforeMainIsRestored`
  (`app/src/test/java/com/naviveylin/platform/map/MapCanvasViewModelTeardownTest.kt:101`)
