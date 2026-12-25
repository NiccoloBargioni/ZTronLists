#!/usr/bin/env python3
"""Summary of tours: summary.py <docs/parity/tours/label>...

One line per tour: its pairs, how many are clean (as report.py counts them) and, for the others, how many per
content. Reads report.py's output, so the two never disagree.
"""
import collections
import os
import subprocess
import sys

here = os.path.dirname(os.path.abspath(__file__))
print("| Tour | Pairs | Clean | Not clean, by content |")
print("| --- | --- | --- | --- |")
for root in sys.argv[1:]:
    out = subprocess.run([sys.executable, os.path.join(here, "report.py"), root], capture_output=True, text=True).stdout
    lines = out.splitlines()
    if not lines:
        print(f"| {os.path.basename(root.rstrip('/'))} | no report | | |")
        continue
    pairs, clean = lines[0].split()[0], lines[0].split()[2]
    groups = collections.Counter()
    for line in lines[2:]:
        parts = line.split()
        if len(parts) < 7:
            continue
        unmatched = int(parts[3]) + int(parts[4])
        share = float(parts[5])
        if unmatched > 0 or (share == share and share >= 0.01):
            groups[parts[1].split("-", 1)[1]] += 1
    detail = ", ".join(f"{name} {count}" for name, count in sorted(groups.items())) or "none"
    print(f"| {os.path.basename(root.rstrip('/'))} | {pairs} | {clean} | {detail} |")
