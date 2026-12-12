#!/usr/bin/env bash
# store-selftest.sh — the falsification of `tools/check-store-assets.sh` and the capture scripts' own refusals.
#
# A green check proves nothing until it has been shown capable of failing, so every rule the store check asserts is
# exercised here in both directions: a fixture that breaks the rule is refused with its own name, and the same fixture
# with the defect removed is accepted. Nothing here needs a device, a network or a committed frame: each case builds a
# throwaway store tree under `$TMPDIR`, fills it with flat-colour frames of the size the slot table names, and lets the
# real manifest writer (`tools/store/lib.sh store_rebuild`) derive the contract — the two halves are then checked
# against each other exactly as a real capture would leave them.
#
# Usage: bash tools/store/tests/store-selftest.sh [--list] [--case <store#caseName>]
# Exit:  0 every case passed, 1 a case failed, 2 the environment is unusable.
set -uo pipefail

here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
root=$(cd "$here/../../.." && pwd)
check="$root/tools/check-store-assets.sh"

CASES=(
  'store#anUnknownSlotIsRefused'
  'store#aSlotDirectoryTheTreeLacksIsRefused'
  'store#aFrameThatIsNotAJpegIsRefused'
  'store#aFrameOfTheWrongSizeIsRefused'
  'store#aFrameWiderThanTwoToOneIsRefused'
  'store#aFrameTallerThanOneToTwoIsRefused'
  'store#aFrameInsidePlaysBoundsPasses'
  'store#aFrameTheManifestDoesNotNameIsRefused'
  'store#aManifestEntryWithNoFrameIsRefused'
  'store#aFrameEditedAfterTheContractIsRefused'
  'store#aSlotBelowItsMinimumIsRefused'
  'store#aSlotAtItsMinimumPasses'
  'store#aFrameWithoutAThumbnailIsRefused'
  'store#aThumbnailOfAnotherWidthIsRefused'
  'store#anIconThatIsNot512IsRefused'
  'store#aFeatureGraphicOfAnotherSizeIsRefused'
  'store#anUndeclaredStateNameIsRefused'
  'store#noCaptureScriptClearsAppData'
  'store#theAaosSlotsAreTheTwoProfilesGoogleNames'
)

list_only=0
only_case=""
case "${1:-}" in
  --list) list_only=1 ;;
  --case) [ $# -ge 2 ] && [ "${2#--}" = "$2" ] || { echo "store-selftest: --case needs a value" >&2; exit 2; }; only_case="${2:-}" ;;
  "") ;;
  -h|--help) sed -n '2,16p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
  *) echo "store-selftest: unknown argument $1" >&2; exit 2 ;;
esac

if [ "$list_only" -eq 1 ]; then
  printf '%s\n' "${CASES[@]}"
  exit 0
fi

for tool in jq identify convert tesseract; do
  command -v "$tool" >/dev/null 2>&1 || { echo "store-selftest: $tool is required" >&2; exit 2; }
done
[ -x "$check" ] || { echo "store-selftest: $check is missing" >&2; exit 2; }

tmp=$(mktemp -d "${TMPDIR:-/tmp}/store-selftest.XXXXXX") || { echo "store-selftest: cannot create a scratch directory" >&2; exit 2; }
trap 'rm -rf "$tmp"' EXIT

fail_done=0
expect() { # <what> <expected> <got>
  if [ "$2" = "$3" ]; then echo "  ok   $1"; else echo "  FAIL $1: expected [$2] got [$3]"; fail_done=1; fi
}
expect_contains() { # <what> <needle> <haystack>
  case "$3" in *"$2"*) echo "  ok   $1";; *) echo "  FAIL $1: [$2] not in: $3"; fail_done=1;; esac
}
expect_absent() { # <what> <needle> <haystack>
  case "$3" in *"$2"*) echo "  FAIL $1: [$2] present in: $3"; fail_done=1;; *) echo "  ok   $1";; esac
}

