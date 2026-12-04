@testable import XmasTime

/// An output a test drives: it records what it is asked and finishes a phrase when told.
final class FakeOutput: MelodyOutput {
    var refuses = false
    /// When set, each start waits until the test opens it, oldest first.
    var holdsStarts = false
    /// The sample counts of the phrases started, in order, including one that a stop silenced while it started.
    private(set) var played: [Int] = []
    /// Every gain given, at play and after.
    private(set) var gains: [Float] = []
    private(set) var stops = 0
    /// The starts refused while `refuses`.
    private(set) var refusals = 0
    /// The most phrases ever sounding at once.
    private(set) var mostSounding = 0
    /// The `finished` of each phrase sounding, oldest first.
    private var sounding: [() -> Void] = []
    private var held: [CheckedContinuation<Void, Never>] = []
    /// The starts waiting to be opened.
    var startsWaiting: Int { held.count }

    /// Like the engine, a stop that comes while the start waits runs after it: the phrase starts, then falls silent.
    func play(_ samples: [Float], gain: Float, finished: @escaping () -> Void) async -> Bool {
        let stopsBefore = stops
        if holdsStarts { await withCheckedContinuation { held.append($0) } }
        guard !refuses else { refusals += 1; return false }
        played.append(samples.count); gains.append(gain)
        guard stops == stopsBefore else { return true }
        sounding.append(finished)
        mostSounding = max(mostSounding, sounding.count)
        return true
    }
    func openStart() { if !held.isEmpty { held.removeFirst().resume() } }
    func setGain(_ gain: Float) { gains.append(gain) }
    func stop() { stops += 1; sounding.removeAll() }
    func flush() {}
    /// The phrase playing ends and its `finished` is called.
    func finish() { if !sounding.isEmpty { sounding.removeFirst()() } }
}

/// A render each call of which waits until the test releases it, oldest first.
final class HeldRender {
    private var held: [CheckedContinuation<Void, Never>] = []
    /// The renders waiting to be released.
    var waiting: Int { held.count }
    /// Resumes with countFor(melody) zeros when released.
    func render(_ melody: MelodyID) async -> [Float] {
        await withCheckedContinuation { held.append($0) }
        return [Float](repeating: 0, count: countFor(melody))
    }
    func release() { if !held.isEmpty { held.removeFirst().resume() } }
}

/// A distinct length for each melody, so a FakeOutput's `played` tells which one played: its index in allCases + 1.
func countFor(_ melody: MelodyID) -> Int { MelodyID.allCases.firstIndex(of: melody)! + 1 }

/// A player whose render returns countFor(melody) zeros at once.
func quickPlayer(_ output: FakeOutput) -> MelodyPlayer {
    MelodyPlayer(output: output) { [Float](repeating: 0, count: countFor($0)) }
}
