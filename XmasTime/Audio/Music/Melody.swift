import Foundation

/// One note of a melody.
nonisolated struct Note: Equatable {
    /// MIDI note number; 69 is A4, 440 Hz.
    var pitch: Int
    var beats: Double
}

/// A single line of notes played one after the other.
nonisolated struct Melody: Equatable {
    /// Beats per minute.
    var tempo: Double
    var notes: [Note]

    /// Seconds from the first note's start to the end of the last note's beats.
    var duration: Double { notes.map(\.beats).reduce(0, +) * 60 / tempo }
}

/// The melodies the hourly chime rotates through.
nonisolated enum MelodyID: CaseIterable {
    case jingleBells
    case weWishYouAMerryChristmas
    case deckTheHalls
    case silentNight

    /// The melody that plays at `hour`, rotating through all of them.
    static func forHour(_ hour: Int) -> MelodyID { allCases[hour % allCases.count] }

    /// The following case; after the last, the first.
    var next: MelodyID { MelodyID.allCases[(MelodyID.allCases.firstIndex(of: self)! + 1) % MelodyID.allCases.count] }
}
