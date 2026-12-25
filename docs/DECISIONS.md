# Decisions

Choices made while building `ZTronLists` that the request did not settle. Each records the context, the options,
what was chosen and what follows. **NEEDS-OWNER-REVIEW** marks the ones only the owner can confirm.

## D-1 · A package of its own, next to the other ZTron packages — NEEDS-OWNER-REVIEW

- Context: "Create ZTronLists. A package hosting a SwiftUI component", asked from a `ZTronAssetKit` session.
- Options: a target inside an existing package; a sibling package.
- Decision: a sibling package at `~/Documents/ZTronLists` with its own git repository, laid out like
  `ZTronTabView` (library, host-tested model, demo app, parity scripts, ban gate). Nothing in any other repository
  was touched.
- Consequences: no remote exists yet; nothing was pushed.

## D-2 · A reimplementation in SwiftUI, not a wrapper around `List` — NEEDS-OWNER-REVIEW

- Context: the component must choose between lazy and eager loading and publish its size. `List` can do neither:
  it is always lazy (a `UICollectionView`), and its content height is not observable.
- Options: wrap `List` and approximate; wrap `UICollectionView`; draw the list in SwiftUI.
- Decision: draw it in SwiftUI (`ScrollView` + `LazyVStack` or `VStack`) from metrics measured on the native list,
  as `ZTronTabView` does for the tab bar.
- Consequences: parity is something measured, per style, device and OS generation, not something inherited; the
  README's matrix says what was checked. Interactive `List` features have to be rebuilt one by one (see D-6).

## D-3 · Three audited exceptions to the family's bans — NEEDS-OWNER-REVIEW

`Scripts/check-bans.sh` enforces the same bans as `ZTronTabView` (UIKit, `ObservableObject`, Combine, classes,
`AnyView`, existentials, private API) with three files on its allow list:

- `ZTronListSystemColor.swift` uses UIKit for two things SwiftUI does not expose. (1) The system's dynamic colours:
  a native list is painted with `UIColor` semantic colours that also change with the elevation (a list in a sheet
  is lighter in dark mode) and the contrast setting; fixed RGB tables per appearance would be right full screen and
  wrong in a sheet. (2) The device's screen class: UIKit gives lists 20 pt margins on phones wider than 375 pt and
  16 pt elsewhere, by screen and not by window or size class (docs/parity/README.md), and nothing in SwiftUI's
  environment tells an iPhone 13 mini in landscape from an iPhone 15.
- `ZTronListRowTraits.swift` stores a row's custom background as `AnyView`: a preference value has one type and the
  background can be any view (SwiftUI's own `listRowBackground` does the same). Only that decoration is erased,
  never a row's content.
- `ZTronListScope.swift` stores the identifiers of the `ZTronForEach` elements around a row as `AnyHashable`. A lazy
  stack shows one row per identifier (measured on iOS 17.5 with two `ForEach` over the same identifiers in one
  `LazyVStack`: the second block keeps its space and stays blank, whatever identifier an outer `ForEach` or an
  `id` on the block adds), where a native `List` shows every row. Two sections that each number their rows from 0
  are too common to forbid, so every element is given an identifier that is unique in the list: its path, which
  contains identifiers of whatever types the caller chose. The caller's own identifier stays on the `ForEach`, so
  `ScrollViewProxy.scrollTo(_:)` keeps working (measured: it reaches a row that was never built). The path has to
  be exact, since two rows with equal paths would make one of them disappear, which rules out a hash of the
  identifiers; and it cannot be typed, since the type of a row's view would then depend on where the row sits.

The alternative that removes UIKit: fixed colour tables (losing elevation and contrast) and a
`ztronListMargins(.wide/.narrow)` modifier the app would have to set per device.

## D-4 · `ZTronForEach` and `ZTronSection` instead of `ForEach` and `Section` inside the list

- Context: a list must know, for each row, whether it is the first or the last of its section (rounded corners,
  separators) and what precedes and follows each section (spacing). SwiftUI's `List` learns that through
  `_VariadicView`, which is private API. Reading it back with preferences or layout would build every row and
  defeat lazy loading.
- Decision: a result builder (`ZTronListBuilder`) whose nodes carry that structure in their types, so positions
  are known without building rows. It needs its own `ZTronForEach` and `ZTronSection`; using SwiftUI's `ForEach` or
  `Section` directly inside a `ZTronList` is a compile-time error that names the replacement.
- Consequences: one view statement is one row (a `Group` of three views is one row, not three); `if #available`
  is not supported inside the builder.

## D-5 · What "lazy" means

- Context: "if true, we match the native lazy loading strategy, else we load all at once".
- Decision: lazy is SwiftUI's `LazyVStack` in a `ScrollView`; eager is a `VStack`. Measured against `List`
  (`Scripts/parity/lazy.sh`, 1000 rows): both build the 19 rows on screen on launch and 21 more after a jump to
  row 500, and both call the initializer of every row up to the target without evaluating its body. After a
  jump of a screen and a half the stack evaluates the 9 rows it passes over, the native list does not. The
  numbers are in the README.
- Consequences: the eager list's headers stay in view through D-12, not through the stack (a `VStack` pins
  nothing). What each list keeps of a row that has scrolled away (its state, its memory) was not measured.

