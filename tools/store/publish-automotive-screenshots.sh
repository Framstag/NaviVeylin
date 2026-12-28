#!/usr/bin/env bash
# publish-automotive-screenshots.sh — upload the AAOS listing frames as Play's `automotiveScreenshots`.
#
# Gradle Play Publisher has no directory for the `automotiveScreenshots` image type, so the two AAOS slots
# (`store/aaos-portrait` 800x1280 and `store/aaos-landscape` 1024x768 — Google's own profiles, see
# `tools/store/slots.tsv`) are uploaded through the Android Publisher API directly. The frames are read from
# `store/` (single source of bytes, checked by `tools/check-store-assets.sh`); one listing language per
# `app/src/main/play/listings/<lang>/` directory is covered, and `default-language` inherits nothing, so every
# language gets the same frames.
#
# Credentials: `app/play-service-account.json` (gitignored) or the JSON contents in ANDROID_PUBLISHER_CREDENTIALS.
# Prints statuses and API errors only; never prints the key or the access token.
#
# Usage: publish-automotive-screenshots.sh [--dry-run]
set -euo pipefail
script_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
root=$(cd "$script_dir/../.." && pwd)
cd "$root"

dry=0
[ "${1:-}" = "--dry-run" ] && dry=1

key_file="app/play-service-account.json"
if [ -f "$key_file" ]; then
  key=$(cat "$key_file")
elif [ -n "${ANDROID_PUBLISHER_CREDENTIALS:-}" ]; then
  key=$ANDROID_PUBLISHER_CREDENTIALS
else
  printf 'publish-automotive-screenshots: no key at %s and ANDROID_PUBLISHER_CREDENTIALS unset\n' "$key_file" >&2
  exit 2
fi

pkg=$(grep -n 'applicationId' app/build.gradle.kts | head -1 | sed 's/.*= *"\([^"]*\)".*/\1/' | tr -d ' ')
[ -n "$pkg" ] || { printf 'publish-automotive-screenshots: applicationId not found\n' >&2; exit 2; }

frames=()
for f in store/aaos-portrait/*.jpg store/aaos-landscape/*.jpg; do [ -f "$f" ] && frames+=("$f"); done
[ ${#frames[@]} -gt 0 ] || { printf 'publish-automotive-screenshots: no AAOS frames under store/\n' >&2; exit 2; }

b64url() { openssl base64 -A | tr '+/' '-_' | tr -d '='; }
now=$(date +%s); exp=$((now + 3600))
header=$(printf '%s' '{"alg":"RS256","typ":"JWT"}' | b64url)
token_uri=$(printf '%s' "$key" | jq -r '.token_uri')
claims=$(jq -cn --arg iss "$(printf '%s' "$key" | jq -r '.client_email')" \
  --arg scope "https://www.googleapis.com/auth/androidpublisher" \
  --arg aud "$token_uri" --argjson iat "$now" --argjson exp "$exp" \
  '{iss:$iss,scope:$scope,aud:$aud,iat:$iat,exp:$exp}' | b64url)
pem=$(mktemp); printf '%s' "$key" | jq -r '.private_key' > "$pem"
sig=$(printf '%s.%s' "$header" "$claims" | openssl dgst -sha256 -sign "$pem" | b64url)
rm -f "$pem"
tok=$(curl -sS "$token_uri" -H 'Content-Type: application/x-www-form-urlencoded' \
  --data-urlencode 'grant_type=urn:ietf:params:oauth:grant-type:jwt-bearer' \
  --data-urlencode "assertion=$header.$claims.$sig" | jq -r '.access_token // empty')
[ -n "$tok" ] || { printf 'publish-automotive-screenshots: token request failed\n' >&2; exit 1; }

api="https://androidpublisher.googleapis.com/androidpublisher/v3/applications/$pkg"
upload="https://androidpublisher.googleapis.com/upload/androidpublisher/v3/applications/$pkg"

if [ "$dry" = 1 ]; then
  for d in app/src/main/play/listings/*/; do
    printf 'would upload for %s: %s frame(s) as automotiveScreenshots\n' "$(basename "$d")" "${#frames[@]}"
  done
  exit 0
fi

edit=$(curl -sS -X POST "$api/edits" -H "Authorization: Bearer $tok" \
  -H 'Content-Type: application/json' -d '{}' | jq -r '.id // empty')
[ -n "$edit" ] || { printf 'publish-automotive-screenshots: edits.insert failed\n' >&2; exit 1; }
echo "edit: ok"

fail=0
for d in app/src/main/play/listings/*/; do
  lang=$(basename "$d")
  code=$(curl -sS -o /dev/null -w '%{http_code}' -X DELETE \
    "$api/edits/$edit/listings/$lang/automotiveScreenshots" -H "Authorization: Bearer $tok")
  echo "$lang: deleteall automotiveScreenshots -> HTTP $code"
  [ "$code" = "204" ] || [ "$code" = "200" ] || fail=1
  for f in "${frames[@]}"; do
    resp=$(curl -sS -w '\n%{http_code}' -X POST \
      "$upload/edits/$edit/listings/$lang/automotiveScreenshots?uploadType=media" \
      -H "Authorization: Bearer $tok" -H 'Content-Type: image/jpeg' \
      --data-binary "@$f")
    code=$(printf '%s' "$resp" | tail -n1); out=$(printf '%s' "$resp" | sed '$d')
    if [ "$code" = "200" ]; then
      echo "$lang: upload $(basename "$f") -> HTTP 200"
    else
      echo "$lang: upload $(basename "$f") -> HTTP $code"
      printf '%s\n' "$out" | jq -c '.error | {code,message}' 2>/dev/null || true
      fail=1
    fi
  done
done

if [ "$fail" != 0 ]; then
  curl -sS -o /dev/null -X DELETE "$api/edits/$edit" -H "Authorization: Bearer $tok" || true
  printf 'publish-automotive-screenshots: upload failed; edit discarded\n' >&2
  exit 1
fi
code=$(curl -sS -o /dev/null -w '%{http_code}' -X POST "$api/edits/$edit:commit" \
  -H "Authorization: Bearer $tok" -H 'Content-Type: application/json' -d '{}')
echo "edits.commit: HTTP $code"
[ "$code" = "200" ] || exit 1
