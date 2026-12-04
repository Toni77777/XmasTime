/// Plays one melody at a time. Each play renders its phrase off the main actor and starts it only if no other play
/// or stop came while it rendered, so two phrases never sound together and a stale render plays nothing.
final class MelodyPlayer {
    private let output: MelodyOutput
    private let render: (MelodyID) async -> [Float]
    /// Advanced by every play and stop; a render, a start or a finished phrase of an older one is ignored.
    private var generation = 0
    /// The output starts in flight. A play stops the output while one runs, so the phrase starting never sounds.
    private var starting = 0

    init(output: MelodyOutput, render: @escaping (MelodyID) async -> [Float] = { await MelodySynth.rendered($0.melody) }) {
        self.output = output
        self.render = render
    }

    /// 0...1; the output's gain is its square, applied at once, also to a phrase playing or starting.
    var volume: Double = 0.5 {
        didSet {
            guard volume != oldValue, isPlaying || starting > 0 else { return }
            output.setGain(gain)
        }
    }

    /// True from a successful start until the phrase finishes or is stopped.
    private(set) var isPlaying = false

    private var gain: Float { Float(volume * volume) }

    /// Stops what plays or starts, then plays `melody` once rendered, unless another play or a stop comes first. At
    /// volume 0 it only stops: nothing is rendered and the output is never woken.
    func play(_ melody: MelodyID) {
        generation += 1
        if isPlaying || starting > 0 {
            output.stop()
            isPlaying = false
        }
        guard volume > 0 else { return }
        let current = generation
        Task { [weak self, render] in
            let samples = await render(melody)
            guard let self, current == generation else { return }
            starting += 1
            let started = await output.play(samples, gain: gain) { [weak self] in
                guard let self, current == generation else { return }
                isPlaying = false
            }
            starting -= 1
            guard current == generation else { return }                    // the stop that came has silenced it
            isPlaying = started
        }
    }

    /// Silences the phrase playing or about to play.
    func stop() {
        generation += 1
        isPlaying = false
        output.stop()
    }

    /// Silences the phrase and waits until the output has stopped.
    func stopAndWait() {
        stop()
        output.flush()
    }
}