# A throwaway store tree with the slot table, the manifest writer and one frame per slot row. `store_rebuild` is the
# production writer, so a fixture that is accepted is accepted by the same path a capture leaves behind.
new_fixture() { # → the fixture root
  local fix="$tmp/fixture"
  rm -rf "$fix"
  mkdir -p "$fix/tools/store" "$fix/store"
  cp "$root/tools/store/slots.tsv" "$fix/tools/store/slots.tsv"
  cp "$root/tools/store/lib.sh" "$fix/tools/store/lib.sh"
  local slot dir w h
  while IFS=$'\t' read -r slot dir w h _rest; do
    case "$slot" in ''|'#'*) continue;; esac
    [ -n "${h:-}" ] || continue
    mkdir -p "$fix/$dir"
    convert -size "${w}x${h}" xc:'#1A73E8' "$fix/$dir/01-map.jpg" 2>/dev/null
    convert -size "${w}x${h}" xc:'#1A73E8' "$fix/$dir/02-search.jpg" 2>/dev/null
  done < "$fix/tools/store/slots.tsv"
  convert -size 512x512 xc:'#1A73E8' "$fix/store/icon-512.png" 2>/dev/null
  convert -size 1024x500 xc:'#1A73E8' "$fix/store/feature-graphic.png" 2>/dev/null
  ( cd "$fix" && bash -c '. tools/store/lib.sh; store_rebuild "$PWD"' >/dev/null 2>&1 )
  printf '%s\n' "$fix"
}

run_check() { # <fixture> → sets CHECK_OUT / CHECK_STATUS
  CHECK_OUT=$(bash "$check" --root "$1" 2>&1)
  CHECK_STATUS=$?
}

