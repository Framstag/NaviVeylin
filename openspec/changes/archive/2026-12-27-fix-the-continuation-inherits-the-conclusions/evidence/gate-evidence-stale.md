# Gate evidence stale after rebase

Branch `fix/issue-1751-a-continuation-is-handed-what-its-predec` was rebased onto `1b4e33de2a0e61da40a4c8497b05639a36433d20` after its gate ran. The rebase rewrote the commits the gate read,
so the gate evidence below no longer describes the tree the base receives. The landing must not read it
as a verdict; CI on the new head validates the rebased branch.

Gate evidence invalidated by the rebase:
- green-aWorkerThatLeftNoConclusionsIsReported.log
- green-theContinuationIsHandedWhatItsFirstWorkerConcluded.log
- red-on-HEAD-aWorkerThatLeftNoConclusionsIsReported.log
- red-on-HEAD-theContinuationIsHandedWhatItsFirstWorkerConcluded.log
