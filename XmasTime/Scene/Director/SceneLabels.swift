import simd

/// Keeps the sign's and the bubble's text between frames, so a label is built only when what it says or where its
/// board stands has changed.
nonisolated struct SceneLabels {
    /// The sign's text and what it was built for: the countdown's phase, the New Year greeting and the board's build.
    private struct KeptSign {
        var phase: CountdownPhase
        var greeting: Bool
        var build: Int
        var label: TextLabel
    }

    /// The bubble's lines and text while it shows, made once per bubble at one scene unit.
    private struct KeptBubble {
        var lines: [String]
        var unit: Float
        var label: TextLabel
    }

    /// How often the sign's text has been built.
    private(set) var signBuilds = 0
    private var keptSign: KeptSign?
    private var keptBubble: KeptBubble?

    init() {}

    /// The sign's text, turned and coloured as `look` says: the New Year greeting when `greeting`, otherwise the
    /// countdown. Built again only when the phase, the greeting or `boardBuild` changes; nil while no board has been
    /// built (`boardCenter` nil) and nothing is kept.
    mutating func sign(phase: CountdownPhase, holiday: Holiday, greeting: Bool,
                       boardCenter: SIMD2<Float>?, boardBuild: Int, layout: SceneLayout, look: SignLook) -> TextLabel? {
        if let kept = keptSign, kept.phase == phase, kept.greeting == greeting, kept.build == boardBuild {
            return kept.label
        }
        guard let boardCenter else { return nil }
        let message = SignText.message(for: phase, holiday: holiday, newYearGreeting: greeting)
        let label = Sign.label(message, center: boardCenter, layout: layout, look: look)
        keptSign = KeptSign(phase: phase, greeting: greeting, build: boardBuild, label: label)
        signBuilds += 1
        return label
    }

    /// The bubble's text, placed at the snowman's head with `opacity`. Its lines are read once per bubble and
    /// its content made again only when the scene unit changes.
    mutating func bubble(layout: SceneLayout, head: SIMD2<Float>, opacity: Float) -> TextLabel {
        var kept: KeptBubble
        if let current = keptBubble, current.unit == layout.unit {
            kept = current
        } else {
            let lines = keptBubble?.lines ?? SignText.bubbleLines()
            kept = KeptBubble(lines: lines, unit: layout.unit,
                              label: Bubble.label(layout: layout, head: head, lines: lines, opacity: opacity))
        }
        kept.label.center = Bubble.center(layout: layout, head: head)
        kept.label.opacity = opacity
        keptBubble = kept
        return kept.label
    }

    /// The bubble is gone: the next one reads its lines afresh.
    mutating func dropBubble() {
        keptBubble = nil
    }

    /// The sign says something else now: its text is built again.
    mutating func dropSign() {
        keptSign = nil
    }

    /// Drops both kept labels; `signBuilds` keeps counting.
    mutating func reset() {
        keptSign = nil
        keptBubble = nil
    }
}
