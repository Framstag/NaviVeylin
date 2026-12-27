## ADDED Requirements

### Requirement: A loop self-test case never aims the mutation harness at the live engine

A case of the loop's self-test SHALL pass `tools/loop/tests/loop-mutations.sh` an engine that is a copy in the
case's own scratch tree whenever the harness may apply a record; only `--check`, which reads the records and
writes nothing, SHALL name the live engine. A case that aims an apply invocation at the live engine SHALL
redden the suite.

#### Scenario: No case aims an apply invocation at the live engine

- **WHEN** every case file under `tools/loop/tests/cases/` is read for an invocation of `loop-mutations.sh`
  that names `$LOOP_ENGINE` as its engine
- **THEN** none of them names the live engine without `--check`, because such an invocation applies a record
  with `sed -i` to a file a sibling case may be reading in the pool
- **Case**: `mutation#theLiveEngineIsNeverTheTarget`
