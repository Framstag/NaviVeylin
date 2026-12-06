# Fix: the gate assembles what the pipeline assembles

- LOOP-ROUTE: guidelines/Build.md §3

## Why

**Observed.** The loop's own build step is `./gradlew test -PforceTests -PjvmTestsOnly --no-build-cache`
(`tools/loop/loop.conf:1068`), and it reaches no packaging task: `-PjvmTestsOnly` prunes the artefact path by
design (`app/build.gradle.kts:183` refuses the property beside a packaging task). The pipeline's build step runs
`:app:assembleMobileDebug` (`.github/workflows/build.yml:329-330`). So a delta that breaks Android compilation —
a Kotlin error in a source set no unit-test task compiles, a manifest, a resource — is green in the run and red on
`main`, and the loop records the item `closed`.

**The mechanism, in one sentence.** The gate's map has no row for the pipeline's build step: `LOOP_GATE_SUITES` is
pinned to the pipeline's `bash`/`sh` check steps and the compiled row is a test invocation only, so the one step
that answers "does this tree still compile" is absent while every step that answers "do the cases pass" is pinned.

**What the item delivers.** A second compiled row, `LOOP_GATE_PACKAGE_CMD`, which the gate owes by the same paths
`LOOP_GATE_COMPILED_PATTERNS` makes compiled and runs alone right after the compiled step
(`tools/loop/gate.sh:349-372`, `:908-925`); the profile's value is the pipeline's own packaging invocation
(`tools/loop/loop.conf`); and the pin `gate#theCompiledStepPackagesWhatThePipelinePackages`, which reads the
pipeline and refuses a profile whose packaging row does not carry the task the pipeline's build step runs.

**Why two invocations and not one.** The tree refuses the combination by name: `app/build.gradle.kts:183` fails an
invocation that carries both `-PjvmTestsOnly` and a packaging task, and its message is "Run the test suite and the
packaging as two invocations, or drop -PjvmTestsOnly". Dropping the property is the alternative the evidence
eliminates: it puts `generateLicenseAssets` → `generateSbom` → `mergeNativeSbom` into the unit-test graph, which is
the configuration a tree without a vcpkg checkout cannot make at all (issue #270, spec `build-sbom`).

**The red test.** `gate#theCompiledStepPackagesWhatThePipelinePackages` — red on the base commit
`633f4db4d2c338724efda4250eba1c0e8a826089`, where `tools/loop/loop.conf` carries no `LOOP_GATE_PACKAGE_CMD` and
the plan for a path matching `*/src/*` owes the test invocation alone.

**Surface.** `tools/look.sh 'LOOP_GATE_PACKAGE_CMD|theMapCoversEveryPipelineStep|compiled'` names the two profile
readers (`tools/loop/gate.sh`, `tools/loop/loop.conf`), the case file that pins the map
(`tools/loop/tests/cases/gate.sh`), its index (`tools/loop/tests/loop-case-index.sh`) and the guideline section that
records the map's residuals (`guidelines/Build.md` §3): one new row, one new case, one paragraph, one profile value.

**Cost.** Measured on this host in the change root, `VCPKG_ROOT` set as the gate's environment sets it:
`VCPKG_ROOT=… ./gradlew :app:assembleMobileDebug --no-build-cache` — `BUILD SUCCESSFUL in 1m 57s` over 121 tasks
(`evidence/assemble-probe.log`). That is the addition to a gate that a compiled delta owes, inside the existing
bound `LOOP_GATE_STEP_MAX_SECONDS=1800` (`tools/loop/loop.conf:488`).
