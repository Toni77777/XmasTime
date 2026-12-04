import Foundation

/// Renders a melody as a music box: struck, ringing notes that overlap and add.
nonisolated enum MelodySynth {
    static let sampleRate: Double = 44_100
    /// Seconds a note rings from its start.
    static let ring: Double = 1.6
    static let peak: Float = 0.8

    private static let amplitudes: [Double] = [1, 0.25, 0.08]
    private static let decayTimes: [Double] = [0.5, 0.25, 0.12]
    private static let attack = 0.004
    private static let release = 0.05
    private static let renormalizeEvery = 4096

    /// Mono samples, ceil((duration + ring) × sampleRate) long; the same every time.
    static func render(_ melody: Melody) -> [Float] {
        let count = Int(((melody.duration + ring) * sampleRate).rounded(.up))
        var buffer = [Double](repeating: 0, count: count)
        let noteLength = Int(ring * sampleRate)
        let seconds = 60 / melody.tempo
        let starts = melody.notes.reduce(into: (beats: 0.0, starts: [Int]())) { acc, note in
            acc.starts.append(Int((acc.beats * seconds * sampleRate).rounded()))
            acc.beats += note.beats
        }.starts
        zip(melody.notes, starts).forEach { note, start in
            let length = min(noteLength, count - start)
            let base = 440 * pow(2, Double(note.pitch - 69) / 12)
            amplitudes.indices.forEach { partial in
                addPartial(
                    to: &buffer, from: start, length: length, frequency: base * Double(partial + 1),
                    amplitude: amplitudes[partial], decayTime: decayTimes[partial])
            }
        }
        let largest = buffer.reduce(0) { max($0, abs($1)) }
        guard largest > 0 else { return [Float](repeating: 0, count: count) }
        let scale = Double(peak) / largest
        return buffer.map { Float($0 * scale) }
    }

    /// `render` off the main actor.
    @concurrent static func rendered(_ melody: Melody) async -> [Float] { render(melody) }

    /// Adds one decaying sine to `buffer`, turned by a phasor: one complex multiplication a sample rather than a `sin`.
    private static func addPartial(
        to buffer: inout [Double], from start: Int, length: Int, frequency: Double, amplitude: Double, decayTime: Double) {
        let step = 2 * Double.pi * frequency / sampleRate
        let (stepRe, stepIm) = (cos(step), sin(step))
        let decay = exp(-1 / (decayTime * sampleRate))
        let attackSamples = attack * sampleRate
        let fadeStart = Int((ring - release) * sampleRate)
        let fadeSamples = release * sampleRate
        var (re, im) = (1.0, 0.0)
        var envelope = amplitude
        for i in 0..<length {
            var gain = envelope
            if Double(i) < attackSamples { gain *= Double(i) / attackSamples }
            if i >= fadeStart { gain *= max(0, Double(Int(ring * sampleRate) - i) / fadeSamples) }
            buffer[start + i] += gain * im
            (re, im) = (re * stepRe - im * stepIm, re * stepIm + im * stepRe)
            envelope *= decay
            if i % renormalizeEvery == renormalizeEvery - 1 {
                let norm = 1 / (re * re + im * im).squareRoot()
                (re, im) = (re * norm, im * norm)
            }
        }
    }
}
