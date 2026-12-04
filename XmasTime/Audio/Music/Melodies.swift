import Foundation

nonisolated extension MelodyID {
    var melody: Melody {
        switch self {
        case .jingleBells: Melody(tempo: 150, notes: Self.jingleBellsNotes)
        case .weWishYouAMerryChristmas: Melody(tempo: 120, notes: Self.weWishYouAMerryChristmasNotes)
        case .deckTheHalls: Melody(tempo: 92, notes: Self.deckTheHallsNotes)
        case .silentNight: Melody(tempo: 138, notes: Self.silentNightNotes)
        }
    }

    private static func line(_ notes: [(Int, Double)]) -> [Note] { notes.map { Note(pitch: $0.0, beats: $0.1) } }

    // "Jingle Bells", James Lord Pierpont, 1857, in C; public domain.
    private static let jingleBellsNotes = line([
        (76, 1), (76, 1), (76, 2),
        (76, 1), (76, 1), (76, 2),
        (76, 1), (79, 1), (72, 1.5), (74, 0.5),
        (76, 4),
        (77, 1), (77, 1), (77, 1.5), (77, 0.5),
        (77, 1), (76, 1), (76, 1), (76, 0.5), (76, 0.5),
        (79, 1), (79, 1), (77, 1), (74, 1),
        (72, 4)
    ])

    // "We Wish You a Merry Christmas", traditional English carol, in G; public domain.
    private static let weWishYouAMerryChristmasNotes = line([
        (74, 1),
        (79, 1), (79, 0.5), (81, 0.5), (79, 0.5), (78, 0.5),
        (76, 1), (76, 1), (76, 1),
        (81, 1), (81, 0.5), (83, 0.5), (81, 0.5), (79, 0.5),
        (78, 1), (74, 1), (74, 1),
        (83, 1), (83, 0.5), (84, 0.5), (83, 0.5), (81, 0.5),
        (79, 1), (76, 1), (74, 0.5), (74, 0.5),
        (76, 1), (81, 1), (78, 1),
        (79, 3)
    ])

    // "Deck the Halls", traditional Welsh melody "Nos Galan", 16th century, in C; public domain.
    private static let deckTheHallsNotes = line([
        (79, 1.5), (77, 0.5), (76, 1), (74, 1),
        (72, 1), (74, 1), (76, 1), (72, 1),
        (74, 0.5), (76, 0.5), (77, 0.5), (74, 0.5), (76, 1.5), (74, 0.5),
        (72, 1), (71, 1), (72, 2)
    ])

    // "Silent Night" ("Stille Nacht"), Franz Xaver Gruber, 1818, in F; public domain.
    private static let silentNightNotes = line([
        (72, 1.5), (74, 0.5), (72, 1),
        (69, 3),
        (72, 1.5), (74, 0.5), (72, 1),
        (69, 3),
        (79, 2), (79, 1),
        (82, 1.5), (79, 0.5), (76, 1),
        (77, 3),
        (81, 3),
        (77, 1), (72, 1), (69, 1),
        (72, 1.5), (70, 0.5), (67, 1),
        (65, 3)
    ])
}
