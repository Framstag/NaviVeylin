## ADDED Requirements

### Requirement: A change's documents are restored from the item's kept patch before the readiness read

Before its readiness read, the pre-screen SHALL restore a named change's documents from the item's kept patch
when the live directory lacks them and the patch carries them under the change's live name — including under an
archived twin's name. It SHALL write only the documents the patch carries and the directory lacks, SHALL NOT
recreate the archived twin, and SHALL NOT write a label. `run.sh --repair <issue>` SHALL run the same restore and
start no run.

#### Scenario: The kept patch restores the change its readiness refused

- **WHEN** a tier-B item names a change whose directory the tree holds with no `design.md`, and the item's kept patch
  carries the change's `design.md`, `proposal.md`, `tasks.md` and `specs/**` under the archived twin's name
- **THEN** the pre-screen restores those documents under the change's live name, the readiness check reports `ok`,
  the item is queued, each restored path is named on the screen's stderr, and no archived twin is created
- **Case**: `prescreen#theKeptPatchRestoresTheChangeItsReadinessRefused`

#### Scenario: The repair entry point restores the change documents

- **WHEN** a person runs `run.sh --repair <issue>` for an item whose kept patch carries the change's documents and
  whose live directory does not
- **THEN** the documents are restored under the change's live name, the restored paths are named, and no run starts
- **Case**: `prescreen#theRepairEntryPointRestoresTheChangeDocs`
