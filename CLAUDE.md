# ZTronLists — pure-SwiftUI `List` look-alike (`ZTronList`), iOS 15+

## Non-negotiables (library = `Sources/ZTronLists`)
- Banned: UIKit (any `UI*` name), `ObservableObject` / `@StateObject` / `@ObservedObject` / `@EnvironmentObject`, Combine,
  `AnyObject` and classes, `AnyView` / `AnyShape` / `AnyTransition` / `AnyHashable`, `any P` existentials, reflection,
  private API (`_VariadicView` included), `unsafeFlags`. `Scripts/check-bans.sh` enforces this (fixtures first, then the
  scan); CI runs it. Three files are on its allow list, each for one reason (docs/DECISIONS.md D-3):
  `ZTronListSystemColor.swift` (UIKit: dynamic system colours, the device's screen class), `ZTronListRowTraits.swift`
  (`AnyView` for a row's custom background only) and `ZTronListScope.swift` (`AnyHashable` for the identifiers of the
  enclosing `ZTronForEach` elements). Do not add a fourth without a decision entry.
- State model: `@State`, `@Binding`, `@Environment`, `PreferenceKey`, `LayoutValueKey` only.
- Every file that imports SwiftUI starts with `#if os(iOS)` so `swift build` / `swift test` run on macOS; the measured
  tables and rules live in `List/Model` (Foundation / CoreGraphics only) and are unit-tested there.
- Swift 6 language mode, `ExistentialAny`, `MemberImportVisibility`, `InternalImportsByDefault`: `public import SwiftUI`
  only in files whose public API exposes SwiftUI types. Warnings are errors in CI, not in the manifest.
- Public API takes no options or configuration objects: behaviour is chosen with chained modifiers
  (`ztronListStyle`, `ztronListLazyLoading`, …), each backed by an environment value.
- No number enters `ZTronListMetrics` unmeasured: read it from the native list (dump), then confirm with a pixel
  comparison, then pin it in `MetricsTests`. Record the rule in `docs/parity/README.md`.
- Demo (`Demo/`) and tests may use anything (the demo's `HierarchyDump` uses UIKit on purpose to measure the native list).

## Commands
- Host: `Scripts/test.sh` (ban gate + `swift test`). iOS: `Scripts/build.sh`, `Scripts/build-demo.sh`,
  `Scripts/test-ui.sh [simulator name]`.
- Parity: `Scripts/parity/tour.sh <udid> <label> [tour args]` then `python3 Scripts/parity/report.py
  docs/parity/tours/<label>`; one pair: `python3 Scripts/parity/compare.py <native.txt> <ztron.txt>` (run from the
  package root). `python3 Scripts/parity/summary.py docs/parity/tours/<label>…` is the README's results table;
  `Scripts/parity/lazy.sh <udid>` compares the loading strategy. `docs/parity/README.md` explains the instruments
  and lists the rules found.
- Demo scenarios are launch arguments: `-ZTEngine native|ztron|lab -ZTStyle plain|inset|grouped|insetGrouped|sidebar
  -ZTContent basic|sections|long|pinned|labels|symbols|manual|ties|nested|tall|controls|buttons|custom|edge|insets|interactive|picker|probe|diag
  -ZTScheme light|dark
  -ZTLazy 0|1 -ZTEmbedded 1 -ZTRows N -ZTScrollTo i -ZTWidth W -ZTProbeBadge 1 -ZTDump 1 -ZTDumpDelay s -ZTTour 1`;
  a tour also takes `-ZTScrollBy points`.
- Simulators are named `ztron-lists-<runtime>-<device>`; boot at most two at a time and shut down the ones you booted.
  Never touch a simulator you did not create.

## Pitfalls met while matching pixels
- A list row is not padded content: see "Row sizing" in `docs/parity/README.md`. `ZTronListRowLayout` implements it.
- Native rows are separate hosting views, so positions halfway between two pixels round from each row's own origin.
  `ZTronListRow` gives every row that origin with `transformEffect(.identity)`: it looks like dead code and is not.
  `ZTronListRowSizing.contentTop` repeats the native row's floating-point operations in their order; `(a - b) / 2`
  and `a / 2 - b / 2` round differently in the last bit, and that bit picks the pixel. `RowSizingTests` replays the
  measured native tables: if one fails after a "simplification", the simplification is wrong.
- A `Label`'s title is lifted by `labelTitleLift` (1/1024 pt) and row heights are compared with `tolerance`
  (docs/DECISIONS.md D-10). Compare heights with the tolerance, never with `==` or a bare `<=`.
- A lazy stack draws one row per explicit identifier: `ZTronForEach` adds each element's `ZTronListScope` with
  `.id(_:)` and keeps the caller's identifier on the `ForEach` (D-11). Replacing either breaks rows with repeated
  identifiers or `scrollTo(_:)`; the UI tests cover both.
- A row that grows is rounded up with `(height / pixel).rounded(.up) * pixel`, where `pixel = 1 / scale` is not
  exactly a third at 3x: one height in three gains a pixel, as natively (D-13). Do not replace the quotient with
  `ceil(height * scale)` or a rounding to nearest.
- Plain and inset headers (and inset footers) are drawn from zero-height anchors in the stack's header and footer
  slots, and the 22 pt above a header belong to the section before it (D-12, `ZTronListFloating`). A header with a
  height in the slot is pushed out by the end of its rows, which a native list never does. Check any change with
  `-ZTContent pinned -ZTScrollBy n` at the offsets listed in the parity notes, lazy and `-ZTLazy 0`.
- One device is not a table. The iOS 26 margin was "16 pt" from the iPhone 15 and wrong on every iPad pair: it is
  20 pt in a list wider than 402 pt with no horizontal safe area under it (D-20). Tour an iPad and a wide phone
  before calling a generation measured; iOS 27 differed from iOS 26 in one flag only after it was toured.
- The default `Button` style changes the label's glyph spacing; rows use `ZTronListRowButtonStyle`.
- An idle highlight drawn at opacity 0 still shows up as a primitive in dumps; it is a conditional view.
- Dark-mode colours in a dump must be resolved with each view's own traits (`HierarchyDump.describe`).
- iPad honours a forced orientation only with `UIRequiresFullScreen` in the demo's Info.plist.
- zsh: `rm -rf dir/*` fails on an empty directory ("no matches found"); remove and recreate the directory.
- Never edit `Sources/` or `Demo/` while an `xcodebuild` started in the background may still be compiling: it picks
  up half an edit. Wait until its app or test runner is on the simulator.
- A button cannot be made to answer beyond its label's bounds (a larger `contentShape`, a larger view behind the
  label: both are cut back), and a `Button` around a row ruins the row's accessibility elements. A row with a
  button has a button of its own *behind* its content and its `Button`s only say what to run (D-18). Do not hide
  that button with `accessibilityHidden`: inside a lazy stack UI tests still find it; the empty
  `accessibilityRepresentation` is what removes it.
- Before iOS 26, in a scroll view, a SwiftUI button behind a `UISwitch` gets the switch's touches (iOS 17: both
  answer; iOS 18: the switch is dead). So a row that holds a `Toggle` gets no button behind it there
  (`ZTronListToggleStyle`), and its buttons answer on their labels only: a recorded known difference (D-18), not
  something to "fix" by putting the button back.
