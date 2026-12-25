#!/usr/bin/env python3
"""Compare the geometry of two hierarchy dumps: compare.py <native.txt> <ztron.txt> [tolerance pt]

Reduces each dump to what is drawn: text boxes (CGDrawingView, or CGDrawingLayer from iOS 26), symbols drawn as
shapes, images and coloured rectangles (row backgrounds, separators), then matches them by frame (and colour) within
the tolerance (default 0.34 pt, one pixel at 3x). Prints the counts and every primitive found on one side only. Exit status 1 if anything is unmatched.
A primitive of the native list alone that reaches below the window's bottom edge is not counted (a cell still at its
estimated place); the pixels above the edge are compared by report.py.
"""
import re
import sys

FRAME = re.compile(r"frame=\((-?[\d.]+),(-?[\d.]+) (-?[\d.]+)x(-?[\d.]+)\)")
BG = re.compile(r"\bbg=rgba\(([\d.,]+)\)")
FILL = re.compile(r"\bfill=rgba\(([\d.,]+)\)")
SKIP = ("ScrollIndicator", "DecorationView", "UISwitch", "UIImageView")


def primitives(path):
    items, skip_depth, window = [], None, None
    for raw in open(path, encoding="utf-8"):
        line = raw.rstrip("\n")
        if line.startswith("window "):
            m = re.search(r"\(0,0 ([\d.]+)x([\d.]+)\)", line)
            window = (float(m.group(1)), float(m.group(2)))
            continue
        depth = (len(line) - len(line.lstrip(" "))) // 2
        name = line.strip().split(" ")[0]
        if skip_depth is not None:
            if depth > skip_depth: continue
            skip_depth = None
        if any(s in name for s in SKIP):
            skip_depth = depth
            continue
        m = FRAME.search(line)
        if not m: continue
        x, y, w, h = (float(v) for v in m.groups())
        if w <= 0 or h <= 0: continue
        # Off screen: a lazy stack may keep a row more than a collection view does; nothing of it is seen.
        if window and (y >= window[1] or y + h <= 0 or x >= window[0] or x + w <= 0): continue
        if name in ("CGDrawingView", "L:CGDrawingLayer"):
            # A line of text whose top few points alone are on screen shows nothing (SwiftUI may not even draw it).
            if window and window[1] - y < 6: continue
            items.append(("text", x, y, w, h, ""))
            continue
        if name.startswith("L:"):
            # iOS 26 and later: SwiftUI's own layers, one per thing drawn (HierarchyDump walks them).
            tokens = line.split(" ")
            if "hidden" in tokens: continue
            if name == "L:ImageLayer":
                items.append(("image", x, y, w, h, ""))
                continue
            fill = FILL.search(line)
            if fill:
                if not fill.group(1).endswith(",0"): items.append(("shape", x, y, w, h, ""))
                continue
        if "backdrop" in line.split(" "):
            # A material: UIKit's blur view or SwiftUI's `Material`, whichever view carries the backdrop layer.
            items.append(("material", x, y, w, h, ""))
            continue
        bg = BG.search(line)
        if not bg:
            # A symbol drawn as a shape (most SF Symbols; a few are drawn as text) has no fill of its own.
            if name == "_UIShapeHitTestingView" and "hidden" not in line.split(" "):
                items.append(("shape", x, y, w, h, ""))
            continue
        if "hidden" in line.split(" "): continue
        # The list's own background covers the window on both sides; the hosting view's fill is the window's.
        if window and w >= window[0] and h >= window[1]:
            if "_UIHostingView" in name: continue
            items.append(("background", 0, 0, 0, 0, bg.group(1)))
            continue
        # A fully transparent fill draws nothing (a clear list background, above, still says the window shows).
        if bg.group(1).endswith(",0"): continue
        items.append(("rect", x, y, w, h, bg.group(1)))
    return items


def visible(items, other):
    """Drops what cannot be seen: a clear list background (the window's colour shows, on both sides) and fills of
    the list's own colour drawn over it (a plain row on the plain background)."""
    backgrounds = {i[5] for i in items if i[0] == "background"}
    clear = "0,0,0,0" in backgrounds or "0,0,0,0" in {i[5] for i in other if i[0] == "background"}
    fills = backgrounds | ({"255,255,255,1", "0,0,0,1"} if clear else set())
    kept = []
    for index, item in enumerate(items):
        if item[0] == "background" and clear: continue
        if item[0] == "rect" and item[5] in fills: continue
        # A fill under a later opaque fill of the same frame (a row's background under its highlight).
        if item[0] == "rect" and any(
            o[0] == "rect" and o[1:5] == item[1:5] and o[5].endswith(",1") for o in items[index + 1:]
        ): continue
        kept.append(item)
    return kept


def window_height(path):
    with open(path) as dump:
        m = re.match(r"window \(\S+ ([\d.]+)x([\d.]+)\)", dump.readline())
    return float(m.group(2)) if m else None


def match(a, b, tol):
    left, rest = [], list(b)
    for item in a:
        found = None
        for other in rest:
            if item[0] == other[0] and item[5] == other[5] and all(abs(item[i] - other[i]) <= tol for i in range(1, 5)):
                found = other
                break
        if found is None: left.append(item)
        else: rest.remove(found)
    return left, rest


def show(item):
    kind, x, y, w, h, color = item
    return f"{kind:10} ({x:g},{y:g} {w:g}x{h:g}) {color}"


native, ztron = primitives(sys.argv[1]), primitives(sys.argv[2])
native, ztron = visible(native, ztron), visible(ztron, native)
tol = float(sys.argv[3]) if len(sys.argv) > 3 else 0.34
only_native, only_ztron = match(native, ztron, tol)
# A collection view keeps cells below the bottom edge at the place and height it estimated for them, sometimes over
# the cell that is really there; what shows of them is in the pixels, which report.py compares.
height = window_height(sys.argv[1])
if height is not None:
    only_native = [item for item in only_native if item[2] + item[4] <= height + tol]
print(f"native {len(native)} primitives, ztron {len(ztron)}; unmatched: native {len(only_native)}, ztron {len(only_ztron)}")
for item in sorted(only_native, key=lambda i: (i[2], i[1])): print("  native only:", show(item))
for item in sorted(only_ztron, key=lambda i: (i[2], i[1])): print("  ztron only: ", show(item))
sys.exit(1 if only_native or only_ztron else 0)
