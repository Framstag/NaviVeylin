# Spec Delta

## ADDED Requirements

### Requirement: A suite refuses a scratch root that cannot hold its fixtures

The suite SHALL read the free space under `LOOP_TMP_DIR` once, before its first case's process group exists, and SHALL
refuse at exit 2 — naming the figure it read, the path it read it on and the key the floor came from — when that figure
is under the recorded floor (`LOOP_SELFTEST_DISK_FLOOR_KB`), or when no figure can be read at all. A floor of `0` SHALL
be no floor and SHALL refuse nothing. The refusal SHALL precede every case, so a run that cannot write reports no
verdict about the change.

#### Scenario: The refusal is the figure, the path and the key, and nothing else refuses

- **WHEN** the free space under the scratch root is under the recorded floor, at it, unreadable, or the floor is `0`
- **THEN** a root under the floor leaves by exit 2 with a line naming the free figure, the path it was measured on and
  `LOOP_SELFTEST_DISK_FLOOR_KB`
- **THEN** a root exactly at the floor is inside it, and a floor of `0` refuses nothing and prints nothing
- **THEN** a root whose free space cannot be read is refused by the same status, with a line naming the reading it could
  not take
- **Case**: `driver#aRootUnderTheRecordedFloorIsRefused`

### Requirement: A case that could not write is named as the host's failure

A case whose own output carries a filesystem write error SHALL be named as an environment failure in the line the run
prints for it and counted apart in the summary, and a run whose every failure was such a failure SHALL leave by the
status a refused run leaves by (2) rather than the red (1). A case that failed for its own reason SHALL keep the line and
the red status it had.

#### Scenario: The host's failure is named apart, and a red run stays red

- **WHEN** a case's output carries a write error in either language, and in a second run the failures are mixed
- **THEN** the write error is read from the case's own text and an assertion naming no write is not read as one
- **THEN** that case is printed as `FAIL <case> (environment: write error)` and leaves the run by (2), while a case its
  own bound ended and a case that failed on its own keep the lines they had
- **THEN** one failure the case itself broke leaves the run by (1)
- **Case**: `driver#aCaseThatCouldNotWriteIsTheHostsFailure`
