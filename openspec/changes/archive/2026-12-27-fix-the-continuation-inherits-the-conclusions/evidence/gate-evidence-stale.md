# Gate evidence stale after rebase

Branch `fix/issue-1751-a-continuation-is-handed-what-its-predec` was rebased onto `fcb71f803eda3686f4a4632a8de456285f77a6b2` after its gate ran. The rebase rewrote the commits the gate read,
so the gate evidence below no longer describes the tree the base receives. The landing must not read it
as a verdict; CI on the new head validates the rebased branch.

Gate evidence invalidated by the rebase:
- green-aWorkerThatLeftNoConclusionsIsReported.log
- green-theContinuationIsHandedWhatItsFirstWorkerConcluded.log
- red-on-HEAD-aWorkerThatLeftNoConclusionsIsReported.log
- red-on-HEAD-theContinuationIsHandedWhatItsFirstWorkerConcluded.log
