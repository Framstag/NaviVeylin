# Design — a typed protocol behind an unchanged boundary

## Context

See `proposal.md` — Why. The constraints that decide most of this document:

- **436 shell cases drive the engine by CLI.** They are the only regression net the loop has. Any design that
  makes a case call a library instead of a script re-authors 21 000 lines of test, so the process boundary and
  every exit code stay exactly as they are.
- **The loop repairs its own engine**, about 10 commits a day (304 of 1718 commits in the 30 days to 2026-11-14
  touched `tools/loop`), and those commits are made by children. A compile step in that path is a real cost, to
  be measured rather than dismissed.
- **`tools/issues/core` is the precedent and it works**: 10 dependency-free Java files, `javac --release 17` into
  a digest-keyed staging directory, one refusal when the compiler is absent, `Json.java` throwing on malformed
  input rather than parsing partially.
- **`tools/loop/**` may name no project value**, and the portability check reads `*.java` under `tools/loop`
  already (`tools/check-portability.sh:222`) — the check anticipated this core.
- **The supervision half must stay shell**: process groups (`set -m`), the heartbeat subshell, `pgrep`-based pid
  trees, and the kill of everything the child started. A JVM supervises badly, and a JVM that must die with the
  child's group is a new failure mode in the one place that kills processes.

## Goals / Non-Goals

Goals: each protocol value has a name, a shape and a case; a malformed input is a refusal before anything is
written; the `jq` expressions that re-derive the same counts live in one place; a rename is caught by the
compiler rather than by a full suite.

Non-goals: the supervision, the git work, the tracker, the prompt rendering, and any change to what the scripts
print or what they exit with. Also not a goal: removing the state file's JSON-on-disk shape, which the report and
a person both read.

## Decisions

### D1 — Java by `javac --release 17` into a digest cache, not a Gradle module

Alternatives:

- **A Gradle module (`:loop-tooling`)** (rejected): the engine must be copyable into another project as files
  (`PORTING.md`, "The copy is the distribution model"), and a module makes the tooling a part of the build it is
  meant to judge.
- **Kotlin script / `kotlin-main-kts`** (rejected): a second compiler toolchain and a dependency resolution step
  in a path that must work offline on a fresh clone.
- **Go or Rust, single binary** (rejected): a toolchain the project does not have, in exchange for a supervision
  story that stays shell anyway.
- **Stay in shell with a JSON schema** (rejected as the *whole* answer): it catches a shape but not a name, and a
  schema validated per call is another `jq` fork per value.

Chosen: the issue tooling's exact shape, because the JDK is already a prerequisite, the cache pattern is proven,
and `Json.java` can be copied by value so the two cores share no dependency.

### D2 — The core sits behind the scripts, one call per phase

Alternatives:

- **A core in front** (one Java entry that runs the whole loop) (rejected): re-authors the suite, and it moves the
  supervision into the JVM — two rejected things at once.
