#!/bin/bash
# usage: Scripts/test-ui.sh [simulator name or UDID] [extra xcodebuild args]
# Runs the demo's UI tests (XCUITest) on a simulator; default: the package's own iOS 17.5 iPhone
# (`ztron-lists-17.5-iPhone-15`, see CLAUDE.md), so a simulator another session is using is never picked by name.
cd "$(dirname "$0")/.." || exit 1
target="${1:-ztron-lists-17.5-iPhone-15}"; shift
if [[ "$target" =~ ^[0-9A-F]{8}-[0-9A-F]{4}-[0-9A-F]{4}-[0-9A-F]{4}-[0-9A-F]{12}$ ]]; then
  destination="platform=iOS Simulator,id=$target"
else
  destination="platform=iOS Simulator,name=$target"
fi
xcodebuild test -quiet -project Demo/ZTronListsDemo.xcodeproj -scheme ZTronListsDemo \
  -destination "$destination" -derivedDataPath Demo/DerivedData -collect-test-diagnostics never CODE_SIGNING_ALLOWED=NO "$@"
