# Tasks

- [x] `child_cap <role>` answers the phase's own floor and reads the role's own key through `loop_core bounds`
- [x] `child_cap_key <role>` names the key the cap was read from
- [x] `LOOP_CHILD_MAX_SECONDS_WORKER_GATE=7200` keeps the gate phase's longer bound, and the comments that named the old max() are corrected
- [x] `run.sh`'s header names each role's bound instead of one number given to every role
- [x] the `child_max` verb leaves `shared.tsv`, where nothing calls it any more
- [x] the case is added, declared in `LOOP_SHELL_CASES` and the arm table, and registered in `LOOP_CASE_FILES`
- [x] the mutation record restores the max() and expects the case to fail
- [x] red on HEAD (`evidence/red-on-HEAD.log`), green after the fix (`evidence/green-after-fix.log`)
- [x] `--group child` and `--group driver` green; `--group run` 247 cases with #1770's pre-existing failure named
- [x] `tools/check-portability.sh` and `tools/check-openspec-hygiene.sh` clean
