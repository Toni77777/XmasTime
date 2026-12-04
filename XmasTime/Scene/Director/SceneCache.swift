import simd

/// The static geometry of the sign, the tree's body, its ornaments and the gifts, placed from the theme's meshes and
/// rebuilt only when what it shows or the theme has changed. A ground that has moved less than `groundStep` and snow
/// that has grown by less than `capStep` cannot be seen, so until then the kept vertices are reused.
nonisolated struct SceneCache {
    /// Points.
    static let groundStep: Float = 0.25
    static let capStep: Float = 1.0 / 256

    /// How often the geometry has been built.
    private(set) var rebuilds = 0
    /// The centre of the sign's board as last built, where its text belongs; nil before the first build.
    private(set) var signBoardCenter: SIMD2<Float>?

    private var vertices: [ShapeVertex] = []
    private var layout: SceneLayout?
    private var theme: ThemeID?
    private var signGround: Float = 0
    private var treeGround: Float = 0
    private var capAmount: Float = 0
    private var treeBase: SIMD2<Float> = .zero
    private var showsSign = true
    private var ornaments = 0
    private var gifts = 0
    /// The ground under each gift drawn, refilled in place on every build.
    private var giftGrounds: [Float] = []

    init() {}

    /// Appends the sign, the tree's body, the first `ornaments` ornaments and the first `gifts` gifts from `meshes`, which
    /// are built for the layout's unit, mirrored for the left corner. Returns the tree base the body was built for, which the
    /// lights must use too; nil, and nothing appended, when the layout has no room for the characters. The tree base and
    /// `signBoardCenter` stay in right-corner coordinates.
    mutating func appendStatic(layout: SceneLayout, drift: Drift, capAmount: Float,
                               ornaments: Int = 0, gifts: Int = 0, showsSign: Bool = true, meshes: ThemeMeshes,
                               into out: inout [ShapeVertex]) -> SIMD2<Float>? {
        // The cache key has no unit of its own: the layout stands for it, so meshes of another unit would be kept.
        assert(meshes.unit == layout.unit, "The meshes must be built for the layout's unit")
        guard layout.fitsCharacters else { return nil }
        let signGround = layout.ground(at: layout.signX, drift: drift)
        let treeGround = layout.ground(at: layout.treeX, drift: drift)
        let shownGifts = min(max(gifts, 0), meshes.gifts.count)
        func groundUnderGift(_ i: Int) -> Float { layout.ground(at: Gifts.middleX(i, layout: layout, meshes: meshes), drift: drift) }
        var giftsHaveMoved = shownGifts != giftGrounds.count
        if !giftsHaveMoved {
            for i in 0..<shownGifts where abs(groundUnderGift(i) - giftGrounds[i]) >= Self.groundStep {
                giftsHaveMoved = true
            }
        }
        let isCurrent = self.layout == layout
            && meshes.theme == theme
            && showsSign == self.showsSign
            && ornaments == self.ornaments
            && gifts == self.gifts
            && !giftsHaveMoved
            && abs(signGround - self.signGround) < Self.groundStep
            && abs(treeGround - self.treeGround) < Self.groundStep
            && abs(capAmount - self.capAmount) < Self.capStep
        if !isCurrent {
            vertices.removeAll(keepingCapacity: true)
            treeBase = Tree.base(layout: layout, drift: drift)
            if showsSign { Sign.append(layout: layout, drift: drift, capAmount: capAmount, meshes: meshes, into: &vertices) }
            Tree.appendBody(layout: layout, base: treeBase, capAmount: capAmount, meshes: meshes, into: &vertices)
            Ornaments.append(base: treeBase, unit: layout.unit, range: 0..<ornaments, meshes: meshes, into: &vertices)
            Gifts.append(layout: layout, drift: drift, count: gifts, capAmount: capAmount, meshes: meshes, into: &vertices)
            if layout.corner == .left { ShapeVertex.mirror(&vertices, from: 0, width: layout.size.x) }
            self.layout = layout
            theme = meshes.theme
            self.showsSign = showsSign
            self.ornaments = ornaments
            self.gifts = gifts
            giftGrounds.removeAll(keepingCapacity: true)
            for i in 0..<shownGifts {
                giftGrounds.append(groundUnderGift(i))
            }
            signBoardCenter = showsSign ? Sign.boardCenter(layout: layout, drift: drift) : nil
            self.signGround = signGround
            self.treeGround = treeGround
            self.capAmount = capAmount
            rebuilds += 1
        }
        out.append(contentsOf: vertices)
        return treeBase
    }
}
