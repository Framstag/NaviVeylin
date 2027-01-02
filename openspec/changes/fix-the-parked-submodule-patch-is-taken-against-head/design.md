# Design — the parked submodule patch is taken against `HEAD`

## Root cause

One object, chosen wrongly. `tools/loop/run.sh:467` takes the parked record of a dirty submodule with
`git -C "$sub" diff`, whose comparison is working tree against **index**. A child that staged its work inside the
module leaves that work in the index and not in the comparison, so the patch is a description of the change minus the
part the child staged; and the untracked sweep at `tools/loop/run.sh:469-478` copies only `?? ` rows, which a staged
addition is not. Both halves miss it, and the patch — the only record the item keeps — is written complete-looking and
incomplete.

## The single fix

`git -C "$sub" diff HEAD > "$dir/submodule-$target.patch"`. `git diff HEAD` compares the working tree against the
commit, so the index is included by construction: a staged addition reaches the patch as a `new file mode` hunk with
its content, a staged deletion as a `deleted file mode` hunk, and an unstaged change as it always did. Nothing else in
the block moves — the `?? ` sweep still copies a file that is untracked (no `git diff` against any object carries
untracked content), the `files=` count still counts those copies, and the restore still checks the tracked side out
and removes exactly the files it copied.

This is the reading `tools/loop/leftovers.sh:273` and `:340` already take, with the comment at `:268-271` naming the
staged file as the reason.

## Blast radius

- `tools/loop/run.sh:467` — the one engine line.
- `tools/loop/tests/cases/run-10.sh` — one new case and its declared row; the file's `tools/loop/layout.tsv` bound is
  raised to the number it now holds, with the reason beside it.
- The same case opens with `unset LOOP_SLOT`, because the parking step reads the worktree the engine picked and a
  session started as a slot child (slot 2) points the engine at `.pi/worktrees/item-<n>` — a module the fixture never
  touched — so the case would have been green on neither side (measured 2027-01-01).
- `tools/loop/tests/loop-case-index.sh` — the case's arm.
- `guidelines/Backlog.recipes.md`, section 7e — one paragraph stating the object the parked patch is taken against.
  The same document states the turn-bound table that `tools/check-doc-values.sh` compares with the profile, and its tail
  row still said 65 after #1876 raised the profile to 120: a diff touching this document selects that check, so the row
  is restated with the raise's own measurement.
- `openspec/specs/agent-issue-loop/spec.md` — one added requirement and its one scenario, under the capability that
  owns the kept worktree and its leftovers.

No product code, no compiled file, no build step: the gate for this delta is the shell suite the profile declares plus
the structural checks its scope map selects.

## Rollback

Revert the change directory and the three engine-side edits; the parking step returns to `git diff` and to a patch
that omits staged work exactly as before. Nothing persisted depends on the new form: a patch already written keeps
whatever it carried, and the untracked copy path is untouched either way.

## Alternatives eliminated

- **Stage everything before reading (`git add -A` then `git diff HEAD`, or read `git diff --cached` beside
  `git diff`)** — the parking step must also *restore* the module to the pointer the tree records, and staging inside
  a submodule the run does not commit in changes the state it is about to restore from; two diffs concatenated is a
  patch no `git apply` reads as one change. `git diff HEAD` is one object, one patch, no mutation.
- **Use `git status --porcelain` rows instead of a diff** — it names paths and not content, so a patch cannot be
  reconstructed from it; the sweep already reads it for the untracked copy and keeps doing so.
- **Widen the untracked sweep to staged files** — a staged file's content is in the index, so copying it beside the
  patch would duplicate what the patch already carries once the object is right, and `paths.txt` would then name a
  file the patch also creates (two writers of one path).

## The guideline section that owns the rule, and the edit it owes

`guidelines/Backlog.recipes.md`, section 7e is where the loop's leftovers are stated. It states the kept patch of the
worktree and the report that names it, and it did not state the object a **parked submodule** patch is taken against —
which is why the wrong object stood unremarked. It carries one paragraph at the head of the section now, before the
report's own rules, so the next reader of that section meets the rule instead of re-deriving it from the diff.
