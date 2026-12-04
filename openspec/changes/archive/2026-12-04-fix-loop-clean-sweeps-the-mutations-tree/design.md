# Design — the sweep names the mutation harness's scratch tree

## Root cause

`tools/loop/loop-clean.sh:137` walked a glob list built from **one** name,
`"$LOOP_TMP_DIR/$LOOP_SELFTEST_PREFIX"*`, so every report, every age decision and every `--apply` was blind to the
second name the loop's own tooling creates: `loop-mutations.<random>` under the same root
(`tools/loop/tests/loop-mutations.sh:1825`). The harness removes it on `EXIT`, which is precisely not the signal a
`SIGKILL` leaves — so the one case the harness cannot clean up was the one case nothing else looked for.

## The fix

The glob list gains the second name, under both scratch roots the arm already resolves:

```sh
mutations_prefix="loop-mutations."
for dir in "$LOOP_TMP_DIR/$LOOP_SELFTEST_PREFIX"* \
           "$LOOP_TMP_DIR/$mutations_prefix"* \
           ${worktree_tmp:+"$worktree_tmp/$LOOP_SELFTEST_PREFIX"*} \
           ${worktree_tmp:+"$worktree_tmp/$mutations_prefix"*}; do
```

and the per-tree branch that names and removes it carries the one fact a reader needs:

```sh
case "${dir##*/}" in
  "$mutations_prefix"*) tree_kind=" — the mutation harness's own, whose files are mutated copies and never a pristine tree" ;;
  *) tree_kind="" ;;
esac
```

`tree_kind` is appended to the `would remove` and `removed` lines only. Everything else — the age gate, the symlink
refusal, `loop_bytes_of`, the process sweep `leftover_pids`, the counters and the totals — is shared with the
suite's trees unchanged, which is the point: a mutation tree is a killed pass's leftover and is judged exactly as a
killed suite's is.

## Why two names and not a shared constant

The harness writes its own name and does not read `lib.sh` (it is also run against a *copy* of the engine, so a lib
constant would be a name it imports rather than one it owns). Naming the second prefix in the sweep keeps the
coupling one-way and visible at the sweep; the mutation record for this arm stays the age gate's, and the harness's
literal stays where it is written.

## What it does **not** do

- It does not read, restore or compare any file inside a `loop-mutations.*` tree. Those files are mutated copies of
  the engine; restoring one would corrupt the engine it was taken from. The case asserts this with
  `cmp -s "$d/engine-before.sh" "$LOOP_ENGINE/leftovers.sh"` after `--apply`.
- It does not change the age rule, the process evidence, the symlink refusal or the totals, so
  `clean#reportsTheWorktreesScratchTreesToo`, `clean#worktreeDotSweepsTheOneRootOnce`,
  `clean#sweepsOnlyWhatIsInTheBase` and `clean#reportsAnAgedItemDirectory` are untouched.
- It does not touch the harness's own cleanup: the `EXIT` trap stays the first remover, and this arm is what answers
  for the signal no trap can see.

## Blast radius

`tools/loop/loop-clean.sh` (the glob list, one `case`, two `say` lines), `tools/loop/tests/cases/clean.sh` (the case
builds the tree, asserts the report, the removal, the untouched engine and the byte tally — 3 paths instead of 2),
`guidelines/Backlog.recipes.md`, "Leftovers, the report and the queue" (the paragraph that names the roots now names the two names and says why the
harness's tree is never read back). No compiled file, so no build: the structural check is
`bash -n tools/loop/loop-clean.sh` and the case itself.

## Rollback

Revert the three files. Nothing durable is created — the sweep removes only directories it can prove are stale
leftovers, and a reverted sweep stops naming the harness's trees again (the tree survives, as today).

## Alternatives eliminated

- **A `LOOP_MUTATIONS_PREFIX` in `lib.sh` read by the harness.** The harness runs against a copied engine layout and
  may be started from a tree that has no `loop.conf`; making it read a constant it does not own couples two files
  to save one literal, and the sweep would still need the list (issue #213's own rule: one definition, one reader,
  and this name's reader is the harness that writes it).
- **`rm -rf "$LOOP_TMP_DIR"/loop-*`.** Would sweep any other suite's `loop-*` tree under that root, which the
  existing arm refuses on purpose (`LOOP_SELFTEST_PREFIX` exists to tell the loop's trees from another suite's).
- **A third arm beside the scratch-tree arm.** Two arms would each need the age gate, the process evidence and the
  totals, and the second one's `--apply` would double-count the bytes the first reported.
