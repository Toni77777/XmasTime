# localization Specification

## Purpose

The app speaks ten languages and follows the Mac's language. This spec lists the languages and the rules that every translation follows. It also says how a translation is added or fixed.

## Requirements

### Requirement: Ten languages

The app MUST offer exactly ten languages: **English**, **Russian**, **Belarusian**, **Polish**, **German**, **Dutch**, **French**, **Spanish**, **Italian** and **Portuguese (Portugal)**. English is the base language. Every other language MUST translate every text in the app.

#### Scenario: Every text translated

- **WHEN** the app runs in any of the ten languages
- **THEN** the menus, the settings window, the Shortcuts actions, the sign and the snowman's bubble are all in that language

#### Scenario: Belarusian

- **WHEN** the app runs in Belarusian
- **THEN** the app's own menus and texts are in Belarusian
- **AND** the menu items that macOS adds, such as **Services**, are in another language, because macOS has no Belarusian

### Requirement: The app follows the Mac's language

The app MUST use the first language in the Mac's list of preferred languages that the app speaks. A regional variant MUST use its language. For example, Portuguese (Brazil) gives Portuguese (Portugal), and German (Austria) gives German. When no language in the list matches, the app MUST use English.

#### Scenario: Brazilian Portuguese

- **WHEN** the Mac's first language is Portuguese (Brazil)
- **THEN** the app is in Portuguese (Portugal)

#### Scenario: Next language in the list

- **WHEN** the Mac's languages are Ukrainian, then Russian
- **THEN** the app is in Russian

#### Scenario: No match

- **WHEN** the Mac's only language is Japanese
- **THEN** the app is in English

#### Scenario: One launch in another language

- **WHEN** the user opens the app with `-AppleLanguages "(pl)"`
- **THEN** the app is in Polish for that launch

### Requirement: One string catalog

Every text the user sees MUST come from one string catalog. The catalog MUST hold each text in all ten languages. This covers the menus, the settings window, the Shortcuts actions, the sign, the greetings and the snowman's bubble. Today the catalog holds 101 texts.

#### Scenario: A new text

- **WHEN** a developer adds a text to the app
- **THEN** the text needs its English value and all nine translations in the same change
- **AND** the tests fail when one translation is missing

### Requirement: Plural forms of the day count

The day count on the sign MUST use the plural forms of each language. Russian, Belarusian and Polish MUST have the forms "one", "few", "many" and "other". The other languages MUST have the forms "one" and "other".

#### Scenario: Russian

- **WHEN** the app runs in Russian
- **THEN** the sign shows «1 день», «2 дня», «5 дней», «21 день», «22 дня» and «111 дней» for these counts

#### Scenario: Polish

- **WHEN** the app runs in Polish
- **THEN** the sign shows «1 dzień», «2 dni», «5 dni» and «22 dni» for these counts

#### Scenario: English and French

- **WHEN** the count is 0, 1 or 2
- **THEN** English shows "0 days", "1 day" and "2 days"
- **AND** French shows «0 jour», «1 jour» and «2 jours»

### Requirement: macOS writes the dates

The dates in the holiday names MUST come from macOS, not from a translator. When the Mac's language is the app's language, the date MUST follow the Mac's region format. Otherwise, it MUST follow the format of the app's language.

#### Scenario: English in the United States

- **WHEN** the Mac is in English with the United States region
- **THEN** the holidays read **Christmas (December 25)** and **New Year (January 1)**

#### Scenario: Russian

- **WHEN** the app runs in Russian
- **THEN** the holidays read «Рождество (25 декабря)» and «Новый год (1 января)»

### Requirement: Placeholders and names stay

A translation MUST keep every placeholder of the English text: `%@`, `%lld` and `${intensity}`. It MUST keep these names in English: X-mas Time, Dock, GitHub, MIT and ⌃⌥⌘S.

#### Scenario: Version line

- **WHEN** a translator translates "Version %@ (%@)"
- **THEN** the translation still holds two `%@`

#### Scenario: The bubble

- **WHEN** a translator translates the snowman's bubble
- **THEN** the word Dock stays as it is

### Requirement: No copy of English by mistake

A translation MUST NOT equal the English text, except on purpose. Each such case MUST be on that language's list of allowed copies, with a reason. For example, German uses "Frost" and French uses "Volume". The accessibility name of the menu bar snowflake, "X-mas Time", is the same in every language.

#### Scenario: Forgotten translation

- **WHEN** a Dutch value is the same as the English value
- **AND** it is not on the Dutch list of allowed copies
- **THEN** the tests fail

### Requirement: Line breaks

The snowman's bubble MUST have exactly three lines in every language. A greeting on the sign MUST have one or two lines. Every other text MUST have no line break.

#### Scenario: Polish New Year greeting

- **WHEN** the app runs in Polish
- **AND** the holiday is **New Year (January 1)**
- **AND** the date is January 1
- **THEN** the sign shows «Szczęśliwego» and «Nowego Roku!» on two lines

### Requirement: The sign and the bubble fit

In every language, each line on the sign and in the bubble MUST fit at 0.9 of its size or larger. The check covers the day counts 1, 2, 5, 22, 25 and 366, both "until" lines, both greetings and the bubble. Every character in these texts MUST exist in the sign's font, which is the system font.

#### Scenario: A long translation

- **WHEN** a translation makes a sign line too wide to fit at 0.9 of its size
- **THEN** the tests fail and name the language and the line

### Requirement: The same words in Shortcuts and menus

These words MUST read the same in Shortcuts as in the menus and the settings window, in every language: **Light**, **Moderate**, **Heavy**, **Blizzard**, **Turn Snow On**, **Turn Snow Off**, **Snow Intensity** and **Intensity**.

#### Scenario: German intensity

- **WHEN** the user sets the intensity in Shortcuts in German
- **THEN** the four intensity names are the same as in the German menus

### Requirement: The style of translations

A translation MUST use the words that macOS itself uses in that language, such as the names of menus and System Settings. The snowman MUST speak informally to the user.

#### Scenario: Russian menu bar

- **WHEN** a Russian text names the menu bar
- **THEN** it says «строка меню», as macOS does

### Requirement: How a translation is added or fixed

A translation MUST be changed in the string catalog, in Xcode's catalog editor or as text. As text, the file MUST stay in Xcode's own format, so a later save in Xcode changes only what changed. A changed value keeps the state "translated". A new language MUST start with an issue. It needs every text, its plural forms and the fit on the sign and in the bubble.

#### Scenario: Fix a word

- **WHEN** a native speaker fixes one Polish word
- **THEN** only that value changes in the catalog
- **AND** the tests still pass

### Requirement: Tests run in English

The tests MUST run in English, whatever the Mac's language is. They MUST check every other language from the built app.

#### Scenario: Mac in Polish

- **WHEN** a developer on a Mac in Polish runs the tests
- **THEN** the app under test is in English
- **AND** the tests check all nine translations
