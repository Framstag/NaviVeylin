## ADDED Requirements

### Requirement: The change child runs the deterministic checks its gate's scope map selects

The change child SHALL run the deterministic structural checks its gate's own scope map selects — the doc-routes,
rule-routes, openspec-hygiene, todo-references and case-names checks, and `driver#noEngineFileExceedsItsBound` for
every engine file the diff grows — before it prints its diff-ready line, and SHALL repair what they refuse; each
names its own repair, and the pass closes nothing, waives nothing and re-runs no suite.

#### Scenario: The rendered prompt carries the deterministic pass the gate's scope map selects

- **WHEN** the worker prompt is rendered for an item
- **THEN** it names the gate's own scope map and the deterministic structural checks it selects —
  `tools/check-doc-routes.sh`, `tools/check-rule-routes.sh`, `tools/check-openspec-hygiene.sh`,
  `tools/check-todo-references.sh`, `tools/check-case-names.sh`, and `driver#noEngineFileExceedsItsBound` for every
  engine file the diff grows
- **AND** it says each check names its own repair and that the pass closes nothing, waives nothing and re-runs no
  suite
- **Case**: `prompt#workerGradesItsOwnDiffBeforeItReports`
