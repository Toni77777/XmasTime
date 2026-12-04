import CoreText
import Foundation
import simd
import Testing
@testable import XmasTime

@Test func theTestsRunInEnglish() {
    #expect(Bundle.main.preferredLocalizations.first == "en")
}
@Test func theAppSpeaksTenLanguages() {
    #expect(Set(Bundle.main.localizations).subtracting(["Base"]) == ["en", "ru", "be", "pl", "de", "nl", "fr", "es", "it", "pt-PT"])
    #expect(Set(translatedLanguageCodes) == Set(Bundle.main.localizations).subtracting(["Base", "en"]))
}
@Test func regionalVariantsFindTheirLanguage() {
    func pick(_ preferences: [String]) -> String? { Bundle.preferredLocalizations(from: Bundle.main.localizations, forPreferences: preferences).first }
    #expect(pick(["pt-BR"]) == "pt-PT" && pick(["de-AT"]) == "de" && pick(["es-MX"]) == "es" && pick(["fr-CA"]) == "fr")
    #expect(pick(["nl-BE"]) == "nl" && pick(["be-BY"]) == "be" && pick(["uk-UA", "ru-UA"]) == "ru" && pick(["ja-JP"]) == "en")
}
@Test func everyLanguageTranslatesEveryKey() {
    let english = CompiledStrings("en")
    #expect(english.keys.contains("sign.days") && english.keys.count > 90)
    translatedLanguageCodes.forEach { code in
        let strings = CompiledStrings(code), allowed = (sameAsEnglish[code] ?? []).union(["status.accessibility"])
        #expect(english.keys.subtracting(strings.keys).isEmpty, "\(code) lacks \(english.keys.subtracting(strings.keys).sorted())")
        let copied = english.keys.subtracting(english.pluralKeys).filter { strings.value($0) == english.value($0) && !allowed.contains($0) }
        #expect(copied.isEmpty, "\(code) copies English for \(copied.sorted())")
        let stale = (sameAsEnglish[code] ?? []).filter { strings.value($0) != english.value($0) }
        #expect(stale.isEmpty, "\(code) no longer equals English for \(stale.sorted())")
        #expect(strings.days(5) != english.days(5), "\(code) copies the English day count")
    }
}
@Test func placeholdersSurviveTranslation() {
    func placeholders(_ text: String?) -> [String] { (text ?? "").matches(of: /%(lld|ld|d|@)|\$\{\w+\}/).map { String($0.output.0) }.sorted() }
    let english = CompiledStrings("en")
    translatedLanguageCodes.forEach { code in
        let strings = CompiledStrings(code)
        let broken = english.keys.filter { placeholders(strings.value($0)) != placeholders(english.value($0)) }
        #expect(broken.isEmpty, "\(code): \(broken.sorted())")
    }
}
@Test func namesStayInEnglish() {
    let english = CompiledStrings("en"), names = ["X-mas Time", "Dock", "GitHub", "MIT", "⌃⌥⌘S"]
    translatedLanguageCodes.forEach { code in
        let strings = CompiledStrings(code)
        let lost = english.keys.flatMap { key in
            names.filter { english.value(key)?.contains($0) == true && strings.value(key)?.contains($0) != true }.map { "\(key): \($0)" }
        }
        #expect(lost.isEmpty, "\(code): \(lost.sorted())")
    }
}
@Test func lineBreaksStayWhereTheTextIsDrawn() {
    (["en"] + translatedLanguageCodes).forEach { code in
        let strings = CompiledStrings(code)
        strings.keys.forEach { key in
            let breaks = strings.value(key)?.filter { $0 == "\n" }.count ?? 0
            let allowed = key == "bubble.firstRun" ? 2...2 : key.hasPrefix("greeting.") ? 0...1 : 0...0
            #expect(allowed.contains(breaks), "\(code) \(key): \(breaks) line breaks")
        }
    }
}
@Test func daysTakeEachLanguagesPluralForms() {
    #expect(Set(dayRows.keys) == Set(["en"] + translatedLanguageCodes))
    dayRows.forEach { code, rows in
        let strings = CompiledStrings(code)
        rows.forEach { count, text in #expect(strings.days(count) == text, "\(code) \(count)") }
    }
}
@Test func theSignAndTheBubbleFitInEveryLanguage() {
    let layout = SceneLayout(size: SIMD2(1512, 945)), look = SignLook(tilt: 0, text: SIMD4(1, 1, 1, 1), shadow: SIMD4(0, 0, 0, 0.6))
    (["en"] + translatedLanguageCodes).forEach { code in
        let s = CompiledStrings(code), subtitles = ["sign.untilChristmas", "sign.untilNewYear"].compactMap(s.value)
        let counted = [1, 2, 5, 22, 25, 366].flatMap { n in subtitles.map { SignMessage(title: s.days(n), subtitle: $0) } }
        let greetings = ["greeting.christmas", "greeting.newYear"].compactMap(s.value).map { SignMessage(title: $0, subtitle: nil) }
        let bubble = Bubble.label(layout: layout, head: SIMD2(1300, 800), lines: (s.value("bubble.firstRun") ?? "").components(separatedBy: "\n"), opacity: 1)
        ((counted + greetings).map { Sign.label($0, center: SIMD2(700, 600), layout: layout, look: look) } + [bubble]).forEach { label in
            label.content.lines.forEach { line in
                let share = TextRaster.fittedSize(of: line, width: label.content.size.x) / line.style.size
                #expect(share >= 0.9, "\(code): \"\(line.text)\" fits at \(share)")
            }
        }
    }
}
@Test func everyCharacterHasAGlyph() {
    let font = TextRaster.font(size: 20, weight: 0.4)
    (["en"] + translatedLanguageCodes).forEach { code in
        let s = CompiledStrings(code)
        let text = (["bubble.firstRun", "greeting.christmas", "greeting.newYear", "sign.untilChristmas", "sign.untilNewYear"].compactMap(s.value) + [s.days(5), s.days(22)]).joined()
        let missing = Set(text.unicodeScalars.filter { $0 != "\n" }).filter { scalar in
            let units = Array(String(scalar).utf16)
            var glyphs = [CGGlyph](repeating: 0, count: units.count)
            return !CTFontGetGlyphsForCharacters(font, units, &glyphs, units.count)
        }
        #expect(missing.isEmpty, "\(code): \(missing)")
    }
}
@Test func intensitiesReadTheSameInShortcutsAndMenus() {
    let twins = [("Light", "preset.light"), ("Moderate", "preset.moderate"), ("Heavy", "preset.heavy"), ("Blizzard", "preset.blizzard"),
                 ("Turn Snow On", "menu.turnSnowOn"), ("Turn Snow Off", "menu.turnSnowOff"), ("Snow Intensity", "menu.snowIntensity"),
                 ("Intensity", "settings.snow.intensity")]
    (["en"] + translatedLanguageCodes).forEach { code in
        let s = CompiledStrings(code)
        twins.forEach { #expect(s.value($0) == s.value($1), "\(code): \($0)") }
    }
}
@Test func russianKeepsTheDesignsWords() {
    let ru = CompiledStrings("ru")
    let expected = ["greeting.christmas": "С Рождеством!", "greeting.newYear": "С Новым годом!", "sign.untilChristmas": "до Рождества",
                    "sign.untilNewYear": "до Нового года", "pause.lowPowerMode": "Пауза: режим энергосбережения",
                    "menu.turnSnowOn": "Включить снег", "menu.turnSnowOff": "Выключить снег", "Toggle Snow": "Переключить снег",
                    "Set Snow Intensity": "Задать интенсивность", "menu.treeAndSnowman": "Снеговик и ёлка",
                    "settings.scene.treeAndSnowman": "Ёлка и снеговик", "preset.light": "Редкий", "preset.moderate": "Умеренный",
                    "preset.heavy": "Сильный", "preset.blizzard": "Метель", "settings.theme.classic": "Классика", "menu.settings": "Настройки…"]
    expected.forEach { key, text in #expect(ru.value(key) == text, "\(key)") }
    #expect(ru.value("bubble.firstRun")?.replacingOccurrences(of: "\n", with: " ") == "Привет! Кликни снежинку в Dock, чтобы выключить снег.")
    #expect(String(format: ru.value("settings.holiday.christmas") ?? "", Holiday.christmas.dayText(locale: Locale(identifier: "ru"))) == "Рождество (25 декабря)")
}
@Test func polishWishesAHappyNewYearOnTwoLines() {
    #expect(CompiledStrings("pl").value("greeting.newYear") == "Szczęśliwego\nNowego Roku!")
}
