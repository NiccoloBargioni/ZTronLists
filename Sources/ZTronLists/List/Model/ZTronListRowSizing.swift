import CoreGraphics

/// How a native list sizes a row and places its content, measured on iOS 17 (docs/parity/README.md).
///
/// A list does not simply pad its rows. It first tries the row at the minimum height: content that fits there,
/// leaving 4 pt above and below, keeps the row at that height and is centred in it, whatever vertical insets the row
/// asked for (they only shift the content, and a row is never shorter than their sum). Content that does not fit
/// makes the row as tall as the content plus the insets, and never shorter than the minimum height.
struct ZTronListRowSizing: Hashable, Sendable {
    var minimumHeight: CGFloat
    var top: CGFloat
    var bottom: CGFloat
    /// The room a row at minimum height keeps free around its content, both edges together (4 pt each).
    var fitSlack: CGFloat

    init(minimumHeight: CGFloat, top: CGFloat, bottom: CGFloat, fitSlack: CGFloat = 8) {
        self.minimumHeight = minimumHeight
        self.top = top
        self.bottom = bottom
        self.fitSlack = fitSlack
    }

    /// Heights this close to a threshold or to a whole pixel count as on it. Content heights are whole pixels
    /// except for what arithmetic leaves behind, and for the hair by which a `Label`'s icon sits below its title's
    /// baseline (`ZTronListLabelStyle`).
    static let tolerance: CGFloat = 1.0 / 128

    /// How much higher than first-baseline alignment says the title of a native list `Label` sits relative to its
    /// icon: too little to see, enough to decide which pixel a title exactly between two takes.
    ///
    /// Measured on iOS 17.5 with twenty symbols at 2x and 3x, each as a `Label` and as the same icon and title in an
    /// `HStack(alignment: .firstTextBaseline)`: the two rows differ only where the title's top falls exactly between
    /// two pixels and the icon reaches at least as low as the title, and there the `Label`'s title takes the pixel
    /// above. Its size is not measurable; this one is far above floating-point error and far below `tolerance`,
    /// which keeps it out of every row height.
    static let labelTitleLift: CGFloat = 1.0 / 1024

    /// The tallest content a row at minimum height can hold: what the content is offered in that case.
    var fittingHeight: CGFloat { max(self.minimumHeight - self.fitSlack, 0) }

    /// Whether content of this ideal height leaves the row at its minimum height.
    func fits(idealContentHeight: CGFloat) -> Bool {
        idealContentHeight <= self.fittingHeight + Self.tolerance
    }

    /// The row's height for content of this ideal height.
    func rowHeight(idealContentHeight: CGFloat) -> CGFloat {
        if self.fits(idealContentHeight: idealContentHeight) {
            return max(self.minimumHeight, self.top + self.bottom)
        }
        return max(self.minimumHeight, idealContentHeight + self.top + self.bottom)
    }

    /// The row's height on a screen of this scale.
    ///
    /// A row that grows is its padded content rounded up to a whole pixel, the way a hosting view rounds its size:
    /// `(height / pixel).rounded(.up) * pixel`. The pixel is `1 / scale` in floating point, a little under a third
    /// at 3x, so the quotient of a height that is already a whole number of pixels can come out a hair over that
    /// number, and the row is then one pixel taller than its content and insets: measured on rows of 112, 115 and
    /// 121 px of content (an `Image` in the large title font), which are 179, 182 and 188 px tall, where 110, 111
    /// and 113 px give 176, 177 and 179.
    ///
    /// The lift of a label (`labelTitleLift`) is not such a hair: anything from `dust` to `tolerance` over a pixel
    /// is this package's own and is dropped.
    func rowHeight(idealContentHeight: CGFloat, scale: CGFloat) -> CGFloat {
        let height = self.rowHeight(idealContentHeight: idealContentHeight)
        guard scale > 0, height > self.minimumHeight, !self.fits(idealContentHeight: idealContentHeight) else { return height }
        let pixel = 1 / scale
        let pixels = (idealContentHeight + (self.top + self.bottom)) / pixel
        let whole = pixels.rounded(.down)
        let excess = pixels - whole
        let isOurs = excess > Self.dust && excess <= Self.tolerance * scale
        return max(self.minimumHeight, (excess == 0 || isOurs ? whole : whole + 1) * pixel)
    }

    /// The most a quotient of floating-point lengths is off by, in pixels; anything larger was put there on purpose.
    static let dust: CGFloat = 1e-6

    /// Where the content's vertical centre goes, from the row's top, for content of this ideal height.
    func contentCenter(idealContentHeight: CGFloat) -> CGFloat {
        if self.fits(idealContentHeight: idealContentHeight) {
            // Centred in the minimum-height box inset by the row's insets, even when the insets leave no room.
            return (self.top + (self.minimumHeight - self.bottom)) / 2
        }
        // Between the insets; in a row held at the minimum height (two lines of text without insets) that is
        // the middle of the room left.
        return (self.top + (self.rowHeight(idealContentHeight: idealContentHeight) - self.bottom)) / 2
    }

    /// Where the content's top goes, from the row's top, computed the way a native row computes it.
    ///
    /// The way matters. Positions are snapped to pixels in floating point, and a position halfway between two
    /// pixels goes up or down with the last bit of the number, which depends on the operations that produced it
    /// (docs/parity/README.md, "Pixel rounding"). Measured at 3x with boxes of every odd number of pixels from 61 to
    /// 93, alone, beside a shorter box, and with hand-built icon and title rows: a native row pads its content with
    /// the insets and centres the padded content in the row; when the insets no longer fit around content that
    /// fits it centres the content alone. In a row that grew the padded content is as tall as the row, to the
    /// pixel the row was rounded up by (`rowHeight(idealContentHeight:scale:)`).
    func contentTop(idealContentHeight: CGFloat, placedHeight: CGFloat, scale: CGFloat) -> CGFloat {
        let padded = placedHeight + (self.top + self.bottom)
        guard self.fits(idealContentHeight: idealContentHeight) else {
            let rowHeight = self.rowHeight(idealContentHeight: idealContentHeight, scale: scale)
            return (rowHeight / 2 - padded / 2) + self.top
        }
        if padded <= self.minimumHeight {
            return (self.minimumHeight / 2 - padded / 2) + self.top
        }
        return (self.top + (self.minimumHeight - self.bottom)) / 2 - placedHeight / 2
    }
}
