# Tasks

- [x] 1.1 `run.sh` reads the item's branch state where the bound is detected and writes the class `resumable`
  when it is `interrupted`; the result stays `cut` and the delivery arm, the bound key and the note keep reading
  the mechanism `bound`.
- [x] 1.2 `state-item.sh` accepts `resumable` as a fifth cut class; the `done` refusal is untouched.
- [x] 1.3 `worktree.sh` continues an `interrupted` branch when the caller hands it the attempt, and still renames
  it aside when the caller hands none.
- [x] 1.4 `worktree-arm.sh` asks `branch-state` for the item's branch and hands the attempt when the answer is
  `interrupted`, and prints the start's own line for it.
- [x] 2.1 The case `run#aBoundEndedItemsBranchIsContinuedByTheNextStart` — red on the base, green here.
- [x] 2.2 The resumption case `run#aBoundEndedItemsKeptWorkIsResumedByTheNextStart` restated to the new fact: the
  branch head is the run's marked commit and the kept work is inside it, not the base with an uncommitted patch.
- [x] 2.3 The mutation records `1759.1`–`1759.4` (the class, the arm's ask, the verb's continue arm, the record's
  vocabulary), each red then green again.
- [ ] 3.1 The gate: `--group run` and `--group driver`, portability, OpenSpec hygiene, `openspec validate
  resumable --strict`, the mutation record set — green on this branch.
