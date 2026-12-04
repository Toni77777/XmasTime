/// Where a player's samples go.
protocol MelodyOutput: AnyObject {
    /// Plays mono samples at MelodySynth.sampleRate at `gain`, and calls `finished` once, on the main actor, when they
    /// have played. The start happens off the main actor: the caller is suspended, not blocked. Returns false, and
    /// never calls `finished`, when no output could start. A stop called while this is suspended silences the phrase,
    /// whatever this returns, and its `finished` is never called.
    func play(_ samples: [Float], gain: Float, finished: @escaping () -> Void) async -> Bool
    /// Applies at once, also to a phrase starting.
    func setGain(_ gain: Float)
    /// Stops at once and releases the audio hardware; the pending `finished` is dropped. Never waits.
    func stop()
    /// Waits until every stop asked for has taken effect.
    func flush()
}