## D-6 · Scope of the first version — NEEDS-OWNER-REVIEW

"Full UI parity" was taken as: the five list styles, sections with headers and footers, rows, separators, row
backgrounds and insets, labels and buttons in rows, on iPhone and iPad, portrait and landscape, light and dark.
Not built: swipe actions, edit mode (delete, move, selection), `refreshable`, `searchable`, `NavigationLink` rows
with their chevron, collapsible sidebar sections, `listSectionSpacing`, `listRowSpacing`, `badge`, context menus,
`scrollContentBackground`. The README lists them.

## D-7 · The size the list publishes

- Context: "Width and height of such component must be made available, either via a binding on the API of the
  view, or via preference keys/environment".
- Decision: both. `ztronListSize(_:)` and `ztronListContentSize(_:)` write bindings; the same values travel as
  `ZTronListSizePreferenceKey` and `ZTronListContentSizePreferenceKey`. The first is the list's own frame, the
  second the height of all its rows, headers and footers (what a host needs to size a list that does not scroll
  itself, `ztronListScrollContainer(.none)`).
- Consequences: in a lazy list the content height is SwiftUI's estimate until every row has been built; it is
  exact in an eager one.

## D-8 · Deployment floor iOS 15, verified from iOS 17

iOS 15 and 16 simulators are not installed on the machine this was built on. The package compiles for iOS 15;
iOS 15 falls back from the `Layout` protocol (iOS 16) to padding, and has no separator alignment guides. Neither
release was run. See "Not verified" in the README.

## D-9 · Pixel parity by repeating the native arithmetic, not by nudging

- Context: about half the rows of an ordinary list hold something whose top is exactly between two pixels. Which
  pixel it takes natively depends on the rounding function, on the origin positions are counted from, and on the
  floating-point operations that produced the position (docs/parity/README.md, "Pixel rounding").
- Options: (a) leave it: one pixel of difference in many rows, visible when flipping between the two lists;
  (b) nudge each row's content by a tiny amount in the direction the native row takes, from a model of which way
  each half goes (the first attempt: it needed a rule per case and still missed rows with two things on a half);
  (c) give each row its own rounding origin and compute the content's position with the operations a native row
  uses, so that SwiftUI's own rounding produces the native result.
- Decision: (c). `ZTronListRow` wraps a row's content in `transformEffect(.identity)`, the only job of which is to
  start a new origin for pixel rounding, and `ZTronListRowSizing.contentTop` is the native arithmetic.
- Consequences: one extra (identity) geometry effect per row, which adds a layer of indirection to the display
  list but no drawing. The arithmetic is a measured fact about iOS 17.5 at 2x and 3x, pinned by unit tests that
  replay the measured tables; another OS release may compute differently and has to be measured again.

## D-10 · A `Label`'s title is lifted by 1/1024 pt

- Context: native `Label` rows differ from the same icon and title aligned by hand only in which pixel a title on
  an exact half takes (13 of 40 measured rows), always consistent with the title sitting a hair higher relative to
  the icon.
- Decision: `ZTronListLabelStyle` moves the title's first-baseline guide by `labelTitleLift` (1/1024 pt, 0.003 px
  at 3x), and the row model compares heights with a tolerance of 1/128 pt and snaps row heights to the pixel grid
  within it, so the lift can never grow a row or make it stop fitting.
