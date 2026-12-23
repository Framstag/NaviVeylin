# Proposal — the restore spares a pre-existing ignored change record

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7a

## Why

**Root cause.** `restore_project_difference` in `tools/loop/leftovers.sh:560` took its candidate paths from the
round's kept outside-write patch whenever one existed, and for a path the project index did not carry it deleted the
path from the project tree (`git clean -fd` then `rm -rf`). The patch's ignored walk names every gitignored file
under `openspec/changes/` whether the round wrote it or not, and the project-state reading cannot see an ignored
path, so the "changed before this round" exclusion never matched it: the restore deleted the operator's live change
records.

**Evidence, verified against the tree (issue #1479).** On base `ad3430f063263010593c574554d8a5210ed3b2db`, the red
case `run#aPreExistingIgnoredChangeIsSparedByTheRestore` (`tools/loop/tests/cases/run-9.sh:426`) fails with
`the restore removed a pre-existing ignored change record the round did not write` — XML `tests="1" failures="1"`
(`2026-12-18T23:55:30Z`), `evidence/red-on-HEAD.log` and `evidence/red-on-HEAD.xml`. The incident the issue records
is 34 change directories emptied at 19:14 on 2026-12-18, with the run's own record naming them under
`LOOP-OUTSIDE-WRITE-RESTORED:`.

**Owning capability and guideline.** `openspec/specs/agent-issue-loop/spec.md` requirement "The restore names what
it could not take back" (`:7477`) owns the restore's paths and arms; `guidelines/Backlog.recipes.md` section 7a
carries the paragraph (`:326`).

**Surface counted before the plan.**
surface: 1 case added, 1 index row added, 3 engine files edited (`evidence.sh`, `child.sh`, `leftovers.sh`), 1 guideline section updated, 1 mutation pair realigned — `tools/look.sh 'restore_project_difference|project_records_state|aPreExistingIgnoredChangeIsSparedByTheRestore' --path tools/loop` (14 matches in 8 files)

**The single fix.** The ignored record directory is read around the child (`project_records_state`,
`tools/loop/evidence.sh:294`, snapshotted at `tools/loop/child.sh:285`), and the restore skips a patch path the before
reading already held (`tools/loop/leftovers.sh:595`). A pre-existing gitignored change record is therefore left where
it stands, while a record the round wrote — and every non-ignored path the status reading names — is still taken
back and named under `LOOP-OUTSIDE-WRITE-RESTORED:`.
