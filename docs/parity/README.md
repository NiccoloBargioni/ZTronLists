# How `ZTronList` is measured against `List`

Nothing in `Sources/ZTronLists/List/Model/ZTronListMetrics.swift` is a guess: every number was read from a native
`List` and then checked by comparing pixels. This note says how, and records the rules that were found.

## Instruments

The demo app (`Demo/`) renders the same content with SwiftUI's `List` (`-ZTEngine native`) and with `ZTronList`
(`-ZTEngine ztron`); `NativeHarness.swift` and `ZTronHarness.swift` are written statement for statement alike.

| Tool | What it does |
| --- | --- |
| `Scripts/parity/tour.sh <udid> <label> [args]` | One launch (`-ZTTour 1`) that walks every engine × style × content × appearance × orientation and writes, for each, a dump of UIKit's live view hierarchy and a PNG of the window, to `docs/parity/tours/<label>/<orientation>-<scheme>/`. |
| `Scripts/parity/report.py <tour dir> [--sheets]` | For every native/ztron pair: the primitives (text boxes, coloured rectangles) that do not match within one pixel, and the share of pixels that differ by more than 8 of 255 on any channel. A pair is *clean* with no unmatched primitive and under 0.01 % of differing pixels. |
| `Scripts/parity/compare.py <native.txt> <ztron.txt>` | The unmatched primitives of one pair. A material (UIKit's blur view, SwiftUI's `Material`) is a primitive too: the dump marks the view that owns a backdrop layer. |
| `Scripts/parity/dump.sh`, `capture.sh`, `sweep.sh` | One scenario per launch (slower; `simctl io screenshot` takes most of a minute on a loaded machine, which is why the tour snapshots in-process). |

A third engine, `-ZTEngine lab -ZTLab <kind>` (`RoundingLab.swift`), holds the experiments that are neither list:
rows built by hand in plain SwiftUI, each wrapped in one candidate modifier or laid out with one candidate
arithmetic, to find out what a native row does that a stack of views does not ("Pixel rounding", "Identifiers").

Tour arguments: `-ZTTourStyles "plain inset"`, `-ZTTourContents "basic edge"`, `-ZTTourSchemes light`,
`-ZTTourOrientations portrait`, `-ZTTourEngines native`, `-ZTTourSettle 1.2`; any scenario argument applies to the
whole tour (`-ZTWidth 300` frames the list, `-ZTScrollTo 17` jumps to a row before the snapshot, `-ZTLazy 0` loads
every row at once). `-ZTScrollBy 446` scrolls the list of either engine that many points from its top before each
snapshot, through the scroll view itself, so both are compared at exactly the same offset; past the end both stop at
their own end, and a difference in content height then shows as a shift of everything above it.

Two limits of the instruments, both deliberate:

- the pixel threshold was 24 until iOS 26, whose separators are 23 levels from a white row and so could not be
  seen; at 8 the iOS 17.5 tours are still clean on both devices. Below it lie the anti-aliased edges of rounded
  corners, drawn by the system for a native cell and by SwiftUI's path for this one (3 to 9 levels);
- a native list keeps cells it has not sized yet below the bottom edge, at an estimated place and height,
  sometimes over the cell that is really there. A native-only primitive that reaches below the window is not
  counted; the visible part of whatever is there is in the pixel comparison.

Raw data (`docs/parity/tours`, `dumps`, `captures`) is gitignored; rerun the tour to regenerate it.

Simulators are named `ztron-lists-<runtime>-<device>`. Check the text size before measuring: `xcrun simctl spawn
<udid> defaults read com.apple.UIKit UIPreferredContentSizeCategoryName` must be absent or `UICTContentSizeCategoryL`.

## Rules found (iOS 17.5 unless noted)

### Horizontal unit: 16 or 20 pt

Every horizontal metric (row margin, content inset, header and footer inset) is one *unit*.

| Device (screen, scale) | Portrait | Landscape |
| --- | --- | --- |
| iPhone SE 3 (375, 2x) | 16 | 16 |
| iPhone 13 mini (375, 3x) | 16 | 16 |
| iPhone 15 (393, 3x) | 20 | 20 |
| iPhone 11 (414, 2x) | 20 | 20 |
| iPhone 15 Pro Max (430, 3x) | 20 | 20 |
| iPad 10th generation (820, 2x) | 16 | 16 |

