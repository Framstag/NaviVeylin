#!/usr/bin/env bash
# Cross-reference edges among the root files of com.naviveylin.core, and the proposed partition.
# A declaration is a top-level type, function or property; a reference is the name used in another file's text.
set -uo pipefail
cd "$(dirname "$0")/core/src/main/java/com/naviveylin/core" || exit 1

DECL='^(public |internal |private |protected |abstract |open |sealed |data |value |annotation |expect |actual |external |inline |suspend |operator |const |lateinit )*(class|interface|object|enum class|fun interface|typealias|fun|val|var)[[:space:]]+[A-Za-z_][A-Za-z0-9_]*'

decls() { # <file>
  grep -oE "$DECL" "$1" | sed -E 's/.*[[:space:]]([A-Za-z_][A-Za-z0-9_]*)$/\1/' | sort -u
}

: > /tmp/decl-owner.tsv
for f in *.kt; do
  while IFS= read -r t; do [ -n "$t" ] && printf '%s\t%s\n' "$t" "$f" >> /tmp/decl-owner.tsv; done < <(decls "$f")
done

group_of() { awk -v f="$1" '{ for (i = 2; i <= NF; i++) if ($i == f) { print $1; exit } }' /tmp/partition.tsv; }

cat > /tmp/partition.tsv <<'PART'
port	AutoClientProvider.kt AutoFavoritesProvider.kt AutoLocationProvider.kt AutoSearchHistoryProvider.kt AutoSettingsProvider.kt CarSessionPresence.kt DrivingModeProvider.kt NavigationViewModel.kt
geometry	ProjectionUtils.kt VehicleAnchor.kt VehicleMarkerGeometry.kt OverrunWindow.kt RenderBufferPool.kt CarMapViewportProvider.kt GeoDistance.kt
follow	FollowDisplayState.kt FollowPrediction.kt FollowRefreshPolicy.kt SpeedStaleness.kt SpeedZoomTable.kt ZoomAnimation.kt ZoomWalk.kt GpsMarkerPalette.kt FixFreshness.kt
guidance	RouteRows.kt RouteStepGuidance.kt Manoeuvre.kt ManoeuvreLabels.kt ManoeuvreTurnTypes.kt RouteLength.kt NavigationState.kt NavigationFailure.kt NavigationFailureMapping.kt FreeDrivingStatusProvider.kt DistanceFormat.kt CoordinateFormat.kt GroupOrdering.kt
diagnostics	DiagnosticsLog.kt DiagnosticsPlatform.kt LogLineCoordinates.kt NotificationIds.kt NativeTileDataCache.kt MapStyleLoadReporter.kt EngineDispatchers.kt EngineTimeSource.kt
platform	AutoSettings.kt AutoPositionUtil.kt BundledMapStyles.kt ShortLinkResolver.kt BasemapReloadNotifier.kt StartMapSelection.kt StringResolver.kt
PART

echo "== files with no group:"
for f in *.kt; do [ -z "$(group_of "$f")" ] && echo "  $f"; done

echo "== files declaring nothing (no name to reference):"
for f in *.kt; do [ -s /dev/null ]; [ -z "$(decls "$f")" ] && echo "  $f"; done
echo "== declarations per file (files whose names other files use):"
echo "== cross-group edges:"
for f in *.kt; do
  g=$(group_of "$f"); [ -n "$g" ] || continue
  while IFS= read -r t; do
    [ -n "$t" ] || continue
    owner=$(awk -v t="$t" '$1 == t { print $2; exit }' /tmp/decl-owner.tsv)
    [ -n "$owner" ] || continue
    [ "$owner" = "$f" ] && continue
    grep -qE "(^|[^A-Za-z0-9_])$t([^A-Za-z0-9_]|$)" "$f" || continue
    og=$(group_of "$owner")
    [ "${ALL_EDGES:-0}" = 1 ] && og=""
    [ "$og" = "$g" ] && continue
    printf '%s(%s) -> %s(%s) : %s\n' "$f" "$g" "$owner" "$og" "$t"
  done < <(cut -f1 /tmp/decl-owner.tsv | sort -u)
done | sort -u
