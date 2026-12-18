# Tasks — The mutation pass works its red records one at a time, so a 486-record pass costs hours: one engine copy per worker makes it ~40 min

## 1. The work

- [ ] 1.1 The change the item #1159 names is implemented as its body states it.
- [ ] 1.2 The cases below are added and red before 1.1.

## 2. The cases

- [ ] 2.1 `worktree#oneBranchPerItemOffTheBase`
- [ ] 2.2 `worktree#refusesWhenMainAdvanced`
- [ ] 2.3 Revert-check: one mutation each, the named case fails, restore, forced green.

## 3. Documents and evidence

- [ ] 3.1 The guideline that owns the rule states it.
- [ ] 3.2 `openspec validate the-mutation-pass-runs-its-reds-in-parallel --strict` passes.
