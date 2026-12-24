<!-- reconstructed: 2026-12-18 from issue #1456, after every file under openspec/changes/*/ was emptied at 16:11:46 -->

# The car instruction repeats the manoeuvre its icon already draws

## Why

- **Observed** ✗: on Android Auto the instruction panel cue and the rail-widget title repeat the manoeuvre direction and the roundabout exit ordinal that the maneuver icon already draws, and add prepositions: `Turn left into Hauptstraße passing Markt`, `Keep right onto A8 towards München`, `Leave motorway towards Essen-Zentrum`; the rail widget shows title `Keep right` and text `450 m · 14:32 · A8
- **Evidence** ⊨: code paths `NavigationTemplateMapper.stepForStep` (`auto/.../NavigationTemplateMapper.kt:132-177`), `NavigationNotificationContentFormatter.carHint` (`app/.../NavigationNotificationContent.kt:141-178`), `NavigationTemplateMapper.routeDescriptionRows` (`auto/.../NavigationTemplateMapper.kt:325-343`); the direction and exit ordinal are already drawn as icons (`ManeuverGlyphs.kt:45-
- **Change**: the compact car-only wording plan is `openspec/changes/the-car-step-keeps-only-what-its-icon-cannot-say/` (proposal, design, tasks, three spec deltas); phone surfaces and `ManoeuvreLabels` untouched. Specs: `auto/navigation-view`, `auto-navigation-hints`, `turn-instruction-localization`; guidelines: `UI.md` §1/§6, `UIPhone.md`, `DesignCrossVariant.md` §8a.
- **Scope**: car only, no stored data or API; rollback reverts the new `:core` wording file/resource keys and the two call sites.
<!-- fingerprint: 36a9d3693dc7553764011120fa09e2d8724a30a942855703028c49f1b4fe4482 -->
<!-- tier: b -->
<!-- change: the-car-step-keeps-only-what-its-icon-cannot-say -->

## What changes

The work this item names, as its record states it. The artifacts beside this file were rebuilt from the item after the
2026-12-18 emptying (issue #1466); the item's body is the authority for the detail they summarise.

surface: the reading the item's record names — `gh issue view 1456 --json body` and
`bash tools/check-change-readiness.sh openspec/changes/the-car-step-keeps-only-what-its-icon-cannot-say`.
