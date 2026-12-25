#!/usr/bin/env python3
"""Parity report of a tour: report.py <docs/parity/tours/label> [--worst N] [--sheets]

For every native/ztron pair of the tour, counts the primitives (text boxes, coloured rectangles) that do not match
within one pixel and the share of pixels that differ by more than 8 levels of 255, then prints one line per pair, worst
first. --sheets writes a native | ztron | diff sheet next to each pair that differs (…-diff.png).
"""
import os
import sys
import importlib.util

import numpy as np
from PIL import Image

here = os.path.dirname(os.path.abspath(__file__))


def load_compare():
    # compare.py is a script: run its functions without its command-line tail.
    source = open(os.path.join(here, "compare.py"), encoding="utf-8").read().split("\nnative, ztron = primitives")[0]
    module = {}
    exec(compile(source, "compare.py", "exec"), module)
    return module


cmp = load_compare()
root = sys.argv[1]
worst = int(sys.argv[sys.argv.index("--worst") + 1]) if "--worst" in sys.argv else None
sheets = "--sheets" in sys.argv
rows = []
for folder in sorted(os.listdir(root)):
    path = os.path.join(root, folder)
    if not os.path.isdir(path): continue
    for name in sorted(os.listdir(path)):
        if not (name.startswith("native-") and name.endswith(".txt")): continue
        scenario = name[len("native-"):-4]
        z = os.path.join(path, f"ztron-{scenario}.txt")
        if not os.path.exists(z): continue
        native, ztron = cmp["primitives"](os.path.join(path, name)), cmp["primitives"](z)
        native, ztron = cmp["visible"](native, ztron), cmp["visible"](ztron, native)
        only_n, only_z = cmp["match"](native, ztron, 0.34)
        # As compare.py: a native cell still at its estimated place below the bottom edge is not counted.
        height = cmp["window_height"](os.path.join(path, name))
        if height is not None:
            only_n = [item for item in only_n if item[2] + item[4] <= height + 0.34]
        share, mean = float("nan"), float("nan")
        pn, pz = os.path.join(path, f"native-{scenario}.png"), os.path.join(path, f"ztron-{scenario}.png")
        if os.path.exists(pn) and os.path.exists(pz):
            a = np.asarray(Image.open(pn).convert("RGB")).astype(int)
            b = np.asarray(Image.open(pz).convert("RGB")).astype(int)
            if a.shape == b.shape:
                d = np.abs(a - b).max(axis=2)
                # More than 8 of 255 on any channel. A separator of iOS 26 is 23 from a white row, so anything
                # looser would not see one; what stays under 8 is the anti-aliasing of rounded corners (3 to 9).
                mask = d > 8
                share, mean = mask.mean() * 100, np.abs(a - b).mean()
                if sheets and mask.any():
                    vis = b.copy(); vis[mask] = [255, 0, 255]
                    gap = np.full((a.shape[0], 6, 3), 128)
                    sheet = Image.fromarray(np.concatenate([a, gap, b, gap, vis], axis=1).astype(np.uint8))
                    if sheet.width > 2400: sheet = sheet.resize((2400, int(sheet.height * 2400 / sheet.width)))
                    sheet.save(os.path.join(path, f"{scenario}-diff.png"))
        rows.append((len(only_n) + len(only_z), share, folder, scenario, len(native), len(only_n), len(only_z), mean))

rows.sort(key=lambda r: (-(r[1] if r[1] == r[1] else 0), -r[0]))
clean = sum(1 for r in rows if r[0] == 0 and (r[1] != r[1] or r[1] < 0.01))
print(f"{len(rows)} pairs, {clean} clean (no unmatched primitive, < 0.01% differing pixels)")
print(f"{'folder':18} {'scenario':24} {'prims':>5} {'-nat':>4} {'-zt':>4} {'px%':>7} {'mean':>6}")
for r in rows[:worst] if worst else rows:
    print(f"{r[2]:18} {r[3]:24} {r[4]:5d} {r[5]:4d} {r[6]:4d} {r[1]:7.3f} {r[7]:6.2f}")
