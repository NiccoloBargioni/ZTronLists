#!/bin/bash
# usage: Scripts/parity/tour.sh <udid> <label> [extra launch args...]
# Runs the demo's tour (-ZTTour 1: every engine, style, content, appearance and orientation in one launch) on the
# booted simulator <udid> and copies its dumps and PNGs to docs/parity/tours/<label>/<orientation>-<scheme>/.
# Restrict it with e.g. -ZTTourStyles "plain inset" -ZTTourContents "basic edge" -ZTTourSchemes light
# -ZTTourOrientations portrait -ZTTourEngines ztron; ZT_SKIP_INSTALL=1 skips the install; ZT_WAIT is the timeout
# in seconds (default 1800).
cd "$(dirname "$0")/../.." || exit 1
udid="${1:?udid}"; label="${2:?label}"; shift 2
app=${ZT_APP:-Demo/DerivedData/Build/Products/Debug-iphonesimulator/ZTronListsDemo.app}
bundle=dev.ztron.ZTronListsDemo
[ "$ZT_SKIP_INSTALL" = 1 ] || xcrun simctl install "$udid" "$app" || exit 1
container=$(xcrun simctl get_app_container "$udid" "$bundle" data) || exit 1
xcrun simctl terminate "$udid" "$bundle" >/dev/null 2>&1
# The demo clears its own tour folder when a tour starts; until it has, a `done` left by an earlier tour is older
# than this launch and is not taken for this one's.
started=$(date +%s)
xcrun simctl launch "$udid" "$bundle" -ZTTour 1 "$@" >/dev/null || exit 1
finished() { [ -f "$container/Documents/tour/done" ] && [ "$(stat -f %m "$container/Documents/tour/done")" -ge "$started" ]; }
for _ in $(seq 1 "${ZT_WAIT:-1800}"); do finished && break; sleep 1; done
finished || { echo "tour timed out: $label"; exit 1; }
mkdir -p "docs/parity/tours/$label"
cp -R "$container/Documents/tour/" "docs/parity/tours/$label/"
xcrun simctl terminate "$udid" "$bundle" >/dev/null 2>&1
echo "tour done: $label ($(find "docs/parity/tours/$label" -name '*.txt' | wc -l | tr -d ' ') dumps)"
