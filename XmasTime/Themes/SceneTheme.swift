import CoreGraphics
import simd

/// A look for the scene. Units are 1/690 of the overlay's height, y grows downward, and each figure is drawn about the
/// anchor its doc names. ThemeParts has the paths and parts the themes share.
///
/// To add a theme:
/// - write an enum without cases conforming to this protocol, in a file of its own in Themes/;
/// - add a case to ThemeID and its arm in `ThemeID.theme`;
/// - add the case's title to ScenePane;
/// - add that title to Localizable.xcstrings under `settings.theme.<raw value>`;
/// - keep every figure inside the footprint ThemeTests checks.
///
/// Two rules no test checks for a new theme:
/// - the tree's string bulbs hang clear of the tier above them, since they are drawn after the whole body;
/// - the snowman's neck band is painted `colors.scarf`, so it matches the scarf's flying end.
nonisolated protocol SceneTheme {
    static var flakes: FlakeLook { get }
    static var colors: ThemeColors { get }
    static var tree: TreeFigure { get }
    static var sign: SignFigure { get }
    /// Three, in the order the countdown adds them.
    static var gifts: [GiftFigure] { get }
    static var snowman: SnowmanFigure { get }
    static var bulb: BulbFigure { get }
}

/// The themes the scene can be drawn in.
nonisolated enum ThemeID: String, CaseIterable {
    case classic
    case frost

    var theme: any SceneTheme.Type {
        switch self {
        case .classic: ClassicTheme.self
        case .frost: FrostTheme.self
        }
    }

    var flakes: FlakeLook { theme.flakes }
}

/// The colours of what the scene draws on and around the figures, straight RGBA.
nonisolated struct ThemeColors {
    /// Outlined lumps on the figures.
    var snowOutline: SIMD4<Float>
    var ornamentCap: SIMD4<Float>
    var signText: SIMD4<Float>
    var signShadow: SIMD4<Float>
    /// The garland's wire and the bulbs' sockets in the light appearance, and in the dark one.
    var wire: SIMD4<Float>
    var darkWire: SIMD4<Float>
    /// The star's halo; the scene sets its alpha.
    var halo: SIMD3<Float>
    /// The scarf's flying end.
    var scarf: SIMD4<Float>
    /// The eyes and the mouth.
    var face: SIMD4<Float>
    var nose: SIMD4<Float>
}

nonisolated struct TreeFigure {
    /// Anchored at the tree's base: trunk, tiers and their snow, light strings, the star about (0, -186) and its snow.
    var body: ThemeFigure
    /// Where the string bulbs hang, units from the base, in the order the light pattern numbers them from 100. The
    /// bulbs are drawn after the whole body, so each must hang clear of the tier above it.
    var lights: [SIMD2<Float>]
    /// The 24 advent ornaments in the order they appear, centres and radii in units from the base.
    var ornaments: [OrnamentPlace]
}

nonisolated struct SignFigure {
    /// Radians the board and its text are turned by about the board's centre.
    var tilt: Float
    /// Anchored at the board's centre and not turned: the post down to its foot, 74 units below.
    var stake: [ThemeShape]
    /// Anchored at the board's centre and turned by `tilt`; must cover the text box, ±54 × ±22 units.
    var board: [ThemeShape]
    var boardSnow: [SnowPlace]
}

nonisolated struct GiftFigure {
    /// Units from the tree's centre to the left edge, and the width; the scene finds the ground under the middle.
    var left: Float
    var width: Float
    /// Anchored at the bottom-left corner, which stands 3 units below the ground.
    var figure: ThemeFigure
}

/// A polyline in units, `width` units wide, in a straight RGBA colour.
nonisolated struct StrokePiece {
    var points: [SIMD2<Float>]
    var width: Float
    var color: SIMD4<Float>
}

/// The snowman about the skeleton `Snowman.body` gives: the scene places the balls, the shoulders, the hat pivot, the
/// scarf's flying end and the face, and draws these figures around them.
nonisolated struct SnowmanFigure {
    /// Anchored at the foot; drawn before the arms (the bottom ball).
    var back: ThemeFigure
    /// Anchored at the foot; drawn after the arms (the middle ball, its buttons, the head).
    var front: ThemeFigure
    /// Anchored at the foot; drawn after the scarf's flying end (the band round the neck). Painted `colors.scarf`, the
    /// colour the scene draws the flying end in.
    var scarf: ThemeFigure
    /// Anchored at the hat pivot; drawn last, with its snow.
    var hat: FigureLayer
    /// Anchored at the shoulder, pointing along +x before the scene turns the arm.
    var leftArm: [StrokePiece]
    var rightArm: [StrokePiece]
}

/// The glass of the bulbs on the garland and on the tree's strings. The scene draws the sockets and the glow.
nonisolated struct BulbFigure {
    /// The garland's glass about its centre; recoloured each frame, flipped top to bottom when the bulb points up.
    var glass: CGPath
    /// About the glass centre; never flipped top to bottom.
    var highlight: CGPath
    var treeGlass: CGPath
    var treeHighlight: CGPath
    /// Units from the bulb's point on the wire to the glass centre.
    var drop: Float
    /// The same on the tree's strings.
    var treeDrop: Float
}