So the unit follows the device's screen, not the window, the size class or the scale (the 13 mini is 812 pt wide in
landscape and stays at 16; the 15 Pro Max is regular-width in landscape and stays at 20). On a 20 pt device a list
framed narrower falls back: 360 pt wide → 16, 361 pt → 20 (framed with `-ZTWidth`). SwiftUI does not expose the
screen class, hence `ZTronListSystemDevice` in the package's one UIKit file. Not measured: 390 pt phones (assumed
20, as "wider than 375"), iPad multitasking widths.

### Row sizing

A list does not pad its rows. With `H` the minimum row height (44), `t`/`b` the row's vertical insets (11/11 by
default) and `h` the content's ideal height at the row's content width:

- `h ≤ H − 8` (the content *fits*): the row is `max(H, t + b)` tall; the content is offered `H − 8` of height (a
  bare `Color` becomes 36 pt tall) and centred at `(t + (H − b)) / 2` from the row's top. Vertical insets therefore
  only shift such content: `Text` with insets 30/0 stays in a 44 pt row, 15 pt lower; a `Toggle` (31 pt) keeps a 44 pt
  row where padding would give 53.
- otherwise the row is `max(H, h + t + b)` tall and the content sits between the insets (two lines of body text
  with zero insets: a 44 pt row, not 42.33).

A row that grows is rounded up to a whole pixel the way a hosting view rounds its size,
`(height / pixel).rounded(.up) * pixel`, and its padded content is centred in it:

- a box above a line of text (`VStack { Color; Text }`, 56.767 pt at 3x, 57.101 pt at 2x: the stack's spacing is
  no whole number of pixels) gives a row of 79 pt at 3x and 79.5 pt at 2x, the box still on the pixel of the top
  inset and the text one pixel lower than "content on the top inset" would put it;
- `pixel` is `1 / scale` in floating point, a little under a third at 3x. Dividing a height that is already a whole
  number of pixels by it can give a hair over that number, and the row is then **one pixel taller than its content
  and insets**: 112, 115 and 121 px of content (an `Image` in the large title font is 121) make rows of 179, 182
  and 188 px, where 110, 111 and 113 px make 176, 177 and 179. Every third height does it at 3x; none at 2x, where
  the pixel is exactly a half. `-ZTContent tall` holds the six cases, `-ZTEngine lab -ZTLab sizes` logs the heights
  SwiftUI reports for the contents involved.

One thing does not follow: SwiftUI's scroll view rounds the height of its content up to a whole point (1113.33 pt of
rows are 1114 pt of content), a collection view does not. Scrolled to its very end, a `ZTronList` whose content is
not a whole number of points tall therefore rests up to 2/3 pt further than the native list. Everything else on
screen is where the native list has it for the same offset.

