<!-- reconstructed: 2026-12-18 from issue #1397, after every file under openspec/changes/*/ was emptied at 16:11:46 -->

# A completed closure that names no commit is written unchecked, so the one landing gate is opt-in

## Why

- **Observed** ✗: `tools/issues/close.sh` refuses a closure only when it names a commit the base lacks (`tools/issues/close.sh:22-30`); a completed closure that names none is untouched (`tools/issues/close.sh:28-30`), and the shipped spec states that in words — "a closure naming no commit is unchanged — the refusal is the claim, not the path" (`openspec/specs/issue-backlog/spec.md`, "A closure's e
- **Evidence** ⊨: `guidelines/Backlog.md:171` (invariant I19) already orders the opposite — "a completed closure SHALL name the commit its claim rests on" — so the guideline, the spec and the code state two different rules; the code is the one that runs.
- **Consequence** ⊨: the one gate that exists is taken only by a caller who chose it, which is the shape of #715 (five items read `status/fixed-by` on 2026-10-30 with their commits on a branch the base never received).
- **What this item carries** ℹ: the change `an-owed-action-is-checked-at-the-close` — the MODIFIED requirement "A closure's evidence is a claim about the base branch", task 1.5, cases `close#refusesACompletedClosureWithNoCommit` and `close#aCheckClosureAndACommentOnlyWriteNameTheirExemption`.
<!-- fingerprint: 6d4d25f300eea6929d629f2a47787c373f7732845bc75723945046e7b1387c92 -->
<!-- tier: b -->
<!-- change: an-owed-action-is-checked-at-the-close -->

<!-- prio: band=p3 score=5 sev=3 reach=1 conf=2 occ=1 basis=5723c873c584ce0c6c6b81e886c0fdb800f5b2d5670b697907ec05db204a9c05 at=2026-12-16 -->

## What changes

The work this item names, as its record states it. The artifacts beside this file were rebuilt from the item after the
2026-12-18 emptying (issue #1466); the item's body is the authority for the detail they summarise.

surface: the reading the item's record names — `gh issue view 1397 --json body` and
`bash tools/check-change-readiness.sh openspec/changes/an-owed-action-is-checked-at-the-close`.