- Consequences: it reproduces all 40 measured rows. It is a model of an effect whose cause was not found, so a
  symbol or font size outside the measured set could behave differently.

## D-11 · Rows are identified by where they are, as well as by the caller's identifier

- Context: a lazy stack draws one row per explicit identifier (docs/parity/README.md, "Identifiers"), so two
  `ZTronForEach` over the same identifiers left the second block blank. A native `List` shows both.
- Options: (a) document that identifiers must be unique in the whole list, as for a `LazyVStack`: two sections that
  each count from 0 are too common, and the failure is silent; (b) replace the caller's identifier with a scoped
  one on the `ForEach`: every row is drawn but `ScrollViewProxy.scrollTo(_:)` no longer finds anything by the
  caller's identifier; (c) keep the caller's identifier on the `ForEach` and add the scoped one to each element.
- Decision: (c). Measured: all rows are drawn, `scrollTo(_:)` reaches a row that was never built (UI tests), and
  the rows built on launch and after a jump are the native list's (`Scripts/parity/lazy.sh`: 19 on launch, 40
  after a jump to row 500, for both).
- Consequences: `scrollTo(_:)` with an identifier used in two places goes to the first, as in any SwiftUI
  container. The scope is an array of `AnyHashable` (D-3). `ZTronListContext` is no longer `Sendable`; it never
  leaves the main actor.

## D-12 · Headers and footers that stay in view are drawn from zero-height anchors