Horizontal insets are always honoured. In the styles whose rows run edge to edge the horizontal safe area is added
to them, custom insets included (`listRowInsets(EdgeInsets())` in landscape puts the text at the safe area's edge).
The exact threshold was probed only at 31, 36 (a `Color`), 40.67 and above; 8 pt is the value that fits all of them.

### Pixel rounding

Half of the rows of an ordinary list hold something whose top falls exactly between two pixels: one line of body
text in a 44 pt row starts 35.5 px down at 3x and 23.5 px down at 2x. Which pixel it takes is not a matter of
taste, it is a matter of arithmetic, and it took four scenarios to find the arithmetic (`ties`: a box of every odd
number of pixels from 61 to 93 at 3x, 41 to 73 at 2x; `nested`: the same beside a box shorter by 1 or 5 px; `tall`:
boxes too tall for the row; `manual` and `symbols`: twenty SF Symbols with their names, as hand-built
`HStack(alignment: .firstTextBaseline)` rows and as `Label` rows).

1. **The function.** SwiftUI snaps each edge of each drawn view on its own with `floor((x + p / 2) / p)`, `p` being
   one pixel in points, all in `Double`. An exact half goes down the screen. At 3x, `p` is the `Double` nearest to
   1/3 and so are the positions, so "exact halves" are a hair above or below, and a box whose height is not a whole
   number of points can gain or lose a pixel of height (a 67 px box is drawn 66 px tall, a 71 px box 72).
2. **The origin.** `x` is counted from the nearest enclosing origin. Each native row is a hosting view of its own
   (`CellHostingView`, frame = the cell), so the origin is the row's top. In one SwiftUI hierarchy the origin is the
   list's, the same position is `row origin + x`, and the sum's rounding error decides the halves differently from
   row to row. A geometry effect starts a new origin even when it changes nothing: `transformEffect(.identity)`,
   `scaleEffect(1)`, `rotationEffect(.zero)`, `projectionEffect`, a nested `ScrollView` and `geometryGroup()` do;
   `offset`, `clipped`, `compositingGroup`, `coordinateSpace` and `GeometryReader` do not (measured with the demo's
   `-ZTEngine lab -ZTLab <kind>`). `ZTronListRow` puts `transformEffect(.identity)` around each row's content.
3. **The operations.** With the right function and origin, 15 of the 17 boxes land where the native ones do; the
   two that do not are the two whose padded height fits in the row. A native row computes the top of its content in
   one of three ways, and `ZTronListRowSizing.contentTop` repeats them operation for operation:
   - the content and its insets fit in the minimum height: the insets are added to the content, the padded content
     is centred in the minimum height, and the top inset is added back, `(44 / 2 - (h + 22) / 2) + 11`;
   - they do not, but the content alone fits (`h` ≤ minimum − 8): the content is centred between the insets,
     `(11 + 33) / 2 - h / 2`;
   - the row grew: the content sits on the top inset.
   The unit tests replay both measured tables (3x and 2x) through the same function and arithmetic.
4. **Labels.** With all of the above, hand-built icon-and-title rows match the native hand-built rows in every
   case, and still differ from native `Label` rows in the same 13 of 40: wherever the title's top is an exact half
   and the icon reaches at least as low as the title, the `Label`'s title takes the pixel above. A native list
   `Label` behaves as if its title sat a hair higher, relative to the icon, than first-baseline alignment says.
   `ZTronListLabelStyle` lifts the title's baseline guide by `ZTronListRowSizing.labelTitleLift` (1/1024 pt), and
   the row model keeps a tolerance (1/128 pt) so that the hair never changes a row's height or whether it fits.

What this buys: on iOS 17.5 every row of the five scenarios is pixel-identical on iPhone 15 (3x) and iPad 10th
generation (2x). What it does not: iOS 15 has no `Layout` and takes the plain-padding path, where halves round
from the list's origin; and the arithmetic was measured with the default 11 pt insets, 44 pt minimum and custom
insets of whole points, so a row with fractional insets may still round a half the other way.

### Identifiers

Two `ForEach` over the same identifiers in one `LazyVStack` (two sections that each count their rows from 0) show
only the first block: the rows of the second keep their space and stay blank, whatever an outer `ForEach` or an
`id` on the whole block adds. An eager `VStack` shows both, and so does a native `List`. What decides is the
innermost explicit identifier of each row. `ZTronForEach` therefore gives each element a second identifier, its
`ZTronListScope` (the path of sequence steps and enclosing element identifiers that leads to it, unique in the
list), and keeps the caller's own identifier on the `ForEach`: measured, both blocks are drawn and
`ScrollViewProxy.scrollTo(_:)` still reaches a row that was never built, by the caller's identifier
(`-ZTEngine lab -ZTLab twofor…`, `-ZTContent nested`, `-ZTContent pinned`).

### Separators

- 1 px tall, `UIColor.separator`, belong to the row above. They run between SwiftUI's own
  `listRowSeparatorLeading` / `Trailing` guides when the content sets them (`Text` sets the leading one, `Label`
  moves it to its title) and otherwise from the style's inset, even in a row with insets of its own, to the row's
  trailing edge (under the safe area in landscape).
- inset grouped, sidebar: none under a section's last row, none above the first.
- grouped: full-width above a section's first row and under its last one, except under a last row that moved the
  leading guide itself (a `Label` row keeps its inset).
- plain, inset: under every row; above a section's first row only after a header, starting one unit from the list's
  edge whatever the row holds and whatever the safe area.

### Headers, footers, spacing

| | inset grouped / sidebar / grouped | plain | inset |
| --- | --- | --- | --- |
| Header text | footnote, uppercased, secondary | subheadline semibold, secondary | as plain |
| Header insets (top/bottom) | 17 / 6 | 4 / 4, plus 22 pt above that scrolls away; stays in view (below) | as plain |
| Footer text | footnote with tight leading, secondary | a row: body, primary, 44 pt minimum, separator | subheadline semibold, secondary |
| Footer insets | 6 / 12 | the row's | 4 / 4; stays in view (below) |
| Without header / footer | 17.5 pt each (35 above the first section, 20 under the last), on the pixel grid | 0 | 0 |

### Headers and footers that stay in view (plain, inset)

Measured by scrolling both engines to the same offset (`-ZTContent pinned -ZTScrollBy n`, four sections of twelve
rows with header and footer) and reading where each header and footer is. Viewport: the scroll view inside the
safe area (window y 59…818 on iPhone 15 in portrait).

- The header in view is the last one whose own place is above the top. It stays at the top **unmoved** until the
  next header reaches the top and replaces it: the footer and the 22 pt above the next header pass under it, and no
  header ever pushes another one out (scrolled by 636 pt the first header is still at y 63 with the second at
  y 69, drawn over it; by 643 pt the first is gone).
- The inset style keeps a footer in view the same way: the first one whose own place ends below the bottom. It
  stays at the bottom until its own place comes up to it, and the next footer takes the bottom at that very moment,
  while its own header is still 22 pt below (scrolled by 444 pt the second footer floats; by 446 pt it scrolls
  with the rows and the third floats). A plain footer is a row and scrolls with the rows.
- Held away from its own place, a header or footer is drawn on `UIBlurEffect.Style.systemChromeMaterial`
  (SwiftUI's `.bar`); at its own place it has no background. A header exactly at the top (scrolled by the 22 pt
  above the first header) is at its own place.
- Headers and footers are drawn over the rows, and a later one over an earlier one whether it floats or not: the
  footer of a section and the next header pass *over* that section's floating header (scrolled by 576 and 641 pt
  the two texts overlap), a floating footer covers the footer that came to rest before it.

