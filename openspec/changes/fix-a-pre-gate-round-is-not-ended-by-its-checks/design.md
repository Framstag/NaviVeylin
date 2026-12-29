# Design — a pre-gate round is not ended by its checks

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7b

## Root cause

`child_checks_bound` (`tools/loop/child.sh:58-60`) resolves the one global key `LOOP_CHILD_CHECKS_MAX`, and
`run_child` (`tools/loop/child.sh:305`) applies that number to every role. The round before the gate is a role whose
prompt forbids running the gate, a suite or a case (`tools/loop/prompts/pre-gate-review.md:8-10`), so the shared
bound that is right for the change children ends this reading round at 40 counted calls and the item is recorded
`cut` instead of read.

## The single fix

- `child_checks_bound <role>` reads the role's `LOOP_CHILD_CHECKS_MAX_<ROLE>` key with the shared
  `LOOP_CHILD_CHECKS_MAX` as its fallback, both through `loop_core bounds`; a role key that fired, including a
  recorded `0`, wins and an absent key inherits the shared value. `run_child` passes its role and the `LOOP-TIMEOUT`
  line names the key that fired. The per-role branch is the one `run_child` and the header both call.
- `tools/loop/loop.conf` records `LOOP_CHILD_CHECKS_MAX_REVIEWER_PRE_GATE=0` for the pre-gate round: it runs no
  check, and its own turn and context bounds remain its stops.
- `run.sh` prints `child-check-bounds=` naming every role's effective bound in `agent-roles=` order, and
  `events.tsv` declares that field; `child-checks-max=` keeps naming the shared value.
- `guidelines/Backlog.recipes.md` section 7b states the per-role check bound, the inheritance rule, the header token and the
  new key.

## Blast radius and rollback

Only `tools/loop/` and its guideline paragraph change; no compiled code and no Android module. The mutation `990.1`
(`tools/loop/tests/loop-mutations.sh`) replaces the per-role branch with the shared bound and the new case must fail
red and then pass restored. Deleting the role key and the per-role branch restores the shared bound for every role.

## Alternatives eliminated

- Raising the shared `LOOP_CHILD_CHECKS_MAX` for all roles was eliminated: the bound is measured over change
  children (p90 38, max 43, `tools/loop/loop.conf:1075-1082`), and a larger shared number lets change children run
  more of the gate's work by hand.
- Teaching the pre-gate prompt to refuse checks was eliminated: the prompt already forbids them
  (`tools/loop/prompts/pre-gate-review.md:8-10`) and the engine, not the prompt, enforces the bound.
- Special-casing the role name in `run_child` was eliminated: the profile already records per-role bounds for turns
  and context through `loop_core bounds`, and the role key is the same mechanism.

## Rollback

Delete `LOOP_CHILD_CHECKS_MAX_REVIEWER_PRE_GATE` from `loop.conf` and restore `child_checks_bound` to the empty-role
read; the per-role header token and mutation go with it.