- **A call per value** (`jq`'s current shape, one `java` per read) (rejected): a JVM start is ~200–300 ms, so a
  per-value call would cost a run minutes and make the cache the only thing keeping it tolerable.
- **A long-lived daemon the scripts talk to** (rejected): a server, a socket, a lifecycle, and a second process
  the run must reap — for an engine whose whole point is that a script owns the budget.

Chosen: one invocation per phase, with the verbs doing work in batches (`state counts` answers six counts at
once; `spend` folds a whole event file). The measurement in the proposal's "costs to prove" is exactly this
number.

### D3 — The core owns the schema, the file stays JSON on disk

Alternatives:

- **A new store** (SQLite, a binary) (rejected): the report, a person's `jq` and the state's atomic-whole rewrite
  all assume a small JSON document; a store is a second migration for no property this change needs.
- **A JSON Schema file validated by a library** (rejected): a dependency, and the core can hold the same check as
  code with a better error (the field name and the file).

Chosen: the schema lives as code in `State.java` — the accessors that read and the writer that writes, with an
unknown field refused rather than dropped, so the shape is enforced in both directions and a state written by an
older engine is refused with the field named.

### D4 — The core's cases are shell cases that drive the binary

Alternatives:

- **JUnit** (rejected): a test dependency and a second runner in an offline suite whose whole selection mechanism
  (`--files`, `--case`, the bounded pool, the case-declaration check) is shell.
- **A `Cases.java` runner like the issue tooling's** (partly chosen): the issue tooling needs one because its
  policy is data-driven over profiles; the loop's core has no such table, and a second runner would be a second
  summary format for the same suite.

Chosen: `core#` cases in `loop-cases.sh` that run `loop_core <verb> …` against fixtures and assert the JSON. One
harness, one selection, one offline gate; `core_ensure` in the driver compiles once for the whole suite.

### D5 — `verdict` names the shape it could not read, instead of guessing

Alternatives:

- **Keep the greps and only type the state** (rejected): the prose parse is the expensive half — #882's 14.5 Mtok
  was an answer with no verdict line at all, and a typed state does not see it.
- **Treat every unparsable answer as `blocked`** (rejected): that is what happens today, and it hides a child that
  never started behind an item verdict.

Chosen: `verdict` returns `unsupported-shape` with the bytes it read and the reason, and the caller decides — the
one decision the run actually has (retry the class, or record the item). The verb never invents a verdict.

### D6 — `budget` reproduces `state.sh next`'s arithmetic, and `next` keeps its exit codes

Alternatives:

- **Leave the budget arithmetic in shell** (rejected): it is the one place where a stringly comparison decides
  whether a run spends its remaining minutes, and it has the most conditional paths of any verb.
- **Move `next`'s decision into the core and let `next` be a thin wrapper** (rejected for now): `next` exits 0, 3
  and 6, and the run's pause path reads its text; changing who decides is a behaviour change with its own red case,
  not a typing change. This change gives the arithmetic a typed home and a case; the wrapper contract is
  unchanged.

Chosen: `budget` answers one object (the decision, the reason, the item it may work, the resume instant when the
reason is a wait); `state.sh next` prints what it prints today and exits what it exits today.

## Risks / Trade-offs

- **javac in the path of every engine fix** (children fix the engine ~10×/day) → digest cache: the first case of a
  suite compiles once, and a fix that touches one core file recompiles once. Measured in this change (cold and warm
  compile time) so the cost is a number rather than an opinion.
- **A second stringly boundary appears inside the core** (verbs parsed by hand in shell) → each verb's answer is
  one JSON object read by `Json`, and the shell side never splits it; a case asserts one document per verb.
- **Two JSON readers in the tooling** (the issue core's and the loop core's, copied by value) → they are copies on
  purpose (`PORTING.md`: a copy is the distribution model); a divergence is a defect worth a finding, not a
  shared module.
- **The core grows into a second engine** (the failure the `run.sh` split is fighting) → the layout table from
  `run-sh-is-split-along-the-stream` carries a bound per core file too, and the guard census change reports the
  number.
- **An older state file meets a stricter schema** → the writer's refusal names the field, and a run started on a
  state it cannot read stops before an item with a message a person can act on.

## Migration Plan

1. The core's skeleton plus `state` and `verdict`, compiled behind `lib.sh`'s `loop_core`, with the shell side
   still doing its own `jq` work — nothing switched, the cases prove the verb.
2. Switch `report.sh`'s count queries, then `prescreen.sh`'s, each task green.
3. `bounds` and `spend`, then `budget` last — the arithmetic with the most paths goes after the pattern is proven.
4. Retire the `jq` expressions each verb replaces; the count of retired sites is the change's own measure.

Rollback: revert the commit. Every task leaves the scripts' CLIs and exit codes as they were, so the rollback point
is any task boundary and no state shape migrates.

## Open decisions

none
 hold five verbs, 35 tasks and two independent risks, which is the width this epic exists to cut.
 
 Alternatives:
 
 - **Leave the budget arithmetic in shell** (rejected): it is the one place where a stringly comparison decides
   whether a run spends its remaining minutes, and it has the most conditional paths of any verb.
 - **Move `next`'s decision into the core and let `next` be a thin wrapper** (rejected for now): `next` exits 0, 3
   and 6, and the run's pause path reads its text; changing who decides is a behaviour change with its own red case,
   not a typing change. This change gives the arithmetic a typed home and a case; the wrapper contract is
   unchanged.
 
 Chosen: `budget` answers one object (the decision, the reason, the item it may work, the resume instant when the
 reason is a wait); `state.sh next` prints what it prints today and exits what it exits today.
 
 ## Risks / Trade-offs
 
 - **javac in the path of every engine fix** (children fix the engine ~10×/day) → digest cache: the first case of a
   suite compiles once, and a fix that touches one core file recompiles once. Measured in this change (cold and warm
   compile time) so the cost is a number rather than an opinion.
 - **A second stringly boundary appears inside the core** (verbs parsed by hand in shell) → each verb's answer is
   one JSON object read by `Json`, and the shell side never splits it; a case asserts one document per verb.
 - **Two JSON readers in the tooling** (the issue cor
   purpose (`PORTING.md`: a copy is the distribution model); a divergence is a defect worth a finding, not a
   shared module.
 - **The core grows into a second engine** (the failure the `run.sh` split is fighting) → the layout table from
   `run-sh-is-split-along-the-stream` carries a bound per core file too, and the guard census change reports the
   number.
 - **An older state file meets a stricter schema** → the writer's refusal names the field, and a run started on a
   state it cannot read stops before an item with a message a person can act on.
 - **Two case sources, one summary** (the driver merges `Cases --list` with the shell list) → one pool, one
   selection, one summary, one `--case` flag; a case that exists in only one source would never run, so the driver's
   declaration check spans both (`driver#everyCaseDeclaresTheFilesItCanReach` gains a Java subject).
 - **A Java case is slower to write than a shell assertion** (a fixture is code) → the fixtures are the value: a
   verdict matrix that would be 12 shell cases with 12 JVM starts is one Java case with 12 fixtures.
 
 ## Migration Plan
 
 1. The core's skeleton plus `state` and `verdict`, compiled behind `lib.sh`'s `loop_core`, with the shell side
    still doing its own `jq` work — nothing switched, the cases prove the verb.
 2. Switch `report.sh`'s count queries, then `prescreen.sh`'s, each task green.
 3. `bounds` and `spend`, then `budget` last — the arithmetic with the most paths goes after the pattern is proven.
 4. Retire the `jq` expressions each verb replaces; the count of retired sites is the change's own measure.
 
 Rollback: revert the commit. Every task leaves the scripts' CLIs and exit codes as they were, so the rollback point
 is any task boundary and no state shape migrates.
 
 ## Open decisions
 
 none