`ZTronList` (`ZTronListFloating`, `ZTronListSectionChrome`): every header and footer of these styles is drawn from
a zero-height anchor in the stack's header or footer slot, and only leaves room for itself among the rows.

- Lazy list: the anchors are the pinned views of the `LazyVStack`. The stack holds a header's anchor at the top
  while the section's content crosses it and a footer's anchor at the bottom from the moment the content comes in
  (measured: `top = max(own place, min(viewport top, content end))`, mirrored for a footer; a header of 26 pt was
  pushed out by the end of its rows, which is why the anchors have no height). The 22 pt above a header close the
  content of the section *before* it, so that section's header holds until the next one is at the top. What an
  anchor cannot tell from its own position (held exactly at the top or already past it) its place among the rows
  says through a preference.
- List that loads everything at once: a plain `VStack` holds nothing, so the anchors scroll with the list, draw
  their header or footer back at the edge, and learn from two markers when the section's end has reached the top
  and its start the bottom. The anchors are lifted over the rows with `zIndex`.

Known differences, all in the lazy list:

- at the exact offset where one header or footer hands over to the next (the next header's own place exactly at the
  top, a footer's own place exactly at the bottom), a native list draws the pair without the material; `ZTronList`
  draws the material under the one that is leaving;
- a floating footer needs its section to be in the stack, and the stack builds a section when its header comes in,
  22 pt after the footer before it came to rest. Under a bottom safe area of at least 22 pt (the home indicator in
  portrait, a tab bar) the header is already under it and nothing shows; with less (landscape: 21 pt, iPad: 20 pt,
  a device with a home button: 0) the footer appears up to that many points of scrolling late;
- what follows a header-less section in these styles was not measured.

Compared at 0, 22, 40, 232, 240, 250, 300, 444, 446, 560, 576, 641, 643 and 660 pt (lazy) and at 0, 40, 240, 446,
576, 641 and 660 pt (everything at once), plain and inset, portrait and landscape, light: every pair clean.

### Labels and buttons

- `Label`: icon at the large symbol scale, tinted, centred in a 28 pt column; 16 pt to the title; first text
  baselines aligned (to within a hair: "Pixel rounding", point 4).
- `Button`: grouped styles tint the label; plain and inset leave it primary; all three draw a destructive one red
  and a disabled one in the primary colour at 25 % (grouped) or 12.5 % (plain, inset). The sidebar style leaves the
  label alone whatever the role or state. The whole row answers the touch.
- A pressed row is filled with `UIColor.systemGray4` (measured by putting UIKit's cell in its highlighted state).

### Touches

Given to both lists by the UI tests (`Demo/ZTronListsDemoUITests`), which must leave them in the same state:

| Touch | Native list |
| --- | --- |
| On a button row, on the label or anywhere else in the row | runs the button |
| On a row without a button | nothing |
| On a text beside a button, same row | runs the button |
| On a row with two buttons, on either label or between them | runs both |
| On a switch | flips it |
| On a switch that shares its row with a button | flips it, does not run the button |
| On that row's empty middle | runs the button |

The element counts UI tests see (buttons, texts, switches) are the same in both lists, and the system's
accessibility audit (missing descriptions, undetected elements, small touch areas) finds nothing in either.

**Known difference, iOS 17 and 18**: the last line. In a row that holds a switch and a button, the button runs
when its label is touched, not when the rest of the row is, and the row is not highlighted (`docs/DECISIONS.md`
D-18: before iOS 26 a SwiftUI button behind a `UISwitch`, in a scroll view, takes the switch's touches, so such a
row gets no button behind it).

### Landscape and the safe area

The list runs under the horizontal safe area. Inset grouped and sidebar inset their rows from it (unit + safe
area); the other styles run their row backgrounds, pinned headers and separators to the screen's edges and keep
only content clear of it. A custom `listRowBackground` stays inside the safe area.

## iOS 18 (measured on 18.6, iPhone 15)

iOS 18 is iOS 17 with four differences, all in `ZTronListGeneration.classic18`:

- a `Label`'s title sits where a bare `Text` would, whatever the icon (iOS 17 aligns first text baselines, so a
  tall symbol moves the title); the icon is centred on it. Not in the sidebar style, which keeps iOS 17's
  alignment (a three-line title there has its icon beside the first line, and the row is 112 pt, not 108.33);
- the separator above the first row of a plain or inset section starts and ends where the row's other separators
  do (at the title of a `Label` row, for instance) instead of at the list's inset;
- a disabled button is the primary colour at 25 % in the plain and inset styles too (12.5 % on iOS 17);
- the sidebar style draws a destructive button red and a disabled one at 25 % (iOS 17 leaves both as they are).

**Known difference**: a centred icon whose place falls exactly between two pixels. Of the twenty symbols of the
`symbols` content seven are such ties in a 44 pt row; six land on the same pixel in both lists and one, `plus`
(17.67 pt tall), is one pixel lower in `ZTronList` (13.33 pt into the row, natively 13). Asking the icon to sit a
hair higher (tried: 1/1024 pt) fixes `plus` and moves other symbols instead, so nothing is asked: as with the half pixels of iOS 26, the
last bit of a sum this package does not see decides.

## iOS 26 (measured on 26.5: iPhone 15, iPhone 15 Pro Max, iPad 10th generation)

A different table (`ZTronListMetrics.applyGlass`), read the same way. On iOS 26 SwiftUI draws text, shapes and
fills in bare layers rather than views, so the dump walks layers too (`L:<class>` lines).

| What | iOS 17 | iOS 26 |
| --- | --- | --- |
| Horizontal unit | by device: 20 on the larger phones, 16 on the others and on iPad | by the list: 20 when it is wider than 402 pt and has no horizontal safe area under it, else 16 (below) |
| Minimum row height, vertical insets | 44, 11 + 11 | 52, 15 + 15 |
| Separator | one pixel, to the trailing edge | 1 pt, `(60,60,67,0.12)`, stops 16 pt short of the trailing edge (plus the safe area for edge-to-edge rows) |
| Header | uppercase footnote (grouped), semibold subheadline (plain) | semibold body, secondary colour, as written, 10 + 10, in every style |
| Footer | footnote; plain: a row | footnote 8 + 6; plain: a row (body, 15 + 15, with separator) |
| Inset grouped corner | 10 pt | 26 pt continuous, on a shape as tall as the row |
| Section spacing | 17.5 rounded to the pixel | 17.5 as it is |
| `Label` | 28 pt icon column, baselines aligned | 24 pt column, icon centred on the title and taking no height |
| System blue | `(0,122,255)` | `(0,136,255)` |

### Rows grow without slack

`steps` scenario, boxes of 20 to 40 pt: 20, 21 and 22 pt keep the row at 52; 23 → 53, 24 → 54, and so on. The row
is `max(52, content + 30)`: the 8 pt of iOS 17 ("Row sizing") are gone (`rowFitSlack == nil`).

### Plain and inset

The plain list's background is clear (the inset one's is the system background), rows are white. A header has
22 pt above it and no separator below; the last row of a section is separated, except, in the inset style, before
a footer.

