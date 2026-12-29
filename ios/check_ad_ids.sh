#!/bin/sh
set -eu
fail() {
  echo "error: Invalid iOS AdMob IDs. Check Flutter/Ads.xcconfig. $1" >&2
  exit 1
}
app=${WIFI_AD_APP_ID:-}
unit=${WIFI_AD_BANNER_ID:-}
printf '%s\n' "$app" | grep -Eq '^ca-app-pub-[0-9]{16}~[0-9]{10}$' || fail "Missing or malformed app ID."
printf '%s\n' "$unit" | grep -Eq '^ca-app-pub-[0-9]{16}/[0-9]{10}$' || fail "Missing or malformed fixed banner ID."
[ "${app%~*}" = "${unit%/*}" ] || fail "Publisher mismatch."
case "${CONFIGURATION:-}" in
  Debug|Profile)
    [ "${FLUTTER_BUILD_MODE:-}" != release ] || fail "Release mode requires Release configuration."
    [ "$app" = "$WIFI_TEST_APP_ID" ] && [ "$unit" = "$WIFI_TEST_BANNER_ID" ] || fail "Debug and Profile must use test IDs."
    ;;
  *)
    [ -n "${WIFI_TEST_APP_ID:-}" ] && [ "${app%~*}" != "${WIFI_TEST_APP_ID%~*}" ] || fail "Test publisher forbidden in Release."
    ;;
esac