- Context: in the plain and inset styles a native header stays at the top until the next one replaces it, a native
  inset footer stays at the bottom, and later ones are drawn over earlier ones (docs/parity/README.md, "Headers and
  footers that stay in view"). A `LazyVStack` with `pinnedViews` pushes a pinned header out with the end of its
  rows and draws every pinned view over all content, and a `VStack` pins nothing.
- Options: (a) `pinnedViews` as SwiftUI gives them: headers slide out 48 to 66 pt early and cover the footer that a
  native list draws over them; (b) one container per section with the floating copies as its overlay: exact from
  geometry alone, but a container per section loads all of its rows at once, or needs a lazy stack inside a lazy
  stack, where neither laziness nor `scrollTo(_:)` is known to hold; (c) keep the flat lazy stack and give its
  header and footer slots zero-height anchors that draw the header or footer, with everything that takes room in
  the section's content.
- Decision: (c), and for a list that loads everything at once the same anchors, scrolling with the list and
  drawing themselves back at the edge. The 22 pt above a header belong to the content of the section before it.
- Consequences: the positional model says whether a section follows a section and whether a header follows it
  (`ZTronListShape.Edge.headedSection`, `ZTronListKind.headedSections`). Each header and footer of these styles is
  built up to three times (the room it takes, hidden; the anchor's drawing; for a footer near the bottom, the
  drawing among the rows). Three exact-offset or small-safe-area differences remain and are listed in the parity
  notes. The rule that the stack pushes an anchor with the section's content was measured on iOS 17.5 only.

## D-13 · A row that grows is rounded up to a pixel, floating-point quotient included

- Context: a row with a box above a line of text was one pixel shorter than the native one at both scales, and so
  was a row holding a large title symbol at 3x only.
- Finding: the native row is `(height / pixel).rounded(.up) * pixel` of its padded content, with the padded content
  centred in it. At 3x the pixel is a little under a third, so one height in three that is already a whole number
  of pixels gains a pixel. Predicted for boxes of 112, 115 and 121 px before measuring them; all three confirmed.
- Options: (a) round to the nearest pixel, or only within a tolerance (what the package did): wrong for both rows;
  (b) a plain `ceil(height * scale)`: right for the first row, wrong for the second; (c) the same quotient.
- Decision: (c), in `ZTronListRowSizing.rowHeight(idealContentHeight:scale:)`. The only excess that is dropped is
  the package's own (`labelTitleLift`): between `dust` (1e-6 px) and `tolerance` over a pixel.
- Consequences: a row can be a pixel taller than the sum of its parts on a 3x screen, as natively. The heights were
  measured with whole-pixel insets; whether a native row rounds content and insets together or the content alone
  cannot be told from them (both give the same numbers).


## D-14 · One generation per look that was measured: `classic18` joins the three — NEEDS-OWNER-REVIEW

- Context: the first table had three generations (`classic`, `glass26`, `glass27`), on the assumption that iOS 18
  looks like iOS 17. Measured on iOS 18.6, it differs in four places (docs/parity/README.md, "iOS 18").
- Options: (a) fold the difference into `classic` behind a version check: then `ztronListGeneration(.classic)`,
  whose purpose is to preview one look on another OS, cannot show both; (b) a fourth case.
- Decision: (b), `ZTronListGeneration.classic18`. `classic` is iOS 15 to 17, `classic18` is iOS 18. Likewise
  `glass27`, which was first a copy of `glass26` and after its measurement on iOS 27.0 differs from it in one
  place (the sidebar's icon tint).
- Consequences: a public case more than the README first listed. iOS 15 and 16 use the iOS 17 table unverified
  (D-8).

## D-15 · iOS 26 is its own table, measured the same way

- Context: on iOS 26.5 none of the 280 pairs of the first tour matched: other margins, row height, separators,
  headers, corners, spacing, label layout and system colours (docs/parity/README.md, "iOS 26").
- Decision: `ZTronListMetrics.applyGlass` overrides the iOS 17 table field by field, each from a measurement;
  three rules needed more than a number: rows grow without slack (`rowFitSlack == nil`), corners are cut from a
  shape as tall as the row (`cornersFitRow`), section spacing is not rounded to the pixel.
- Consequences: `glass27` uses the same table until iOS 27 is measured apart
  (`GlassMetricsTests.iOS27UsesTheIOS26TableUntilItIsMeasuredApart`).

## D-16 · On half a pixel, always the pixel below

- Context: with 17.5 pt of section spacing unrounded, rows land halfway between two pixels at 3x. A native list
  sent 21 of 26 measured positions down and 5 up, and no arithmetic on the rows' heights reproduces the five
  (docs/parity/README.md, "Half pixels"). SwiftUI's own snapping of an exact half also went either way.
- Options: (a) leave it to SwiftUI: differences that come and go with content; (b) round the spacing to the pixel
  as iOS 17 does: every section after the first is a pixel off; (c) keep the exact spacing and break the tie one
  way, always.
- Decision: (c), by drawing the list's stack 1/1024 pt lower (`ZTronListMetrics.halfPixelNudge`, an `offset`: no
  layout changes, nothing accumulates along the list).
- Consequences: where native went up, a cell is one pixel off (3x only; 17.5 pt is 35 whole pixels at 2x). Listed
  as a known difference.

## D-17 · Controls in a row: the labeled content style, not the control's type

- Context: from iOS 26 a native list keeps a `Toggle`, `Stepper`, `Slider` or `Picker` row at the minimum height
  although the control is taller than the row's insets allow, and tells the controls through something private
  (docs/parity/README.md, "Controls").
- Options: (a) recognise the control by the row's type (`Content.self as? any …`): an existential, which the ban
  gate forbids, and blind to any wrapper view, `if` or `Group` around the control; (b) set the environment's
  `LabeledContentStyle`, which `Toggle` and `Stepper` use to lay themselves out, to one that passes the system's
  style content without height; (c) leave control rows taller than native.
- Decision: (b), from iOS 26 only (before, a 31 pt switch fits a 44 pt row with its slack). (a) was written and
  removed.
- Consequences: `Toggle` and `Stepper` rows match through any wrapper. `Slider` and `Picker` rows do not, and
  `LabeledContent` with content up to 32 pt tall keeps a row at the minimum height where the native one grows:
  known differences, listed in the README.

## D-18 · A row with a button answers through a button of its own, behind its content · NEEDS-OWNER-REVIEW

- Context: natively a touch anywhere in a row runs the buttons of the row that have the list's style, and the row
  is highlighted while pressed. The UI test for it failed: a touch far from the label did nothing.
- Options, each tried and measured with UI tests against the native list:
  (a) a larger `contentShape` on the button's label, or a larger clear view behind the label: both are cut back to
      the label's bounds; the far end of the row stays dead;
  (b) the row itself a `Button`, its content the label: the touches are right, but a button makes one
      accessibility element of its label. A text-only row became a button, a switch appeared twice, and
      `accessibilityElement(children: .contain)` inside, outside or both did not undo it;
  (c) a gesture on the row: none tells a press from the start of a scroll and shows it as a button does;
  (d) SwiftUI's underscored `_onButtonGesture(pressing:perform:)`, the button's own gesture on any view: exact,
      but underscored API, which the ban gate rules out;
  (e) a `Button` behind the row's content, as large as the row, in rows that hold a button to run.
- Decision: (e). `ZTronListRowTouch` is put behind the content of a row whose content reports an enabled button in
  the list's style (`ZTronListRowButtonKey`). It counts the row's taps in the environment and draws the pressed
  highlight; a `Button` in the list's style (`ZTronListRowButtonStyle`, a `PrimitiveButtonStyle` whose label takes
  no touch) runs itself at each change. SwiftUI gives a touch to the view behind when nothing in front has a
  gesture for it, so texts, images and the buttons' labels let it through, and a control in front keeps it.
  The button behind is taken out of the accessibility tree with an empty `accessibilityRepresentation`:
  `accessibilityHidden` alone leaves it visible to UI tests inside a lazy stack (measured).
