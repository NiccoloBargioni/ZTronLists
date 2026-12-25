#!/bin/bash
# usage: Scripts/parity/lazy.sh <udid> [rows]
# The loading strategy of a lazy ZTronList against the native list's: launches the demo's probe content (default
# 1000 rows, plain style) with each, on launch and with a jump to a row a screen and a half down and to one half
# way down the list, and prints how many different rows had their initializer called, their body evaluated, were
# shown and were removed (the demo's ProbeLog). No UI test drives it: an accessibility client makes SwiftUI's lazy
# stacks build rows for it, which is not the list's own strategy.
# ZT_SKIP_INSTALL=1 skips the install; ZT_APP is the app to install.
cd "$(dirname "$0")/../.." || exit 1
udid="${1:?udid}"; rows="${2:-1000}"
bundle=dev.ztron.ZTronListsDemo
out=$(mktemp -d) || exit 1
first=1
echo "| Moment | List | Initializers | Bodies | Shown | Removed |"
echo "| --- | --- | --- | --- | --- | --- |"
for moment in "launch" "jump:30" "jump:$((rows / 2))"; do
  for engine in native ztron; do
    extra=(); [ "$moment" != launch ] && extra=(-ZTScrollTo "${moment#jump:}")
    skip=1; [ "$first" = 1 ] && skip="${ZT_SKIP_INSTALL:-0}"; first=0
    started=$(date +%s)
    ZT_SKIP_INSTALL=$skip Scripts/parity/dump.sh "$udid" "$out/dump.txt" -ZTEngine "$engine" -ZTContent probe \
      -ZTRows "$rows" -ZTLazy 1 -ZTStyle plain -ZTDumpDelay 6 "${extra[@]}" >/dev/null || exit 1
    container=$(xcrun simctl get_app_container "$udid" "$bundle" data) || exit 1
    log="$container/Documents/probe.txt"
    for _ in $(seq 1 40); do [ -f "$log" ] && [ "$(stat -f %m "$log")" -ge "$started" ] && break; sleep 0.5; done
    python3 -I - "$log" "$moment" "$engine" <<'PY'
import re, sys
kinds = {}
for line in open(sys.argv[1], encoding="utf-8"):
    m = re.match(r"(\w+) (\d+)$", line.strip())
    if m:
        kinds.setdefault(m.group(1), set()).add(int(m.group(2)))
moment = sys.argv[2].replace("jump:", "jump to row ")
count = lambda kind: len(kinds.get(kind, ()))
print(f"| {moment} | {sys.argv[3]} | {count('init')} | {count('body')} | {count('appear')} | {count('disappear')} |")
PY
    xcrun simctl terminate "$udid" "$bundle" >/dev/null 2>&1
  done
done
