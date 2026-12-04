import Testing
@testable import XmasTime

@Test func everyMelodyLastsEightToFifteenSeconds() {
    let beats: [MelodyID: Double] = [.jingleBells: 32, .weWishYouAMerryChristmas: 25, .deckTheHalls: 16, .silentNight: 33]
    MelodyID.allCases.forEach { id in
        let m = id.melody
        #expect(m.notes.map(\.beats).reduce(0, +) == beats[id] && (8...15).contains(m.duration), "\(id)")
        #expect(!m.notes.isEmpty && m.notes.allSatisfy { (60...90).contains($0.pitch) && $0.beats > 0 }, "\(id)")
    }
}
@Test func theMelodiesBeginAndEndAsWritten() {
    #expect(MelodyID.allCases.map { $0.melody.notes.first?.pitch } == [76, 74, 79, 72])
    #expect(MelodyID.allCases.map { $0.melody.notes.last?.pitch } == [72, 79, 72, 65])
}
@Test func melodiesRotateByTheHour() {
    #expect(MelodyID.forHour(0) == .jingleBells && MelodyID.forHour(13) == .weWishYouAMerryChristmas)
    #expect(MelodyID.forHour(14) == .deckTheHalls && MelodyID.forHour(23) == .silentNight)
    #expect(MelodyID.silentNight.next == .jingleBells && MelodyID.jingleBells.next == .weWishYouAMerryChristmas)
}
@Test func renderingIsRepeatableAndPeaksAtFourFifths() {
    let m = MelodyID.deckTheHalls.melody
    let a = MelodySynth.render(m), b = MelodySynth.render(m)
    #expect(a == b && a.count == Int(((m.duration + MelodySynth.ring) * MelodySynth.sampleRate).rounded(.up)))
    #expect(abs((a.map(abs).max() ?? 0) - MelodySynth.peak) < 0.001 && abs(a.last ?? 1) < 0.001)
}
@Test func aNoteSoundsAtItsPitch() {
    let samples = MelodySynth.render(Melody(tempo: 60, notes: [Note(pitch: 69, beats: 1)]))
    let window = Array(samples[441..<22_491])                               // 0.01 s to 0.51 s
    let crossings = zip(window, window.dropFirst()).filter { ($0 < 0) != ($1 < 0) }.count
    #expect(abs(crossings - 440) <= 2)                                     // 440 Hz crosses zero twice a period
}
@Test func notesStartOnTheBeat() {
    let samples = MelodySynth.render(Melody(tempo: 120, notes: [Note(pitch: 72, beats: 1), Note(pitch: 79, beats: 1)]))
    func energy(_ from: Int) -> Float { samples[from..<(from + 441)].reduce(0) { $0 + $1 * $1 } }
    #expect(energy(22_270) > 1.5 * energy(21_389))                         // 10 ms after the second beat at 0.5 s, against 10 ms before
}
@Test func renderingOffTheMainActorGivesTheSameSamples() async {
    let m = MelodyID.jingleBells.melody
    #expect(await MelodySynth.rendered(m) == MelodySynth.render(m))
}
