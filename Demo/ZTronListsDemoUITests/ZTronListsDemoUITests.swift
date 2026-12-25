import XCTest

/// Behavioural checks of `ZTronList` through the demo, for what a picture cannot show: which touches a button row
/// answers, how many rows a lazy and an eager list build, and the sizes the list publishes. Where SwiftUI's own
/// `List` has the same behaviour, the same check runs against it (`-ZTEngine native`) as the reference.
@MainActor
final class ZTronListsDemoUITests: XCTestCase {
    /// Launch can take a while on a loaded machine; later waits are shorter.
    private let launchTimeout: TimeInterval = 120
    private let timeout: TimeInterval = 20

    private func launch(engine: String, _ arguments: [String]) -> XCUIApplication {
        // A failed step leaves nothing meaningful to check after it.
        self.continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-ZTEngine", engine] + arguments
        app.launch()
        return app
    }

    private func label(_ element: XCUIElement) -> String {
        XCTAssertTrue(element.waitForExistence(timeout: self.launchTimeout))
        return element.label
    }

    /// Waits until `element`'s label satisfies `condition`; returns the last label seen.
    private func wait(for element: XCUIElement, timeout: TimeInterval? = nil, until condition: (String) -> Bool) -> String {
        let deadline = Date().addingTimeInterval(timeout ?? self.timeout)
        var last = element.exists ? element.label : ""
        while !condition(last), Date() < deadline {
            RunLoop.current.run(until: Date().addingTimeInterval(0.25))
            last = element.exists ? element.label : ""
        }
        return last
    }

