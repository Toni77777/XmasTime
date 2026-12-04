import Foundation

/// The locale dates are written in, so a date reads in the language of the sentence around it.
nonisolated enum DisplayLocale {
    /// `current` when its language is `localization`'s language, otherwise the locale of `localization` itself.
    static func matching(localization: String, current: Locale) -> Locale {
        let app = Locale(identifier: localization)
        return current.language.languageCode == app.language.languageCode ? current : app
    }

    /// `matching(localization: Bundle.main.preferredLocalizations.first ?? "en", current: .current)`.
    static var app: Locale {
        matching(localization: Bundle.main.preferredLocalizations.first ?? "en", current: .current)
    }
}
