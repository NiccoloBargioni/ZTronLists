#!/bin/bash
# usage: Scripts/parity/dump.sh <udid> <out.txt> [launch args...]
# Relaunches the demo with -ZTDump 1 and copies the view-hierarchy dump it writes (frames, fonts, colours, effects
# of every view) to <out.txt>. ZT_APPEARANCE=dark|light switches the appearance; ZT_SKIP_INSTALL=1 skips the install.
cd "$(dirname "$0")/../.." || exit 1
udid="${1:?udid}"; out="${2:?out.txt}"; shift 2
app=${ZT_APP:-Demo/DerivedData/Build/Products/Debug-iphonesimulator/ZTronListsDemo.app}
bundle=dev.ztron.ZTronListsDemo
[ -n "$ZT_APPEARANCE" ] && xcrun simctl ui "$udid" appearance "$ZT_APPEARANCE" >/dev/null
[ "$ZT_SKIP_INSTALL" = 1 ] || xcrun simctl install "$udid" "$app"
container=$(xcrun simctl get_app_container "$udid" "$bundle" data) || exit 1
xcrun simctl terminate "$udid" "$bundle" >/dev/null 2>&1
# A dump left by an earlier launch is older than this one and is not taken for it.
started=$(date +%s)
xcrun simctl launch "$udid" "$bundle" -ZTDump 1 "$@" >/dev/null
fresh() { [ -f "$container/Documents/dump.txt" ] && [ "$(stat -f %m "$container/Documents/dump.txt")" -ge "$started" ]; }
for _ in $(seq 1 "${ZT_WAIT:-60}"); do fresh && break; sleep 0.5; done
fresh || { echo "no dump: $out" >&2; exit 1; }
sleep 0.3
mkdir -p "$(dirname "$out")"
cp "$container/Documents/dump.txt" "$out" 2>/dev/null && echo "$out"
