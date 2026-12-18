<!-- reconstructed: 2026-12-18 from issue #1031, after every file under openspec/changes/*/ was emptied at 16:11:46 -->

# A wild dream can only be filed as work: the tracker has two shapes and no unshaped form, so an idea is given a cause it does not have

## Why

## What happens

`tools/issues/create.sh:186` refuses a finding that carries neither a cause nor a change, and the two shapes are the
whole vocabulary:

> a cause (file, line and the case that exercises it) for work whose fix is proven, or a change (the OpenSpec change
> it will be worked as, with its answered questions) for work that needs a plan

So an idea — a thing worth doing that nobody has yet decided *how* to do — can only be filed by claiming one of the
two. Filed with a cause, the pre-screen queues it as work and the loop adopts the first fix it finds, which is the
failure mode the loop's eligibility gate exists to prevent. Filed with a change, someone has already shaped it, which
is the expensive judgement arriving before the cheap one.

## What changes

The work this item names, as its record states it. The artifacts beside this file were rebuilt from the item after the
2026-12-18 emptying (issue #1466); the item's body is the authority for the detail they summarise.

surface: the reading the item's record names — `gh issue view 1031 --json body` and
`bash tools/check-change-readiness.sh openspec/changes/idea-shape`.