    /// Taps at `x` points from the window's leading edge, at the vertical centre of `element`.
    private func tap(_ app: XCUIApplication, x: CGFloat, alignedWith element: XCUIElement) {
        let window = app.windows.firstMatch
        let y = element.frame.midY - window.frame.minY
        window.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: x, dy: y)).tap()
    }

    // MARK: Button rows

    private func checkButtonRowAnswersAcrossItsWidth(engine: String) {
        let app = self.launch(engine: engine, ["-ZTContent", "interactive", "-ZTStyle", "insetGrouped"])
        let counter = app.staticTexts["counter"]
        XCTAssertEqual(self.label(counter), "taps 0 edits 0 switch on")
        let button = app.buttons["Increment"]
        XCTAssertTrue(button.waitForExistence(timeout: self.timeout))
        let width = app.windows.firstMatch.frame.width

        // On the label itself.
        self.tap(app, x: 60, alignedWith: button)
        XCTAssertEqual(self.wait(for: counter) { $0.hasPrefix("taps 1 ") }, "taps 1 edits 0 switch on", "\(engine): the label is the button")

        // Far from the label, near the row's trailing edge.
        self.tap(app, x: width - 40, alignedWith: button)
        XCTAssertEqual(self.wait(for: counter) { $0.hasPrefix("taps 2 ") }, "taps 2 edits 0 switch on", "\(engine): the whole row is the button")

        // The row below belongs to nobody: the button above must not reach into it.
        let neighbour = app.staticTexts["Neighbour"]
        self.tap(app, x: width - 40, alignedWith: neighbour)
        self.tap(app, x: 60, alignedWith: neighbour)
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        XCTAssertEqual(counter.label, "taps 2 edits 0 switch on", "\(engine): a row without a button answers no touch")

        // A button that shares its row with other content still answers on the rest of the row.
        self.tap(app, x: 60, alignedWith: app.staticTexts["Inline"])
        XCTAssertEqual(self.wait(for: counter) { $0.contains("edits 1") }, "taps 2 edits 1 switch on", "\(engine): the row of an inline button")
    }

    func testButtonRowAnswersAcrossItsWidth() {
        self.checkButtonRowAnswersAcrossItsWidth(engine: "ztron")
    }

    func testNativeButtonRowAnswersAcrossItsWidth() {
        self.checkButtonRowAnswersAcrossItsWidth(engine: "native")
    }

    private func checkAControlInARowKeepsWorking(engine: String) {
        let app = self.launch(engine: engine, ["-ZTContent", "interactive", "-ZTStyle", "plain"])
        let counter = app.staticTexts["counter"]
        XCTAssertEqual(self.label(counter), "taps 0 edits 0 switch on")
        // The element of a `Toggle` spans its row and its centre is on the title, which does not flip the
        // switch in either list: touch the switch itself, at the trailing end.
        let toggle = app.switches.firstMatch
        XCTAssertTrue(toggle.waitForExistence(timeout: self.timeout))
        toggle.coordinate(withNormalizedOffset: CGVector(dx: 1, dy: 0.5)).withOffset(CGVector(dx: -45, dy: 0)).tap()
        XCTAssertEqual(self.wait(for: counter) { $0.hasSuffix("off") }, "taps 0 edits 0 switch off", "\(engine): the switch flips")
    }

    func testAControlInARowKeepsWorking() {
        self.checkAControlInARowKeepsWorking(engine: "ztron")
    }

    func testNativeControlInARowKeepsWorking() {
        self.checkAControlInARowKeepsWorking(engine: "native")
    }

    /// A switch beside a button in one row, touched on the switch and then in the row's empty middle. What a
    /// native list does with the two is not written anywhere, so the same touches are given to both lists.
    private func switchBesideAButton(engine: String) -> (afterSwitch: String, afterMiddle: String) {
        let app = self.launch(engine: engine, ["-ZTContent", "interactive", "-ZTStyle", "plain"])
        let counter = app.staticTexts["counter"]
        let second = app.staticTexts["second"]
        XCTAssertEqual(self.label(second), "second on")
        let toggle = app.switches["second-switch"]
        XCTAssertTrue(toggle.waitForExistence(timeout: self.timeout))
        let width = app.windows.firstMatch.frame.width

        toggle.tap()
        let afterSwitch = "\(self.wait(for: second) { $0 == "second off" }), \(counter.label)"
        self.tap(app, x: width / 2, alignedWith: toggle)
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        return (afterSwitch, "\(second.label), \(counter.label)")
    }

    /// The switch flips and the button beside it does not run.
    func testASwitchBesideAButtonFlipsWithoutRunningTheButton() {
        let native = self.switchBesideAButton(engine: "native").afterSwitch
        XCTAssertEqual(native, "second off, taps 0 edits 0 switch on", "native")
        XCTAssertEqual(self.switchBesideAButton(engine: "ztron").afterSwitch, native, "ztron against native")
    }

    /// The empty part of such a row runs the button.
    ///
    /// Known difference before iOS 26 (docs/DECISIONS.md D-18): there a row that holds a switch gets no button of
    /// its own behind it, because SwiftUI gives that button the touches meant for the switch (iOS 17: both
    /// answer; iOS 18: the switch is dead). Its buttons answer on their labels only. Strict: the day the rest of
    /// the row answers, this test says so.
    func testTheEmptyPartOfARowWithASwitchAndAButtonRunsTheButton() {
        let native = self.switchBesideAButton(engine: "native").afterMiddle
        XCTAssertEqual(native, "second off, taps 100 edits 0 switch on", "native")
        if ProcessInfo.processInfo.operatingSystemVersion.majorVersion < 26 {
            XCTExpectFailure("before iOS 26 a row with a switch answers on its buttons' labels only", strict: true)
        }
        XCTAssertEqual(self.switchBesideAButton(engine: "ztron").afterMiddle, native, "ztron against native")
    }

    /// The button of such a row still answers on its own label.
    func testAButtonBesideASwitchAnswersOnItsLabel() {
        for engine in ["native", "ztron"] {
            let app = self.launch(engine: engine, ["-ZTContent", "interactive", "-ZTStyle", "plain"])
            let counter = app.staticTexts["counter"]
            XCTAssertEqual(self.label(counter), "taps 0 edits 0 switch on")
            let button = app.buttons["Beside"]
            XCTAssertTrue(button.waitForExistence(timeout: self.timeout))
            button.tap()
            XCTAssertEqual(self.wait(for: counter) { $0.hasPrefix("taps 100 ") }, "taps 100 edits 0 switch on", engine)
            XCTAssertEqual(app.staticTexts["second"].label, "second on", "\(engine): the switch is left alone")
        }
    }

    /// Two buttons in one row. The same touches are given to both lists and must leave them in the same state.
    func testTwoButtonsInOneRowBehaveAsInANativeList() {
        var states: [String] = []
        for engine in ["native", "ztron"] {
            let app = self.launch(engine: engine, ["-ZTContent", "interactive", "-ZTStyle", "plain"])
            let counter = app.staticTexts["counter"]
            XCTAssertEqual(self.label(counter), "taps 0 edits 0 switch on")
            let one = app.buttons["One"]
            XCTAssertTrue(one.waitForExistence(timeout: self.timeout))
            let width = app.windows.firstMatch.frame.width

            // On the first button's label.
            one.tap()
            RunLoop.current.run(until: Date().addingTimeInterval(1))
            let afterLabel = counter.label
            // In the empty middle of the row.
            self.tap(app, x: width / 2, alignedWith: one)
            RunLoop.current.run(until: Date().addingTimeInterval(1))
            states.append("label: \(afterLabel); middle: \(counter.label); buttons: \(app.buttons.count), "
                + "texts: \(app.staticTexts.count), switches: \(app.switches.count)")
        }
        XCTAssertFalse(states[0].hasPrefix("label: taps 0 "), "native: a touch on the label runs something (\(states[0]))")
        XCTAssertEqual(states[1], states[0], "ztron against native")
    }

    /// The system's own accessibility audit (elements without a description, elements it cannot detect, touch
    /// areas too small) must find no more in this list than in the native one.
    func testTheAccessibilityAuditFindsNoMoreThanInANativeList() throws {
        guard #available(iOS 17.0, *) else { throw XCTSkip("the accessibility audit needs iOS 17") }
        var issues: [String: [String]] = [:]
        for engine in ["native", "ztron"] {
            let app = self.launch(engine: engine, ["-ZTContent", "interactive", "-ZTStyle", "insetGrouped"])
            XCTAssertTrue(app.buttons["One"].waitForExistence(timeout: self.launchTimeout))
            var found: [String] = []
            try app.performAccessibilityAudit(for: [.sufficientElementDescription, .elementDetection, .hitRegion]) { issue in
                found.append(issue.compactDescription)
                return true
            }
            issues[engine] = found.sorted()
        }
        XCTAssertEqual(issues["ztron"], issues["native"], "ztron against native")
    }

    // MARK: Loading strategy

    private func counts(_ text: String) -> (built: Int, shown: Int)? {
        let parts = text.split(separator: " ")
        guard parts.count == 4, let built = Int(parts[1]), let shown = Int(parts[3]) else { return nil }
        return (built, shown)
    }

    /// The bounds are loose on purpose: a UI test is an accessibility client, and SwiftUI's lazy stacks build
    /// rows beyond the screen for one (56 of 1000 on launch here, against 19 without a client and 19 for a native
    /// list either way). The strategy itself is compared with the native one by `Scripts/parity/lazy.sh`.
    func testALazyListBuildsOnlyTheRowsNearTheScreen() throws {
        let app = self.launch(engine: "ztron", ["-ZTContent", "probe", "-ZTRows", "1000", "-ZTLazy", "1", "-ZTProbeBadge", "1", "-ZTStyle", "plain"])
        let badge = app.staticTexts["probe-badge"]
        _ = self.label(badge)
        let settled = self.wait(for: badge) { (self.counts($0)?.shown ?? 0) > 0 }
        RunLoop.current.run(until: Date().addingTimeInterval(1.5))
        let first = try XCTUnwrap(self.counts(badge.label), "unreadable badge: \(settled)")
        XCTAssertGreaterThan(first.shown, 5)
        XCTAssertLessThan(first.built, 80, "a lazy list of 1000 rows builds a screenful")

        app.swipeUp()
        app.swipeUp()
        let later = self.wait(for: badge) { (self.counts($0)?.built ?? 0) > first.built }
        let second = try XCTUnwrap(self.counts(later))
        XCTAssertGreaterThan(second.built, first.built, "scrolling builds the rows it reveals")
        XCTAssertLessThan(second.built, 400, "and only those")
    }

    func testAnEagerListBuildsEveryRowAtOnce() throws {
        let app = self.launch(engine: "ztron", ["-ZTContent", "probe", "-ZTRows", "300", "-ZTLazy", "0", "-ZTProbeBadge", "1", "-ZTStyle", "plain"])
        let badge = app.staticTexts["probe-badge"]
        _ = self.label(badge)
        let settled = self.wait(for: badge, timeout: 60) { self.counts($0)?.built == 300 }
        let counts = try XCTUnwrap(self.counts(settled))
        XCTAssertEqual(counts.built, 300, "an eager list builds all its rows without scrolling")
    }

    // MARK: Identifiers

    /// Four sections that each number their rows from 0 (`pinned`). A lazy stack on its own draws one row per
    /// identifier and would leave every section after the first blank.
    private func checkRowsWithTheSameIdentifierAreAllShown(engine: String) {
        let app = self.launch(engine: engine, ["-ZTContent", "pinned", "-ZTStyle", "plain"])
        XCTAssertTrue(app.staticTexts["Row 1"].waitForExistence(timeout: self.launchTimeout), "\(engine): first section")
        // The first section fills an iPhone's screen on iOS 26 (52 pt rows), and a native list builds no cell
        // below it: bring the second section well into view first.
        let start = app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.6))
        start.press(forDuration: 0.2, thenDragTo: start.withOffset(CGVector(dx: 0, dy: -220)))
        XCTAssertTrue(app.staticTexts["Row 12"].waitForExistence(timeout: self.timeout), "\(engine): the second section's first row")
    }

    func testRowsWithTheSameIdentifierInDifferentSectionsAreAllShown() {
        self.checkRowsWithTheSameIdentifierAreAllShown(engine: "ztron")
    }

    func testNativeRowsWithTheSameIdentifierInDifferentSectionsAreAllShown() {
        self.checkRowsWithTheSameIdentifierAreAllShown(engine: "native")
    }

    /// `ScrollViewProxy.scrollTo(_:)` with the identifier given to `ZTronForEach`, for a row far below the screen.
    private func checkScrollToReachesARowThatWasNeverBuilt(engine: String) {
        let app = self.launch(engine: engine, ["-ZTContent", "long", "-ZTRows", "1000", "-ZTStyle", "plain", "-ZTScrollTo", "700"])
        // The demo jumps a moment after it appears, which can be before the first query here is answered: the
        // top of the list is not waited for.
        XCTAssertTrue(app.staticTexts["Row 700"].waitForExistence(timeout: self.launchTimeout), "\(engine): the jump lands on the row")
        XCTAssertFalse(app.staticTexts["Row 0"].exists, "\(engine): the top is no longer on screen")
    }

    func testScrollToReachesARowThatWasNeverBuilt() {
        self.checkScrollToReachesARowThatWasNeverBuilt(engine: "ztron")
    }

    func testNativeScrollToReachesARowThatWasNeverBuilt() {
        self.checkScrollToReachesARowThatWasNeverBuilt(engine: "native")
    }

    // MARK: Headers that stay in view

    /// Plain style: the header of the section at the top of the screen stays there while its rows scroll under it,
    /// 22 pt higher than where it rests (the space above it scrolls away), and there is only one of it.
    private func checkAHeaderStaysInViewWhileItsSectionScrolls(engine: String, _ extra: [String] = []) {
        let app = self.launch(engine: engine, ["-ZTContent", "pinned", "-ZTStyle", "plain"] + extra)
        let header = app.staticTexts["Section 0"]
        XCTAssertTrue(header.waitForExistence(timeout: self.launchTimeout))
        let resting = header.frame.minY
        let firstRow = app.staticTexts["Row 0"]
        XCTAssertTrue(firstRow.waitForExistence(timeout: self.timeout))
        // A native cell's text reports the whole cell, which starts where the header ends.
        XCTAssertGreaterThanOrEqual(firstRow.frame.minY, header.frame.maxY, "\(engine): at rest the header is above its rows")

        // Drag the list up by about five rows: far enough for the first rows to pass the header, not for the
        // section to end.
        let start = app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.6))
        start.press(forDuration: 0.2, thenDragTo: start.withOffset(CGVector(dx: 0, dy: -220)))

        let deadline = Date().addingTimeInterval(self.timeout)
        while abs(header.frame.minY - (resting - 22)) > 1, Date() < deadline {
            RunLoop.current.run(until: Date().addingTimeInterval(0.25))
        }
        XCTAssertEqual(header.frame.minY, resting - 22, accuracy: 1, "\(engine): the header is held at the top")
        XCTAssertEqual(app.staticTexts.matching(identifier: "Section 0").count, 1, "\(engine): one header, not a copy at rest and one in view")
        XCTAssertTrue(header.isHittable, "\(engine): the header is on screen")
        if firstRow.exists {
            XCTAssertLessThan(firstRow.frame.minY, header.frame.minY, "\(engine): the first row has scrolled past the header")
        }
    }

    func testAHeaderStaysInViewWhileItsSectionScrolls() {
        self.checkAHeaderStaysInViewWhileItsSectionScrolls(engine: "ztron")
    }

    func testAHeaderStaysInViewInAListThatLoadsEverythingAtOnce() {
        self.checkAHeaderStaysInViewWhileItsSectionScrolls(engine: "ztron", ["-ZTLazy", "0"])
    }

    func testNativeHeaderStaysInViewWhileItsSectionScrolls() {
        self.checkAHeaderStaysInViewWhileItsSectionScrolls(engine: "native")
    }

    // MARK: Published sizes

    private func sizes(_ text: String) -> (size: CGSize, content: CGSize)? {
        // "size 393x759 content 393x8800"
        let parts = text.split(separator: " ")
        guard parts.count == 4 else { return nil }
        func size(_ token: Substring) -> CGSize? {
            let numbers = token.split(separator: "x").compactMap { Double($0) }
            return numbers.count == 2 ? CGSize(width: numbers[0], height: numbers[1]) : nil
        }
        guard let own = size(parts[1]), let content = size(parts[3]) else { return nil }
        return (own, content)
    }

    func testTheListPublishesItsSizeAndTheSizeOfItsContent() throws {
        let app = self.launch(engine: "ztron", ["-ZTContent", "long", "-ZTRows", "200", "-ZTLazy", "0", "-ZTSizeBadge", "1", "-ZTStyle", "plain"])
        let badge = app.staticTexts["size-badge"]
        _ = self.label(badge)
        let text = self.wait(for: badge) { (self.sizes($0)?.content.height ?? 0) > 0 }
        let sizes = try XCTUnwrap(self.sizes(text), "unreadable badge: \(text)")
        let window = app.windows.firstMatch.frame.size
        XCTAssertEqual(sizes.size.width, window.width, accuracy: 1, "the list is as wide as the window")
        XCTAssertGreaterThan(sizes.size.height, window.height * 0.7)
        XCTAssertLessThanOrEqual(sizes.size.height, window.height + 1)
        // 200 rows of at least 44 pt: far taller than the screen, and the same width.
        XCTAssertEqual(sizes.content.width, window.width, accuracy: 1)
        XCTAssertGreaterThanOrEqual(sizes.content.height, 200 * 44)
    }

    func testAListWithoutItsOwnScrollingIsAsTallAsItsContent() throws {
        let app = self.launch(engine: "ztron", ["-ZTContent", "long", "-ZTRows", "200", "-ZTLazy", "0", "-ZTEmbedded", "1", "-ZTSizeBadge", "1", "-ZTStyle", "plain"])
        let badge = app.staticTexts["size-badge"]
        _ = self.label(badge)
        let text = self.wait(for: badge) { (self.sizes($0)?.size.height ?? 0) > 0 }
        let sizes = try XCTUnwrap(self.sizes(text), "unreadable badge: \(text)")
        XCTAssertGreaterThanOrEqual(sizes.size.height, 200 * 44, "embedded, the list takes its content's height")
        XCTAssertEqual(sizes.size.height, sizes.content.height, accuracy: 1)
    }
}
