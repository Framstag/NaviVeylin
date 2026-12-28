# Build — why

Rationale, baselines and case histories for `guidelines/Build.md`. Read beside the section it anchors
to.

## §3 Commands reference

- **The pipeline map compares the commands it shares.** The `--group <selection>` a leg narrows with,
  the `${{ steps.delta.outputs.args }}` a step is handed the delta it owes as, and the gate's own
  `--from-git {base}` on the map's side are stripped from both before the comparison because a
  substitution is not part of the command the map names (issue #781, issue #779).
- **The compiled step carries its own row.** The pipeline's compiled row was a test invocation alone:
  `-PjvmTestsOnly` prunes the artefact path on purpose, and a delta that broke Android compilation was
  green in the run and red on `main` (issue #1181). The `LOOP_GATE_PACKAGE_CMD` row now runs the package
  build alone after the compiled step, owed by every compiled path.
