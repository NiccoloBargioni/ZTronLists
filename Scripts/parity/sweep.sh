#!/bin/bash
# usage: Scripts/parity/sweep.sh <udid> <label> <engine> [extra launch args...]
# For every list style and content, launches the demo with <engine> (native|ztron), saves the view-hierarchy dump to
# docs/parity/dumps/<label>/<engine>-<style>-<content>.txt and a screenshot to docs/parity/captures/<label>/…png.
# ZT_APPEARANCE=dark|light switches the simulator appearance first (the label should say which).
# ZT_STYLES / ZT_CONTENTS restrict the sweep (space-separated).
cd "$(dirname "$0")/../.." || exit 1
udid="${1:?udid}"; label="${2:?label}"; engine="${3:?engine}"; shift 3
app=Demo/DerivedData/Build/Products/Debug-iphonesimulator/ZTronListsDemo.app
bundle=dev.ztron.ZTronListsDemo
styles="${ZT_STYLES:-automatic plain inset grouped insetGrouped sidebar}"
contents="${ZT_CONTENTS:-basic sections long labels custom}"
[ -n "$ZT_APPEARANCE" ] && xcrun simctl ui "$udid" appearance "$ZT_APPEARANCE" >/dev/null
xcrun simctl status_bar "$udid" override --time "9:41" --batteryState charged --batteryLevel 100 --wifiBars 3 --cellularBars 4 --operatorName "" >/dev/null 2>&1
[ "$ZT_SKIP_INSTALL" = 1 ] || xcrun simctl install "$udid" "$app" || exit 1
container=$(xcrun simctl get_app_container "$udid" "$bundle" data) || exit 1
mkdir -p "docs/parity/dumps/$label" "docs/parity/captures/$label"
# `simctl io screenshot` can take a minute on a loaded machine: give it ZT_SHOT_WAIT seconds (default 90), twice.
# ZT_NO_SHOT=1 skips the screenshots (dumps only).
shot() {
  for _ in 1 2; do
    rm -f "$1"
    xcrun simctl io "$udid" screenshot --type=png "$1" >/dev/null 2>&1 & pid=$!
    for _ in $(seq 1 $((2 * ${ZT_SHOT_WAIT:-90}))); do kill -0 $pid 2>/dev/null || break; sleep 0.5; done
    if kill -0 $pid 2>/dev/null; then kill $pid 2>/dev/null; wait $pid 2>/dev/null; else wait $pid && [ -s "$1" ] && return 0; fi
  done
  return 1
}
for style in $styles; do
  for content in $contents; do
    name="$engine-$style-$content"
    rm -f "$container/Documents/dump.txt"
    xcrun simctl terminate "$udid" "$bundle" >/dev/null 2>&1
    xcrun simctl launch "$udid" "$bundle" -ZTEngine "$engine" -ZTStyle "$style" -ZTContent "$content" -ZTDump 1 "$@" >/dev/null
    for _ in $(seq 1 "${ZT_WAIT:-80}"); do [ -f "$container/Documents/dump.txt" ] && break; sleep 0.5; done
    sleep 0.3
    cp "$container/Documents/dump.txt" "docs/parity/dumps/$label/$name.txt" 2>/dev/null || echo "no dump: $name"
    [ "$ZT_NO_SHOT" = 1 ] || shot "docs/parity/captures/$label/$name.png" || echo "no capture: $name"
  done
done
echo "sweep done: $label $engine"