- Consequences: as natively, a touch anywhere in a row runs every button of the row that has the list's style
  (two buttons in one row both run, measured on both lists), a button with a `buttonStyle` of its own is touched
  on its label only, and a row without buttons answers nothing. The elements UI tests find are the native ones
  (same counts of buttons, texts and switches; the system's accessibility audit finds nothing in either list).
- A switch in front of that button, before iOS 26 (measured: 17.5, 18.6, 26.5): inside a scroll view SwiftUI
  gives the button behind a touch that lands on a `UISwitch`. On iOS 17 the switch flips *and* the button runs;
  on iOS 18 the button runs and the switch does not answer at all; on iOS 26 only the switch answers, as natively.
  A stepper, a slider, a text field and a borderless button keep their touches on all three. Tried on iOS 18
  without success: a gesture of its own on the switch, and a hole in the button's `contentShape` where the switch
  is (the switch stayed dead in a row of text, spacer and switch).
- Decision for those releases: a row that holds a `Toggle` gets no button behind it. `ZTronListToggleStyle` (set
  on every row's content before iOS 26, `ZTronListSwitchGuard`) draws the toggle of the style around it and
  reports it (`ZTronListRowSwitchKey`); the row tells its content (`ztronListRowHoldsSwitch`), and a button in
  the list's style then answers on its own label with a tap gesture.
- Known difference, iOS 15 to 18: in a row that holds both a `Toggle` and a button in the list's style, the
  button runs when its label is touched, not when the rest of the row is, and the row is not highlighted while
  pressed. The switch behaves as natively. `testTheEmptyPartOfARowWithASwitchAndAButtonRunsTheButton` records it
  as a strict expected failure before iOS 26. For the owner: accept it, or allow (d) or a UIKit touch handler as a
  further exception. A `Toggle` with a style of its own set inside the row is not seen, and keeps the button
  behind it: right for a style that draws no `UISwitch` (`.button`), wrong for one that does.

## D-19 · The scroll edge effect of iOS 26 is not drawn — NEEDS-OWNER-REVIEW

- Context: on iOS 26 a header or footer that stays in view has the system's scroll edge effect behind it (a soft
  blur that fades the content) where iOS 17 has a material bar.
- Options: (a) imitate it with a masked material: no public value for its radius, extent or tint, so it would be
  a look-alike, not parity; (b) the `safeAreaBar` modifier of iOS 26, which is for bars beside the
  scrolling area rather than for views among its content: not tried; (c) keep the bar.
- Decision: (c) for this version.
- Consequences: a known difference on iOS 26 in the plain and inset styles while a header or footer floats.

## D-20 · The iOS 26 margin follows the list, not the device

- Context: `applyGlass` took its unit, 16 pt, from the iPhone 15. The first iPad tour on iOS 26.5 matched in no
  pair: the native list has 20 pt there.
- Measured (docs/parity/README.md, "Horizontal unit on iOS 26"): 20 pt in a list wider than 402 pt, 16 pt in a
  narrower one and wherever the list runs under a horizontal safe area; the same on an iPad and on an iPhone 15
  Pro Max, at full width and framed.
- Decision: `ZTronListMetrics.horizontalUnit` uses that rule for the glass generations and ignores the device
  class that decides through iOS 18.
- Consequences: an iPhone wider than 402 pt has 20 pt margins in portrait and 16 pt in landscape, as natively. A
  safe area on one side only was not measured and is treated like one on both.
