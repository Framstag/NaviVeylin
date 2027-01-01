# Spec Delta

## REMOVED Requirements

### Requirement: An instruction names what the manoeuvre passes

**Reason**: The passing place sat beside the distance to the manoeuvre, so it claimed a distance it does not
have and its position could not be located. The place is now drawn as the route POI map label (spec:
`route-poi-label`), and no instruction text on either variant names it.

**Migration**: Replace the passing clause in the car cue and the phone's third instruction line with the
route POI map label of `route-poi-label`; the shared selection `passedPlaceFrom` is replaced by the
"next named route POI ahead" selection, and `ManoeuvreLabels.passing`, `CarCompactLabels.passing`,
`nav_passing` and `nav_car_passing` are removed.
