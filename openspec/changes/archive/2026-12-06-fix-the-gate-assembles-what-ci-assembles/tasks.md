# Tasks: the gate packages what the pipeline packages

## 1. The pin is red before anything else

- [ ] 1.1 Add `gate#theCompiledStepPackagesWhatThePipelinePackages` to `tools/loop/tests/cases/gate.sh`, its two
      index lines to `tools/loop/tests/loop-case-index.sh`, and its `# files:` declaration
      (`tools/loop/loop.conf .github/workflows/build.yml`).
      Verify: `bash tools/loop/tests/loop-selftest.sh gate#theCompiledStepPackagesWhatThePipelinePackages` fails on
      the base, naming the profile's missing packaging row.

## 2. The compiled row

- [ ] 2.1 `tools/loop/loop.conf`: `LOOP_GATE_PACKAGE_CMD="./gradlew :app:assembleMobileDebug --no-build-cache"`, and
      the comment above `LOOP_GATE_COMPILED_CMD` no longer claims the pipeline alone covers the artefact path.
      Verify: `grep '^LOOP_GATE_PACKAGE_CMD=' tools/loop/loop.conf` prints the value.
- [ ] 2.2 `tools/loop/gate.sh`: read `LOOP_GATE_PACKAGE_CMD` beside the compiled command, append it as a `compiled`
      step when a path matches `LOOP_GATE_COMPILED_PATTERNS`, in the delta branch and in the base-red pre-flight,
      and name the key in the header's list of profile keys.
      Verify: `./tools/loop/gate.sh --plan --base <the run's base>` on a tree touching `app/src` names both
      invocations, the packaging one last of the two and before every suite.

## 3. The rule

- [ ] 3.1 `guidelines/Build.md` §3: the residual paragraph says which pipeline step the map now pins by a row of its
      own, and which residual stays hand-kept.
      Verify: `tools/look.sh 'LOOP_GATE_PACKAGE_CMD' --path guidelines/Build.md` names the row.

## 4. The green case and the gate

- [ ] 4.1 Run `gate#theCompiledStepPackagesWhatThePipelinePackages` green and copy its XML into
      `evidence/` and into the item's evidence directory.
- [ ] 4.2 `bash tools/loop/evidence-check.sh openspec/changes/fix-the-gate-assembles-what-ci-assembles --root .`.
- [ ] 4.3 Run the gate once (`./tools/loop/gate.sh`) and quote its `LOOP-GATE:` line.
