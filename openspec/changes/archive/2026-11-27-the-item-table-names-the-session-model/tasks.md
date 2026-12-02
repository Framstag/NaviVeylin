# Tasks: the-item-table-names-the-session-model

## 1. The column

- [x] 1.1 `tools/loop/state.sh`'s `cmd_report` (the table `report.sh` prints): add `model` to the header and the row
      builder, read from `metrics.roleModels.worker` — the model with the most tokens, `+N` for further models, `-`
      when none is recorded. Verified: `evidence/green-theItemTableNamesTheSessionModel.log` and
      `evidence/green-aStateWithNoModelPrintsADash.log`.
- [x] 1.2 Confirm the `--json` path and the trend block are unchanged. Verified: the column's hunks are
      `cmd_report`'s header, delimiter row and empty-table row plus the row expression — nothing on the `--json`
      path and nothing in the trend block moved — and the table's own shape case still passes:
      `evidence/green-wallTimeAndReasonInTheTable.log`.

## 2. The cases

- [x] 2.1 `report#theItemTableNamesTheSessionModel` — an item whose worker ran on two models prints both facts.
      Verified: `evidence/green-theItemTableNamesTheSessionModel.log`.
- [x] 2.2 `report#aStateWithNoModelPrintsADash` — a state written before the field existed prints `-`, not a guess.
      Verified: `evidence/green-aStateWithNoModelPrintsADash.log`.
- [x] 2.3 Declare both cases' files in the driver's own registry (`driver#everyCaseDeclaresTheFilesItCanReach`).
      Verified: `evidence/green-everyCaseDeclaresTheFilesItCanReach.log`.

## 3. The falsification

- [x] 3.1 Mutate the column out and confirm both cases go red; restore them. Verified:
      `evidence/mutations-972.stdout` — `972.1` and `972.2` each red on the asserted cell and green again on the
      restore. The full suite is the gate's own step (`evidence/gate.log`).

## 4. The owning rule

- [x] 4.1 `guidelines/Backlog.recipes.md` section 7e enumerates the per-item table's columns, clause by clause;
      append this column's clause there. Verified: `tools/look.sh 'the column appended after' --path
      guidelines/Backlog.recipes.md`, and the change's route line in `design.md` names the section.