### Grouped

A full-width separator above the first cell and below the last one; the others are inset 16 pt on both sides. The
closing separator of a row that moves its leading end (a `Label`) starts there and still reaches the trailing edge.

### Corners

The cells are not rounded through `cornerRadius` (the dump shows none) but each cell is still its own shape: the
first row of a section has the outline of a 26 pt continuous rounded rectangle *of the row's own size* in its top
half. A continuous corner needs about 1.5 radii of edge; a 52 pt row leaves it one, so the corner is drawn tighter
along the side than the same radius on a taller shape. `ZTronListRowShape` cuts the rounded half out of the row's
own rounded rectangle; a single-row section is that rectangle whole.

**Known difference**: along the row's long edge the system's corner starts where an unclamped 26 pt continuous
corner would (about 39.7 pt in: 117.7 pixels measured at 3x), and only along the short side is it tightened to
the row. SwiftUI's rounded rectangle tightens both ends of the curve alike, so its corner starts 5 pixels later
on the first pixel row, 1.6 on the second, and under a pixel from the third on. On a white row over the grouped
background that is 3 to 9 levels of 255; on a strongly coloured row (`custom`: a red one) it reaches 62 levels on
about 300 pixels, 0.010 to 0.014 % of the screen, just over the report's limit.

### Horizontal unit on iOS 26

