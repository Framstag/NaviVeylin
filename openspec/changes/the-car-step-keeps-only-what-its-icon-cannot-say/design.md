# Design — The car instruction repeats the manoeuvre its icon already draws

## Root cause

`NavigationTemplateMapper.stepForStep` / `routeDescriptionRows` and
`NavigationNotificationContentFormatter.carHint` worded the car instruction with the phone wording
(`ManoeuvreLabels.description` / `short`), which names the manoeuvre direction and the roundabout exit
ordinal the maneuver icon already draws, and `carHint` appended the signposted destination to the
secondary text (`450 m · 14:32 · A8 towards München`) with an always-shown `--:--` ETA placeholder.

## The fix

A separate `:core` car-compact wording helper, `CarCompactLabels`, beside the unchanged phone
`ManoeuvreLabels`: `cue` keeps the target (street, motorway reference, or signposted destination as
`A8 → München`) and the passing clause (`Hauptstraße pass Markt`, German `Hauptstraße an Markt vorbei`),
falling back to the short wording when a manoeuvre names no target (`Exit 3`). Three new `:core`
resource keys (`nav_car_passing`, `nav_car_destination`, `nav_car_target_destination`) carry the wording
in English and German. `NavigationTemplateMapper.stepForStep` / `routeDescriptionRows` and
`NavigationNotificationContentFormatter.carHint` call it; the car hint's secondary text becomes only
the distance and a known arrival time.

LOOP-ROUTE: guidelines/DesignCrossVariant.md §8a

## Blast radius

Car surfaces only: the Auto instruction panel cue and road, the route-description row title and text,
and the car hint notification content. Phone surfaces, `ManoeuvreLabels` and stored data are unchanged.

## Rollback

Revert `CarCompactLabels.kt`, the three `:core` resource keys, and the two call sites
(`NavigationTemplateMapper.kt`, `NavigationNotificationContent.kt`).

## Open decisions

none
