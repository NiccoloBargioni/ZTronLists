# ZTronLists

`ZTronList` is a pure-SwiftUI reproduction of SwiftUI's `List`, measured against the native list pixel by pixel. It
draws the rows, sections, separators and backgrounds itself, so it can do three things `List` cannot:

- **choose how rows are loaded**: lazily, as the native list does, or all at once;
- **publish its width and height**, and the size of its content, through bindings or preference keys;
- **give up its own scroll view**, to sit inside another scroll container at its full height.

iOS 15 is the deployment floor. Swift 6 language mode, iPhone and iPad, no dependencies.

> **Status: first version, not yet reviewed by the owner.** What was compared with the native list, on which
> devices and releases, and what was not, is in [Verification](#verification). The choices the request left open
> are in [docs/DECISIONS.md](docs/DECISIONS.md).

## Usage

```swift
import SwiftUI
import ZTronLists

struct Fruits: View {
    let fruits: [Fruit]                    // Identifiable
    @State private var size = CGSize.zero
    @State private var contentSize = CGSize.zero

    var body: some View {
        ZTronList {
            ZTronSection("Fruits") {
                ZTronForEach(fruits) { fruit in
                    Label(fruit.name, systemImage: "leaf")
                }
            }
            ZTronSection {
                Button("Add a fruit") { /* … */ }
                Button("Remove all", role: .destructive) { /* … */ }
            } footer: {
                Text("Fruits are kept on this device.")
            }
        }
        .ztronListStyle(.insetGrouped)
        .ztronListLazyLoading(true)
        .ztronListSize($size)
        .ztronListContentSize($contentSize)
    }
}
```

`ZTronList { … }` mirrors `List { … }`: every view statement is one row. Inside it use `ZTronSection` and
`ZTronForEach` where `List` takes `Section` and `ForEach` (SwiftUI's own are rejected at compile time with a message
that names the replacement: a list has to reach each row to decorate it, which `ForEach` only allows through
private API). `if`, `if`/`else` and `switch` work; `if #available` does not. `ZTronList(data) { … }`,
`ZTronList(data, id:) { … }` and `ZTronList(0..<n) { … }` are the shorthand forms.

Identifiers work as in `List`: unique within one `ZTronForEach`, free to repeat in another (two sections can both
count their rows from 0), and `ScrollViewReader`'s `scrollTo(_:)` takes them as they were given, including for a
row a lazy list has not built yet.

### Modifiers

Applied to the list or above it (environment-based):

| Modifier | Values | Effect |
| --- | --- | --- |
| `ztronListStyle` | `.automatic`, `.plain`, `.inset`, `.grouped`, `.insetGrouped`, `.sidebar` | The look, as `listStyle`. `.automatic` is inset grouped, as on iOS. |
| `ztronListLazyLoading` | `true` (default), `false` | Lazy or all-at-once loading: see below. |
| `ztronListScrollContainer` | `.automatic`, `.none` | `.none`: no scroll view of its own; the list is as tall as its rows. |
| `ztronListSize` | `Binding<CGSize>` | Keeps the binding equal to the list's own width and height. |
| `ztronListContentSize` | `Binding<CGSize>` | Keeps the binding equal to the width and height of all its rows, headers and footers. |
| `ztronListGeneration` | `nil`, `.classic` (iOS 15 to 17), `.classic18`, `.glass26`, `.glass27` | Draws another release's list on the current one. `nil`: the release it runs on. |
| `environment(\.ztronDefaultMinListRowHeight, _)` | `CGFloat?` | The minimum row height, as `defaultMinListRowHeight`. |

Applied to a row, with the semantics of their `List` namesakes:

| Modifier | `List` counterpart |
| --- | --- |
| `ztronListRowBackground(_:)` | `listRowBackground(_:)` |
| `ztronListRowInsets(_:)` | `listRowInsets(_:)` |
| `ztronListRowSeparator(_:edges:)` | `listRowSeparator(_:edges:)` |
| `ztronListRowSeparatorTint(_:edges:)` | `listRowSeparatorTint(_:edges:)` |
| `alignmentGuide(.listRowSeparatorLeading)` / `…Trailing` (iOS 16+) | the same: SwiftUI's own guides are honoured |
| `ztronListRowHighlighted(_:)` | none: highlights the row for a control of your own, as a pressed `Button` row is |

A `Label` in a row gets the list's icon column and a `Button` row its tint, role colour, disabled look, whole-row
touch area and pressed highlight, without any modifier.

### Lazy or all at once

```swift
ZTronList(items) { item in Row(item) }
    .ztronListLazyLoading(false)   // build all rows now
```

- `true`: rows live in a `LazyVStack`. SwiftUI builds a row when it comes near the visible area and only then; the
  content height is an estimate until every row has been seen.
- `false`: rows live in a `VStack`. Every row is built on the first layout and the content height is exact at
  once.

Either way the list looks the same, down to the headers of the plain and inset styles (and the inset style's
footers) that stay in view while their section scrolls.

How this compares with the native list's own strategy is under [Verification](#lazy-loading-against-list).

### Size

```swift
ZTronList { … }
    .ztronListSize($size)                  // the list's frame
    .ztronListContentSize($contentSize)    // everything it lays out
```

or, without bindings, from any ancestor:

```swift
.onPreferenceChange(ZTronListSizePreferenceKey.self) { size in … }
.onPreferenceChange(ZTronListContentSizePreferenceKey.self) { contentSize in … }
```

A list that should not scroll by itself, sized by its content:

```swift
ScrollView {
    Header()
    ZTronList { … }
        .ztronListScrollContainer(.none)
        .ztronListLazyLoading(false)
    Footer()
}
```

## Verification

Everything below was run for this version, on simulators (Xcode 27.0). Nothing was run on a device.

### How

- **Tours** (`Scripts/parity/tour.sh`): the demo shows the same content with `List` and with `ZTronList`, in every
  style, in light and dark, portrait and landscape, and writes for each a screenshot and a dump of what is on
  screen (every text's box, every coloured rectangle, every material). `Scripts/parity/report.py` pairs them: a
  pair is **clean** when every box matches within a third of a point and fewer than 0.01 % of the pixels differ by
  more than 8 levels of 255. Sixteen contents: plain rows, sections with headers and footers, a long list,
  headers and footers that stay in view, labels and symbols, buttons, controls, custom backgrounds, insets and
  separators, rows of every height.
- **UI tests** (`Scripts/test-ui.sh`, XCUITest): what a picture cannot show. The same touches are given to both
  lists and must leave them in the same state; the rows a lazy and an eager list build are counted; the sizes the
  list publishes are compared with what is on screen; the system's accessibility audit runs on both.
- **Unit tests** (`swift test`): the measured tables and rules (`Sources/ZTronLists/List/Model`), on the host.
- **This README's examples** are compiled with the demo (`Demo/ZTronListsDemo/ReadmeExamples.swift`).
- **Ban gate** (`Scripts/check-bans.sh`): no UIKit, type erasure, reflection or private API in the library, with
  the three audited exceptions of docs/DECISIONS.md D-3.

### Results

**Looks.** Clean pairs of 320 (16 contents × 5 styles × light and dark × portrait and landscape), same build:

| | iPhone 15 | iPad (10th generation) | iPhone 15 Pro Max |
| --- | --- | --- | --- |
| iOS 17.5 | 300 | 300 | not run |
| iOS 18.6 | 292 | 300 | not run |
| iOS 26.5 | 260 | 276 | 262 |
| iOS 27.0 | 260 | 276 | not run |

What the others are, by content (each is described under Known differences):

| | Not clean |
| --- | --- |
| iOS 17.5, both | `controls` 20: the `Picker` row has no title |
| iOS 18.6 | `controls` 20: the same. iPhone: `buttons` 8, the `plus` symbol one pixel lower (0.015 % of the pixels) |
| iOS 26.5 and 27.0, iPhone | `controls` 20 (`Slider` and `Picker` rows taller, everything below them shifted: up to 12 % of the pixels), `labels` 12 and `edge` 6 (cells one pixel off after a half-pixel tie), `insets` 10 (a `Toggle` in a row with zero insets), `custom` 8 (corner pixels of coloured rows, 0.010 to 0.014 %), `pinned` 4 and `sections` 2 (inset style, behind a footer that floats) |
| iOS 26.5 and 27.0, iPad | `controls` 20, `insets` 20, `pinned` 4: the same three. No half-pixel ties at 2x |

**Behaviour.** The 20 UI tests on the iPhone 15:

| | Passed | Expected failures (strict) | Failed |
| --- | --- | --- | --- |
| iOS 17.5 | 19 | 1 | 0 |
| iOS 18.6 | 19 | 1 | 0 |
| iOS 26.5 | 20 | 0 | 0 |
| iOS 27.0 | 20 | 0 | 0 |

The expected failure is the row that holds both a switch and a button (below). `swift test`: 90 tests pass.
`Scripts/check-bans.sh`: 0 violations.

### Known differences

Each is measured and described in [docs/parity/README.md](docs/parity/README.md).

Looks:

- **`Picker` rows** (every release): outside a native list the menu style draws no label, so the row shows the
  menu without its title. From iOS 26 the row is also taller (64.33 pt against 52). Putting the picker, its label
  hidden, in a `LabeledContent` with the same title gives the title and, on iOS 18.6, the native row's height and
  separators; the value is then in the accent colour instead of grey and ends 12 pt short of the native one's,
  and on iOS 26.5 the row is still taller (64.67 pt). (Measured with the demo's `picker` content.)
- **`Slider` rows, from iOS 26**: 61 pt tall against the native 52.
- **`LabeledContent` with content between one line of text and 32 pt tall, from iOS 26**: the row stays 52 pt where
  the native one grows.
- **A `Toggle` in a row with zero vertical insets, from iOS 26**: 1.67 pt higher than natively.
- **Half-pixel ties**: where a position falls exactly between two pixels at 3x, the native list's choice depends
  on the last bit of its own sums. From iOS 26: after a section without a footer, 5 of 26 measured cells are one pixel
  off. iOS 18: the `plus` symbol of a `Label` is one pixel lower. iOS 17: none found.
- **Rounded corners on a strongly coloured row, from iOS 26**: the first two pixel rows of the corner differ (about 300
  pixels on a red row).
- **Footers that stay in view, from iOS 26**: the inset style floats them over the system's scroll edge effect (a soft
  blur); `ZTronList` draws the material bar of iOS 17.
- **Headers and footers that stay in view, lazy list**: at the exact offset where one hands over to the next the
  native list drops the material for a moment; and with a bottom safe area under 22 pt a floating footer appears
  up to that many points of scrolling late.

Behaviour:

- **A switch and a button in one row, before iOS 26**: the button runs when its label is touched, not when the
  rest of the row is, and the row is not highlighted while pressed. (A SwiftUI button as large as the row, which
  is how the other rows answer everywhere, takes the touches of a switch in front of it on iOS 17 and 18.) The
  switch itself behaves as natively.
- **A short programmatic jump** (a screen and a half): the lazy list evaluates the bodies of the rows it passes
  over (9 of them on iOS 17.5, 12 on iOS 26.5, in the measurement below); the native list does not.
- **Under an accessibility client** (measured with a UI test; VoiceOver was not tried): SwiftUI's lazy stacks
  build rows beyond the screen for it (56 of 1000 on launch instead of 19). The native list builds 19 either way.

### Lazy loading against `List`

`Scripts/parity/lazy.sh`: 1000 rows, plain style, iPhone 15, each row logging when its initializer runs, when
its body is evaluated, when it appears and when it disappears. Different rows per column; no UI test attached.

| | | iOS 17.5 `List` | iOS 17.5 `ZTronList` | iOS 26.5 `List` | iOS 26.5 `ZTronList` |
| --- | --- | --- | --- | --- | --- |
| On launch | initializers | 20 | 19 | 17 | 16 |
| | bodies | 19 | 19 | 16 | 16 |
| | shown | 19 | 19 | 16 | 16 |
| Jump to row 30 | initializers | 50 | 49 | 47 | 46 |
| | bodies | 40 | 49 | 34 | 46 |
| | shown | 40 | 40 | 34 | 34 |
| | removed | 19 | 19 | 16 | 16 |
| Jump to row 500 | initializers | 520 | 519 | 517 | 516 |
| | bodies | 40 | 40 | 34 | 34 |
| | shown | 40 | 40 | 34 | 34 |
| | removed | 19 | 19 | 16 | 16 |

Both build the rows on screen and nothing beyond them, both run the initializer (not the body) of every row
above the one they jump to, and both drop the rows that leave. Two differences: the native list initializes one
row past the last one it shows, and on a jump of a screen and a half `ZTronList` evaluates the bodies of the rows
it passes over. An eager list (`ztronListLazyLoading(false)`) builds all 300 rows of the UI test at once.

### Not covered

`ZTronList` draws a list at rest and answers touches on button rows. It does not have: swipe actions, edit mode
(delete, move, selection), `refreshable`, `searchable`, `NavigationLink` rows with their chevron, collapsible
sidebar sections, `listSectionSpacing` and `listRowSpacing`, `badge`, context menus, `scrollContentBackground`.
iPad multitasking widths and Dynamic Type sizes other than the default were not compared.

### Not verified

- **iOS 15 and 16**: no simulator runtime was available. They use the iOS 17 table. iOS 15 also takes a simpler
  path for sizing rows (it has no `Layout`), which nothing ran.
- **A real device**: everything was run on simulators, at 2x (iPad) and 3x (iPhone 15).
- **VoiceOver, Switch Control, Full Keyboard Access**: the UI tests compare the elements an accessibility client
  finds and run the system's audit; nobody activated a row with VoiceOver.
- **Devices not in the table above**: on the iPhone SE 3, 13 mini, 11 and 15 Pro Max on iOS 17.5 only the native
  list's margins were measured, to find the rule that picks 16 or 20 pt; `ZTronList` was not compared with the
  native list on them, nor on any iPad but the 10th generation, nor in an iPad's Split View or Slide Over.
- **Scrolled positions**: the tours compare lists at rest at the top and at fixed offsets for headers and footers
  that stay in view; the animation of a scroll, the bounce and the scroll indicators are the system's own
  `ScrollView` and were not compared with the list's.

## Package layout

- `Sources/ZTronLists/List/API`: the public surface.
- `Sources/ZTronLists/List/Model`: the measured metrics and rules, plain values tested on the host (`swift test`).
- `Sources/ZTronLists/List/Rendering`: the SwiftUI views and layouts.
- `Demo/`: an app that shows the same content with `List` and with `ZTronList`, driven by launch arguments, with
  the instruments that dump and photograph both; its UI tests cover touch handling, loading and sizes.
- `Scripts/`: `test.sh` (ban gate and host tests), `build.sh`, `build-demo.sh`, `test-ui.sh`, `parity/` (tours,
  comparison, reports).
- `docs/`: [DECISIONS.md](docs/DECISIONS.md), [parity/README.md](docs/parity/README.md) (how the native list was
  measured and the rules found).
