import Foundation

/// Languages whose translations are in the catalog, English aside.
let translatedLanguageCodes: [String] = ["ru", "be", "pl", "de", "nl", "fr", "es", "it", "pt-PT"]

/// Keys whose translation equals the English text on purpose, per language. `status.accessibility` is allowed everywhere.
let sameAsEnglish: [String: Set<String>] = [
    "de": [
        "settings.tab.countdown", // "Countdown" is the word German uses
        "settings.theme.frost", // "Frost" is German as well
        "settings.about.version" // "Version" is German as well, as macOS writes it
    ],
    "nl": [
        "settings.sound.volume" // "Volume" is the Dutch word, as macOS writes it
    ],
    "fr": [
        "settings.about.version", // "Version" is French as well, as macOS writes it
        "settings.sound.volume", // "Volume" is the French word, as macOS writes it
        "preset.blizzard", // "Blizzard" is French as well, the word French Weather uses
        "Blizzard" // the same level in Shortcuts
    ],
    "es": [
        "settings.tab.general", // "General" is the Spanish word, as macOS writes it
        "settings.palette.multi" // "Multicolor" is Spanish as well, as macOS writes it
    ],
    "it": [
        "settings.sound.volume" // "Volume" is the Italian word, as macOS writes it
    ],
    "pt-PT": [
        "settings.sound.volume", // "Volume" is the Portuguese word, as macOS writes it
        "settings.palette.multi" // "Multicolor" is Portuguese as well, as macOS writes it
    ]
]

/// The sign's day count per language, for counts that reach every plural form.
let dayRows: [String: [Int: String]] = [
    "en": [0: "0 days", 1: "1 day", 2: "2 days", 21: "21 days"],
    "ru": [0: "0 дней", 1: "1 день", 2: "2 дня", 4: "4 дня", 5: "5 дней", 11: "11 дней", 12: "12 дней", 21: "21 день", 22: "22 дня", 25: "25 дней",
           101: "101 день", 111: "111 дней", 364: "364 дня"],
    "be": [0: "0 дзён", 1: "1 дзень", 2: "2 дні", 5: "5 дзён", 11: "11 дзён", 21: "21 дзень", 22: "22 дні", 111: "111 дзён", 364: "364 дні"],
    "pl": [0: "0 dni", 1: "1 dzień", 2: "2 dni", 5: "5 dni", 12: "12 dni", 21: "21 dni", 22: "22 dni", 101: "101 dni", 364: "364 dni"],
    "de": [0: "0 Tage", 1: "1 Tag", 2: "2 Tage", 21: "21 Tage"],
    "nl": [0: "0 dagen", 1: "1 dag", 2: "2 dagen", 21: "21 dagen"],
    "fr": [0: "0 jour", 1: "1 jour", 2: "2 jours", 21: "21 jours"],
    "es": [0: "0 días", 1: "1 día", 2: "2 días", 21: "21 días"],
    "it": [0: "0 giorni", 1: "1 giorno", 2: "2 giorni", 21: "21 giorni"],
    "pt-PT": [0: "0 dias", 1: "1 dia", 2: "2 dias", 21: "21 dias"]
]

/// One language's compiled `Localizable.strings` and `.stringsdict`, read from the app's `<language>.lproj`.
struct CompiledStrings {
    let language: String
    /// Keys of the `.stringsdict`.
    let pluralKeys: Set<String>
    private let folder: String?
    private let strings: [String: String]

    init(_ language: String) {
        self.language = language
        let folder = Bundle.main.path(forResource: language, ofType: "lproj")
        self.folder = folder
        strings = folder.flatMap { NSDictionary(contentsOfFile: "\($0)/Localizable.strings") as? [String: String] } ?? [:]
        let plurals = folder.flatMap { NSDictionary(contentsOfFile: "\($0)/Localizable.stringsdict") as? [String: Any] } ?? [:]
        pluralKeys = Set(plurals.keys)
    }

    /// The keys of the two compiled files together; empty when the language has no compiled table.
    var keys: Set<String> { pluralKeys.union(strings.keys) }

    /// The compiled value; nil for a key this language lacks or a plural key.
    func value(_ key: String) -> String? {
        pluralKeys.contains(key) ? nil : strings[key]
    }

    /// `sign.days` for `count`: `String(format:locale:)` with this language's locale over the lproj bundle's format;
    /// empty when the language has no compiled table.
    func days(_ count: Int) -> String {
        guard let folder, let bundle = Bundle(path: folder) else { return "" }
        let format = bundle.localizedString(forKey: "sign.days", value: "", table: "Localizable")
        return String(format: format, locale: Locale(identifier: language), count)
    }
}