The first table for iOS 26 said "16 pt" from the iPhone 15 alone; on the iPad every pair then differed by 4 pt.
Measured on 26.5, native list, inset grouped (cell's x, then the text's):

| Device, list | Unit |
| --- | --- |
| iPhone 15, portrait (393) | 16 |
| iPhone 15, landscape (852, safe area 59 + 59) | 16: cell at 75, text at 91 |
| iPhone 15 Pro Max, portrait (430) | 20 |
| iPhone 15 Pro Max, landscape (932, safe area 59 + 59) | 16: cell at 75, text at 91 |
| iPhone 15 Pro Max, either orientation, list framed to 402 | 16 |
| iPhone 15 Pro Max, either orientation, list framed to 403, 500, 760 (clear of the safe area) | 20 |
| iPad 10th generation, portrait (820) and landscape (1180) | 20 |
| iPad, list framed to 300, 360, 361, 393, 400, 401, 402 | 16 |
| iPad, list framed to 403, 404, 405, 410, 413, 414, 430, 460, 500, 700 | 20 |

So the device no longer counts (on iOS 17 the iPad has 16 and the iPhone 15 has 20): the unit is 20 in a list wider
than 402 pt, unless the list runs under a horizontal safe area, where its content stays 16 pt inside it. Not
measured: a safe area on one side only (an iPad's list beside a floating sidebar), which the model treats like
one on both.

### Separators and the safe area

In landscape the separator of a row that does not say where it starts (a `Color`, an `Image`) begins 16 pt inside
the safe area (x = 75 on an iPhone 15), not 16 pt from the screen's edge as on iOS 17
(`separatorStartsInsideSafeArea`).

### Half pixels

17.5 pt is 52.5 pixels at 3x, so everything after a footerless section, up to the next one, lands halfway between
two pixels. A native list rounds each cell's origin on its own and keeps its height: of the 26 positions measured
(`sections`, `labels`, `buttons`, `custom`, `insets`, `edge`), 21 went to the pixel below (further down the
screen) and 5 to the pixel above, the same position (1267.5) one way in `edge` and the other in `labels`. No arithmetic tried on the cells' heights
reproduces the five (sequential sums in points or in pixels, per section or per list, heights as `n/3`, `n·⅓`,
content + insets or single precision; half up, half down, half even): they are an accident of sums this package
does not see. `ZTronList` always takes the pixel below, and makes sure of it by drawing the whole list 1/1024 pt
further down (`halfPixelNudge`), because SwiftUI's own snapping of an exact half also went either way.

**Known difference**: where native took the pixel above, that cell is one pixel off (a third of a point at 3x;
there are no halves at 2x, where 17.5 pt is 35 pixels).

### Buttons and icons

Grouped and inset grouped tint a button's label; plain, inset and, unlike iOS 17, sidebar leave it primary. A
destructive one is red, a disabled one is the primary colour at 25 % in every style. In the sidebar style a
`Label`'s icon is drawn in the text's colour, not the tint.

### Controls

A native list does not size its rows from what the system's controls report elsewhere. Logged with a layout that
records every proposal (`-ZTEngine lab -ZTLab controls`): the list asks for the ideal size, then proposes 22 pt
(52 − 30), and inside it the controls answer differently than in a stack.

| Row content | In a stack | In a native list | Native row |
| --- | --- | --- | --- |
| `Toggle("…")` | 28 | 20.33 (its label) | 52 |
| `Stepper("…")` | 32 | 20.33 | 52 |
| `Slider` | 31 | 22 | 52 |
| `Picker` (menu) | 34.33, no label | 20.33, with its label | 52 |
| `TextField` | 22 | 22 | 52 |
| `DatePicker` | 34.33 | 34.33 | 64.67 |
| `HStack { Text; Toggle().labelsHidden() }` | 28 | 28 | 58 |
| `LabeledContent("…") { Color.frame(height: 28) }` | 28 | 28 | 58 |

The list tells its controls through something private. What is public: `Toggle` and `Stepper` lay themselves out
through the environment's `LabeledContentStyle` (set one that gives the content no height and both answer 20.33
in a plain stack). So from iOS 26 a row sets `ZTronListLabeledContentStyle`, which hands the system's own style
the same label and the same content, reporting no height while the content is at most 32 pt tall (a stepper).
`Toggle` and `Stepper` rows then match, through any wrapper view.