- `report.py` counts a pixel as different above 8 of 255: an iOS 26 separator is only 23 from a white row. Do not
  loosen it. `compare.py` leaves out native-only primitives that reach below the window (cells still at their
  estimated place); their visible part is in the pixels.
- From iOS 26 SwiftUI draws text, shapes and fills in bare layers: a dump without `L:` lines has lost them.
- iOS 26: `halfPixelNudge` looks like noise and is what makes half pixels fall the same way every time (D-16);
  `ZTronListRowShape.fitsRow` cuts corners from the row's own rounded rectangle on purpose (parity notes,
  "Corners"); a row's `LabeledContentStyle` is how a `Toggle` or `Stepper` row stays 52 pt (D-17).
- Simulator taps sent from outside the app (control tools) may not arrive on a loaded machine; touch checks belong
  in the UI tests. The UI tests print numbers with `Text(verbatim:)`: a localised "8.800" is not "8800".

## Layout of the source
- `List/API`: the public surface (`ZTronList`, `ZTronSection`, `ZTronForEach`, the builder, styles, row modifiers,
  size reporting, environment).
- `List/Model`: measured metrics per style and surroundings, the row sizing rule, the positional model that tells
  each row where it is in its section without enumerating rows.
- `List/Rendering`: the host (scroll view, lazy or eager stack), row container, row layout, separators, section
  chrome, label and button styles, system colours.
- `docs/DECISIONS.md`: choices the request left open, with the ones that need the owner's review marked.
- `docs/parity/`: measurement notes; `tours`, `dumps` and `captures` are gitignored raw data.