run_case() { # <case name> — the body is chosen by name
  local name="$1" fix
  case "$name" in
    store#anUnknownSlotIsRefused)
      fix=$(new_fixture)
      # A frame in a directory the slot table does not name, and a manifest entry that follows it.
      mkdir -p "$fix/store/phone-old"
      convert -size 1080x1920 xc:'#1A73E8' "$fix/store/phone-old/03-extra.jpg" 2>/dev/null
      jq --arg f store/phone-old/03-extra.jpg '.frames += [{slot:"phone-old", file:$f, state:"extra", width:1080, height:1920, sha256:"deadbeef"}]' \
        "$fix/store/manifest.json" > "$fix/store/m.json" && mv "$fix/store/m.json" "$fix/store/manifest.json"
      run_check "$fix"
      expect "refused" 1 "$CHECK_STATUS"
      expect_contains "names the undeclared slot" "manifest-slot-unknown store/phone-old/03-extra.jpg" "$CHECK_OUT"
      ;;
    store#aSlotDirectoryTheTreeLacksIsRefused)
      fix=$(new_fixture)
      rm -rf "$fix/store/aaos-landscape"
      run_check "$fix"
      expect "refused" 1 "$CHECK_STATUS"
      expect_contains "names the missing directory" "slot-missing store/aaos-landscape" "$CHECK_OUT"
      ;;
    store#aFrameThatIsNotAJpegIsRefused)
      fix=$(new_fixture)
      convert -size 1080x1920 xc:red "$fix/store/phone/01-map.png" 2>/dev/null
      run_check "$fix"
      expect "refused" 1 "$CHECK_STATUS"
      expect_contains "names the foreign file" "frame-not-a-jpeg-file store/phone/01-map.png" "$CHECK_OUT"
      ;;
    store#aFrameOfTheWrongSizeIsRefused)
      fix=$(new_fixture)
      convert -size 1080x2400 xc:'#1A73E8' "$fix/store/phone/01-map.jpg" 2>/dev/null
      run_check "$fix"
      expect "refused" 1 "$CHECK_STATUS"
      expect_contains "names the size" "frame-wrong-size store/phone/01-map.jpg is 1080x2400" "$CHECK_OUT"
      ;;
    store#aFrameWiderThanTwoToOneIsRefused)
      fix=$(new_fixture)
      # 1600x700 is 2.28:1 — the shape the 1080x2400 phone AVD has against Play's ceiling.
      awk -F'\t' 'BEGIN{OFS="\t"} $1=="phone-portrait" { $3=1600; $4=700 } { print }' \
        "$fix/tools/store/slots.tsv" > "$fix/tools/store/slots.new" && mv "$fix/tools/store/slots.new" "$fix/tools/store/slots.tsv"
      rm -f "$fix/store/phone"/*.jpg
      convert -size 1600x700 xc:'#1A73E8' "$fix/store/phone/01-map.jpg" 2>/dev/null
      convert -size 1600x700 xc:'#1A73E8' "$fix/store/phone/02-search.jpg" 2>/dev/null
      ( cd "$fix" && bash -c '. tools/store/lib.sh; store_rebuild "$PWD"' >/dev/null 2>&1 )
      run_check "$fix"
      expect "refused" 1 "$CHECK_STATUS"
      expect_contains "names the shape" "frame-too-wide store/phone/01-map.jpg" "$CHECK_OUT"
      ;;
    store#aFrameTallerThanOneToTwoIsRefused)
      fix=$(new_fixture)
      awk -F'\t' 'BEGIN{OFS="\t"} $1=="phone-portrait" { $3=700; $4=1600 } { print }' \
        "$fix/tools/store/slots.tsv" > "$fix/tools/store/slots.new" && mv "$fix/tools/store/slots.new" "$fix/tools/store/slots.tsv"
      rm -f "$fix/store/phone"/*.jpg
      convert -size 700x1600 xc:'#1A73E8' "$fix/store/phone/01-map.jpg" 2>/dev/null
      convert -size 700x1600 xc:'#1A73E8' "$fix/store/phone/02-search.jpg" 2>/dev/null
      ( cd "$fix" && bash -c '. tools/store/lib.sh; store_rebuild "$PWD"' >/dev/null 2>&1 )
      run_check "$fix"
      expect "refused" 1 "$CHECK_STATUS"
      expect_contains "names the shape" "frame-too-tall store/phone/01-map.jpg" "$CHECK_OUT"
      ;;
    store#aFrameInsidePlaysBoundsPasses)
      fix=$(new_fixture)
      run_check "$fix"
      expect "accepted" 0 "$CHECK_STATUS"
      expect_contains "reports the set" "STORE-ASSETS: ok" "$CHECK_OUT"
      ;;
    store#aFrameTheManifestDoesNotNameIsRefused)
      fix=$(new_fixture)
      convert -size 1080x1920 xc:'#1A73E8' "$fix/store/phone/03-route.jpg" 2>/dev/null
      run_check "$fix"
      expect "refused" 1 "$CHECK_STATUS"
      expect_contains "names the unmanifested frame" "frame-not-in-manifest store/phone/03-route.jpg" "$CHECK_OUT"
      ;;
    store#aManifestEntryWithNoFrameIsRefused)
      fix=$(new_fixture)
      rm -f "$fix/store/phone/02-search.jpg"
      run_check "$fix"
      expect "refused" 1 "$CHECK_STATUS"
      expect_contains "names the dangling entry" "manifest-entry-without-frame store/phone/02-search.jpg" "$CHECK_OUT"
      ;;
    store#aFrameEditedAfterTheContractIsRefused)
      fix=$(new_fixture)
      convert -size 1080x1920 xc:'#FFFFFF' "$fix/store/phone/01-map.jpg" 2>/dev/null
      run_check "$fix"
      expect "refused" 1 "$CHECK_STATUS"
      expect_contains "names the digest" "manifest-digest-mismatch store/phone/01-map.jpg" "$CHECK_OUT"
      ;;
    store#aSlotBelowItsMinimumIsRefused)
      fix=$(new_fixture)
      rm -f "$fix/store/aaos-portrait/02-search.jpg"
      run_check "$fix"
      expect "refused" 1 "$CHECK_STATUS"
      expect_contains "names the count" "slot-below-minimum store/aaos-portrait holds 1" "$CHECK_OUT"
      ;;
    store#aSlotAtItsMinimumPasses)
      fix=$(new_fixture)
      # The fixture holds exactly the minimum in every slot, so nothing but the counting rule can refuse it.
      run_check "$fix"
      expect "accepted" 0 "$CHECK_STATUS"
      expect_absent "no count refusal" "slot-below-minimum" "$CHECK_OUT"
      ;;
    store#aFrameWithoutAThumbnailIsRefused)
      fix=$(new_fixture)
      rm -f "$fix/docs/store/phone-01-map.png"
      run_check "$fix"
      expect "refused" 1 "$CHECK_STATUS"
      expect_contains "names the thumbnail" "thumbnail-missing docs/store/phone-01-map.png" "$CHECK_OUT"
      ;;
    store#aThumbnailOfAnotherWidthIsRefused)
      fix=$(new_fixture)
      convert -size 800x1422 xc:'#1A73E8' "$fix/docs/store/phone-01-map.png" 2>/dev/null
      run_check "$fix"
      expect "refused" 1 "$CHECK_STATUS"
      expect_contains "names the width" "thumbnail-width docs/store/phone-01-map.png" "$CHECK_OUT"
      ;;
    store#anIconThatIsNot512IsRefused)
      fix=$(new_fixture)
      convert -size 192x192 xc:'#1A73E8' "$fix/store/icon-512.png" 2>/dev/null
      run_check "$fix"
      expect "refused" 1 "$CHECK_STATUS"
      expect_contains "names the icon" "brand-wrong-size store/icon-512.png" "$CHECK_OUT"
      ;;
    store#aFeatureGraphicOfAnotherSizeIsRefused)
      fix=$(new_fixture)
      convert -size 1024x1023 xc:'#1A73E8' "$fix/store/feature-graphic.png" 2>/dev/null
      run_check "$fix"
      expect "refused" 1 "$CHECK_STATUS"
      expect_contains "names the graphic" "brand-wrong-size store/feature-graphic.png" "$CHECK_OUT"
      ;;
    store#anUndeclaredStateNameIsRefused)
      STATE_OUT=$(cd "$root" && bash tools/store/capture-phone.sh 99-invented 2>&1)
      STATE_STATUS=$?
      # Refused before adb is touched: the run must not need a device to say the name is not declared.
      expect "refused" 2 "$STATE_STATUS"
      expect_contains "names the unknown state" "unknown state '99-invented'" "$STATE_OUT"
      ;;
    store#noCaptureScriptClearsAppData)
      # The maps an AVD carries are the slowest thing to get back, so no capture script may uninstall or clear.
      # Comment lines are stripped first: the scripts say in prose that they do none of this, and that sentence must
      # not be the thing that reddens the case.
      HITS=$(cd "$root" && sed -E 's/#.*$//' tools/store/*.sh | grep -nE 'uninstall|pm +clear|wipe-data')
      expect "no destructive command" "" "$HITS"
      ;;
    store#theAaosSlotsAreTheTwoProfilesGoogleNames)
      AAOS=$(awk -F'\t' '$1 ~ /^aaos-/ { printf "%s=%sx%s ", $1, $3, $4 }' "$root/tools/store/slots.tsv")
      expect "the two profiles" "aaos-portrait=800x1280 aaos-landscape=1024x768 " "$AAOS"
      ;;
    *) echo "  FAIL unknown case $name"; fail_done=1 ;;
  esac
}

printf 'store-selftest: %s cases\n' "${#CASES[@]}"
ran=0
failed=0
for c in "${CASES[@]}"; do
  [ -z "$only_case" ] || [ "$only_case" = "$c" ] || continue
  printf '%s\n' "$c"
  ran=$((ran+1))
  before=$fail_done
  run_case "$c"
  [ "$fail_done" -eq "$before" ] || failed=$((failed+1))
done

if [ "$ran" -eq 0 ]; then
  echo "store-selftest: no case matched '$only_case'" >&2
  exit 2
fi
if [ "$fail_done" -eq 0 ]; then
  printf 'store-selftest: %d of %d cases passed\n' "$ran" "$ran"
  exit 0
fi
printf 'store-selftest: %d of %d cases failed\n' "${failed:-1}" "$ran"
exit 1