**Known differences**:

- `Slider`: the row is 61 pt (31 + 30) where the native one is 52;
- `Picker`: outside a list the menu style draws no label, so the row shows the menu alone, and is 64.33 pt. The
  missing label is on every release (iOS 17.5 and 18.6: the row has the native height, without its title, and in
  landscape its separator starts at the list's inset instead of at the title). The demo's `picker` content
  compares the native row with the picker, its label hidden, in a `LabeledContent` of the same title: on 18.6
  every box matches and the value differs (accent colour instead of grey, 12 pt further from the trailing edge);
  on 26.5 the row is 64.67 pt against 52;
- `LabeledContent` whose content is between a line of text and 32 pt tall keeps the row at 52 pt where the native
  one grows (the style cannot tell a switch from other content of its height);
- a `Toggle` in a row with zero vertical insets sits 1.67 pt lower in a native list.

### Headers and footers that stay in view

The inset style still floats a footer at the bottom, but over the system's scroll edge effect (a soft blur that
fades the content under it, `ScrollEdgeEffectView` in the dump) instead of a material bar.

**Known difference**: `ZTronList` draws the bar of iOS 17 there.

## iOS 27 (measured on 27.0: iPhone 15, iPad 10th generation)

iOS 27 is iOS 26 with one difference found (`ZTronListGeneration.glass27`): the sidebar style tints the icon of a
`Label` again, in the same colour as the other styles (iOS 26 draws it in the text's colour). With the iOS 26
table every pair that is clean on 26.5 was clean on 27.0 except the sidebar's `symbols`, `buttons` and `labels`
(8 pairs on the iPhone, 12 on the iPad, no box off, the icons' pixels); with the tint they are too. The known
differences of iOS 26 are all there.
