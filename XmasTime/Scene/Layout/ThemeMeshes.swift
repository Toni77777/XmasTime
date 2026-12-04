import CoreGraphics
import simd

/// How the sign's text sits on its board: the board's turn in radians, and the text's and its shadow's straight RGBA.
nonisolated struct SignLook: Equatable {
    var tilt: Float
    var text: SIMD4<Float>
    var shadow: SIMD4<Float>
}

/// One gift's mesh, with where it stands: units from the tree's centre to its left edge, and its width in units.
nonisolated struct GiftMesh {
    var left: Float
    var width: Float
    var mesh: FigureMesh
}

/// The snowman's figures for one unit, each drawn about the anchor its `SnowmanFigure` doc names. The arms stay in units:
/// the scene turns them each frame.
nonisolated struct SnowmanMeshes {
    let back: FigureMesh
    let front: FigureMesh
    let scarf: FigureMesh
    let hat: FigureMesh
    let leftArm: [StrokePiece]
    let rightArm: [StrokePiece]
}

/// The bulbs' glass and highlights in points about the glass centre, painted white for the scene to repaint, and the
/// drops from a bulb's point on its wire or string to its glass centre, in points.
nonisolated struct BulbMeshes {
    let glass: [ShapeVertex]
    let highlight: [ShapeVertex]
    let treeGlass: [ShapeVertex]
    let treeHighlight: [ShapeVertex]
    let drop: Float
    let treeDrop: Float
}

/// What the garland takes from the theme: the wire's colour for the appearance, the garland's bulb glass and highlight
/// in points about the glass centre, and the drop to the glass centre in points.
nonisolated struct GarlandLook {
    var wire: SIMD4<Float>
    var glass: [ShapeVertex]
    var highlight: [ShapeVertex]
    var drop: Float
}

/// A theme's figures tessellated once for one unit. The scene places, mirrors and recolours them and adds their snow,
/// so a frame builds none of them; they are built again only for another theme or unit.
nonisolated struct ThemeMeshes {
    let theme: ThemeID
    /// Points per unit.
    let unit: Float
    let colors: ThemeColors
    /// About the tree's base.
    let tree: FigureMesh
    /// Where the string bulbs hang, units from the tree's base.
    let lights: [SIMD2<Float>]
    /// The advent ornaments in the order they appear, units from the tree's base.
    let ornaments: [OrnamentPlace]
    /// About the board's centre: the stake's layer, then the board's turned by the tilt.
    let sign: FigureMesh
    let signLook: SignLook
    let gifts: [GiftMesh]
    let snowman: SnowmanMeshes
    let bulbs: BulbMeshes

    init(theme: ThemeID, unit: Float) {
        let figures = theme.theme
        self.theme = theme
        self.unit = unit
        colors = figures.colors
        let tree = figures.tree
        self.tree = FigureMesh(tree.body, unit: unit)
        lights = tree.lights
        ornaments = tree.ornaments
        let sign = figures.sign
        self.sign = FigureMesh(ThemeFigure(layers: [FigureLayer(shapes: sign.stake),
                                                    FigureLayer(angle: sign.tilt, shapes: sign.board, snow: sign.boardSnow)]),
                               unit: unit)
        signLook = SignLook(tilt: sign.tilt, text: colors.signText, shadow: colors.signShadow)
        gifts = figures.gifts.map { GiftMesh(left: $0.left, width: $0.width, mesh: FigureMesh($0.figure, unit: unit)) }
        let snowman = figures.snowman
        self.snowman = SnowmanMeshes(back: FigureMesh(snowman.back, unit: unit), front: FigureMesh(snowman.front, unit: unit),
                                     scarf: FigureMesh(snowman.scarf, unit: unit),
                                     hat: FigureMesh(ThemeFigure(layers: [snowman.hat]), unit: unit),
                                     leftArm: snowman.leftArm, rightArm: snowman.rightArm)
        let bulb = figures.bulb
        bulbs = BulbMeshes(glass: Self.vertices(of: bulb.glass, unit: unit), highlight: Self.vertices(of: bulb.highlight, unit: unit),
                           treeGlass: Self.vertices(of: bulb.treeGlass, unit: unit),
                           treeHighlight: Self.vertices(of: bulb.treeHighlight, unit: unit),
                           drop: bulb.drop * unit, treeDrop: bulb.treeDrop * unit)
    }

    /// The garland's wire colour for the appearance, with the garland's bulbs.
    func garlandLook(isDark: Bool) -> GarlandLook {
        GarlandLook(wire: isDark ? colors.darkWire : colors.wire, glass: bulbs.glass, highlight: bulbs.highlight, drop: bulbs.drop)
    }

    /// The path filled in white, scaled to `unit` points per unit about its origin. Nothing for a unit of 0 or less.
    private static func vertices(of path: CGPath, unit: Float) -> [ShapeVertex] {
        guard unit > 0, let scaled = path.copy(using: [CGAffineTransform(scaleX: CGFloat(unit), y: CGFloat(unit))]) else { return [] }
        return ShapeMesh.fill(scaled, paint: .solid(.rgb(0xFFFFFF)))
    }
}
