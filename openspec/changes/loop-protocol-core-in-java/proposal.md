# Proposal — the loop's protocol becomes typed, behind the boundary it already has

## Why

The loop's *protocol* — what a run's state holds, what a child's answer means, what a bound fired, what the spend
was — is strings end to end. Measured 2026-11-14:

- **136 `jq` call sites** in the engine (`state.sh` 37, `report.sh` 47, `prescreen.sh` 30, `run.sh` 22, `lib.sh`
  10), each a string expression over an untyped document, none of them unit-tested on its own;
- **child verdicts are parsed from prose** — `report_verdict`, `last_line`, `answer_complete`, `gate_answered`,
  `change_answered` grep an answer for a line and hope the shape holds, which is why the 2026-11-14 run that
  exited 0 with a 0-byte answer cost 14.5 Mtok (issue #882);
- **the protocol's vocabulary is a set of magic strings** — `LOOP_HOLD=6`, `resume-at <epoch>`, `verdict:`,
  `result == "cut"`, `mechanism=bound`, a `bound` pair — declared nowhere and checked nowhere;
- **refactoring is unsafe**: 67 shell functions share a namespace and 210 guards have no unit test, only
  end-to-end cases, so a rename is proven by running the whole suite or by a device run at Mtok cost.

None of that is shell's fault; it is the absence of a type. The property this change buys is the one shell
cannot give: a name, a shape and a case for each protocol value, checked before a run spends anything.

## What Changes

- **A typed core**: `tools/loop/core/*.java`, dependency-free, compiled once with `javac --release 17` and cached
  by source digest — the pattern `tools/issues/core` already uses (10 files, 2448 lines, `Json.java` included,
  its own compile-on-demand with a digest key). No build system, no Gradle module, no jar.
- **Five verbs, one per protocol value**:
  - `state` — read and write the run's state under a declared schema, and answer the count queries the report and
    the pre-screen ask today as `jq` expressions;
  - `verdict` — one child answer in, one verdict object out (`closed`, `blocked`, `refused`, `skipped`,
    `unsupported-shape`), with the line it was read from and the reason when it was not read;
  - `bounds` — which bound applies to a role, its value, its key, and whether it fired;
  - `spend` — the event stream in, the run's numbers out (turns, tokens, context worst case, tool calls, per role
    and per phase);
  - `budget` — the arithmetic `state.sh next` performs: what the next item may be paid for, and which stop
    condition fires.
- **The boundary does not move.** `state.sh`, `report.sh`, `prescreen.sh` and `run.sh` keep their command lines,
  their exit codes (including the hold's 6) and their human output; each calls the core **once per phase**.
  This is the constraint that keeps the 436-case suite alive: the cases drive scripts by CLI, so a core behind
  a script is invisible to them, and a core *in front of* a script would re-author 21 000 lines of test.
- **One JSON document per answer, and a refusal instead of a partial parse.** A malformed input exits 3 with the
  field named — the rule `Json.java` already states (design D7 of the issue tooling) and the one a 0-byte answer
  needs.
- **The core's cases are shell cases** driving the binary (`core#…`), so the suite stays one harness, one
  selection mechanism and one offline gate.
- **Scope**: `tools/loop/**` only. No app code, no native code, no Gradle change, no new dependency; a JDK ≥ 17 is
  already a declared prerequisite of this project's tooling (`PORTING.md`, "Prerequisites").
- **Not this change**: the supervision (`run_child`'s fork, process group, heartbeat, pid tree) stays shell. A JVM
  is worse at it, and the loop's children must be killable as a group.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None. `agent-issue-loop` gains five requirements, all new. The shipped `The self-test compiles the Java core when
a case asks for it` is **not** modified: it describes the issue tooling's core, and this change's core follows the
same rule under its own digest — the section gains a second subject rather than a rewritten sentence.

## Impact

Code:

- `tools/loop/core/` (new) — `LoopCore.java` (the verb dispatch), `State.java`, `Verdict.java`, `Bounds.java`,
  `Spend.java`, `Budget.java`, `Json.java` (the issue tooling's reader, copied by value so the two cores do not
  depend on each other).
- `tools/loop/lib.sh` — `loop_core` (compile-on-demand by digest, one refusal when no compiler is present) and the
  verb wrappers.
- `tools/loop/state.sh`, `report.sh`, `prescreen.sh`, `run.sh` — the `jq` expressions the verbs now answer; the
  CLIs and exit codes unchanged.
- `tools/loop/tests/loop-cases.sh` — the `core#` cases.
- `tools/loop/tests/loop-selftest.sh` — `core_ensure` for the loop's core, as the driver already has it for the
  issue tooling's.

Guidelines and documents:

- `guidelines/Backlog.md` §7 (loop procedure) — the protocol's one owner, for the person fixing a verdict.
- `guidelines/Design.md` §5 (the native/JNI boundary) is **not** the pattern here; the relevant principle is
  `guidelines/Design.md` §12 ("general engineering principles") — a typed value over a stringly one — and the
  section gains the note that the engine's protocol is one such value.
- `PORTING.md` "Prerequisites" already names a JDK; its "What to copy" list gains `tools/loop/core/`.

Rollback: revert the commit. The scripts' CLIs and exit codes are unchanged, so a reverted tree reads its state
with the `jq` expressions it had; nothing persisted depends on the core, and the state's on-disk shape is
unchanged.

Costs to prove by measurement rather than assume:

- **the core's compile cost** on a cold cache and on a warm one, from the suite's own run (`core_ensure`'s line),
  because the loop repairs its own engine ~10 times a day and javac would then be in that path;
- **the invocation count per run**, from the event stream this project's `run-event-stream-is-typed` writes: the
  claim is one call per phase, and a run that calls the core 50 times is a design error this measurement makes
  visible;
- **the 0-byte-answer case**, from `verdict`'s own refusal, which is the defect #882 paid 14.5 Mtok for.

surface: 5 requirements and 15 scenarios added to 1 delta file, 0 requirement bodies rewritten, 6 core files
plus 1 copied JSON reader, 136 `jq` call sites reduced, 0 changes to any shipped exit code — counted with
`grep -hc '^#### Scenario:' openspec/changes/loop-protocol-core-in-java/specs/agent-issue-loop/spec.md` and
`grep -h '^### Requirement:' openspec/changes/loop-protocol-core-in-java/specs/agent-issue-loop/spec.md`
 
 - **the core's compile cost** on a cold cache and on a warm one, from the suite's own run (`core_ensure`'s line),
   because the loop repairs its own engine ~10 times a day and javac would then be in that path;
 - **the invocation count per run**, from the event stream this project's `run-event-stream-is-typed` writes: the
   claim is one call per phase, and a run that calls the core 50 times is a design error this measurement makes
   visible;
 - **the 0-byte-answer case**, from `verdict`'s own refusal, which is the defect #882 paid 14.5 Mtok for;
 - **the Java-case cost**, from the suite's own run: a JVM start per case means 40–70 fixtures are affordable in one
   summary, and the claim that a shell case per fixture would cost a JVM start per assertion is measured once
   (100 fixtures through the binary against the same 100 as one `Cases` invocation).
 
 surface: 5 requirements and 14 scenarios added to 1 delta file, 0 requirement bodies rewritten, 5 core files
 plus 1 copied JSON reader, 1 Java case runner as a second case source, 0 changes to any shipped exit code — counted
 with
 `grep -hc '^#### Scenario:' openspec/changes/loop-protocol-core-in-java/specs/agent-issue-loop/spec.md` and
 `grep -h '^### Requirement:' openspec/changes/loop-protocol-core-in-java/specs/agent-issue-loop/spec.md`
