# Gate evidence stale after rebase

Branch `fix/issue-1453-the-copy-in-and-restore-arms-overwrite-a` was rebased onto `main` after its gate ran. The rebase rewrote the commits the gate read,
so the gate evidence below no longer describes the tree the base receives. The landing must not read it
as a verdict; CI on the new head validates the rebased branch.

Gate evidence invalidated by the rebase:
- after-change.log
- after-change.xml
- archive.log
- check-bound.log
- check-case-names.log
- check-decl.log
- check-doc-routes.log
- check-openspec-hygiene.log
- check-rule-routes.log
- check-todo-references.log
- evidence-check.log
- red-changes-on-HEAD.log
- red-changes-on-HEAD.xml
- red-run-on-HEAD.log
- red-run-on-HEAD.xml
