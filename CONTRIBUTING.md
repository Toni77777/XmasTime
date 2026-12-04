# Contributing to X-mas Time

Thank you for helping. A few ground rules keep the app small and safe:

- Everything in the repository is in English, except the translations in the string catalog.
- The app uses no network, asks for no permissions and has no third-party dependencies. Please do not add any.
- The only pictures in the repository are the ones README shows: `screenshots/demo.gif` and `screenshots/desktop.jpg`. Other pictures belong in a pull request's description.
- Open an issue before a large change, so we can agree on it before you spend the time.
- What the app does is written down in `openspec/specs/`. A change to what the app does changes the spec too.

## Build

You need Xcode 27 and Homebrew.

```sh
brew install xcodegen swiftformat swiftlint
xcodebuild -downloadComponent MetalToolchain   # the shaders need it
xcodegen generate
```

The `.xcodeproj` is generated and git-ignored. Run `xcodegen generate` again after you add or remove a file. Open `XmasTime.xcodeproj` and run the **XmasTime** scheme.

These launch arguments help when you look at a change. Pass them with `open -n <path to the app> --args …`, for example `open -n XmasTime.app --args -theme frost -corner left`. In Xcode, Product > Show Build Folder in Finder leads to the built app, or you can set the arguments in the scheme's Run > Arguments instead:

- `-preset blizzard`: the snow intensity (`light`, `moderate`, `heavy` or `blizzard`).
- `-theme frost`: the scene's theme.
- `-corner left`: the corner the tree and snowman stand in.
- `-holiday newYear`: the holiday the sign counts to (`christmas` or `newYear`).
- `-fakeDate 2026-12-24T12:00:00`: the date the app believes it is, in local time.
- `-bubbleShown NO`: shows the snowman's first-launch bubble again.
- `-AppleLanguages "(pl)"`: the app's language.

## Project layout

- `XmasTime/App`: the application, in `Lifecycle` (the delegate, its state and the launch shows), `Menus` (the menus, their action protocols and shared titles), `MenuBar` (the status item and its icon), `Dock`, `System` (the shortcut and Open at Login) and `Intents` (the App Intents).
- `XmasTime/Overlay`: the windows that hold the snow, in `Controller`, `Windows` (the window, its layer, plan and screen geometry), `Pause`, `Reveal` (the reveal timeline) and `View` (the Metal view and the pure `ScreenScene` it draws).
- `XmasTime/Render`: Metal. Turns shapes into frames, in `Pipeline` (pipelines, shaders, buffers and the renderer), `Snow` (flakes and the drift mesh), `Shapes` (meshes, vertices and paints) and `Text` (rasterized labels and their textures).
- `XmasTime/Snow`: the snowfall and the drift, as plain simulation.
- `XmasTime/Scene`: the tree, snowman, sign, gifts, fireworks and sleigh, as shapes and their timing, in `Director` (state, events, labels and cache), `Layout` (paths and meshes), `Figures` (the still characters and decorations) and `Shows` (fireworks, star flare and sleigh).
- `XmasTime/Countdown`: the holidays, the date maths, the local time and the sign's text.
- `XmasTime/Audio`: the melodies and the synthesizer that plays them, in `Music` (the pure melodies, schedule and synth) and `Playback` (the engine output, the player, the hourly melody and the gate and controller that decide when a melody sounds).
- `XmasTime/Themes`: the looks of the scene.
- `XmasTime/Settings`: the settings window and `AppSettings`, with the window's panes in `Panes`.
- `XmasTime/Concurrency`: `RepeatingTask` and `NotificationCenter.follow`.
- `XmasTime/Resources`: the Info.plist, the string catalog and the app icon.
- `XmasTimeTests`: the tests, in folders that mirror the app's, with shared helpers in `Support` and whole-module checks in `Project`.
- `scripts/`: the disk image scripts.
- `.github/`: the CI and release workflows.
- `openspec/`: the specs and the change proposals (see [Specs](#specs)).
- `.claude/`: OpenSpec's commands and skills for Claude Code.

The rule: logic in `Snow`, `Scene`, `Countdown`, `Themes`, `Audio/Music` and `Overlay/View/ScreenScene.swift` never imports AppKit or Metal. `Render` turns shapes into frames; `Overlay` and `App` connect them to the system.

## Tests

```sh
xcodegen generate && xcodebuild test -project XmasTime.xcodeproj -scheme XmasTime -destination 'platform=macOS,arch=arm64'
```

The tests use Swift Testing. The scheme runs them in English, whatever your Mac's language is. To run one test:

```sh
xcodebuild test -project XmasTime.xcodeproj -scheme XmasTime -destination 'platform=macOS,arch=arm64' -only-testing:'XmasTimeTests/everyThemeHasItsCounts()'
```

- The GPU tests need Metal.
- Tests that touch `UserDefaults` use `TestDefaults`, never the app's real domain. Tests never read the Mac's own power, lock, motion or Space state except the sandbox checks marked `.notOnCI`, and never make a sound.
- `.notOnCI("reason")` is only for a test whose verdict depends on the Mac it runs on. CI's virtual Mac skips it (the log shows `Test <name>() skipped: "<reason>"`) and every other Mac runs it. It is never a way to quiet a failing test.
- The `com.apple.linkd` lines in the test log are App Intents noise, not failures.

## Specs

The specs say what the app does. They use the [OpenSpec](https://openspec.dev/) format. There is one folder for each capability in `openspec/specs/`, for example `snowfall` or `countdown`. Each requirement has scenarios with **WHEN** and **THEN**.

The specs are in simple English (level A2): short sentences and common words. `openspec/config.yaml` has the rules.

A small fix changes the code, the tests and the spec in one pull request. A larger change starts with a proposal:

1. Install OpenSpec: `npm install -g @fission-ai/openspec` or `brew install openspec`.
2. Create the proposal with `openspec new change <name>`, or with `/opsx:propose` in Claude Code. It goes into `openspec/changes/<name>/`: `proposal.md` (why and what), `design.md` (how), `tasks.md` (the steps) and the spec changes.
3. Check it:
   ```sh
   openspec validate --all --strict
   ```
4. Build it from `tasks.md`, or with `/opsx:apply` in Claude Code.
5. When the change is merged, archive it with `openspec archive <name>`. This moves the proposal into `openspec/changes/archive/` and writes its spec changes into `openspec/specs/`.

## Formatting and linting

```sh
swiftformat --lint .   # swiftformat . fixes what it can
swiftlint --strict
```

CI runs both, and both must report nothing.

## House rules

- Pure code is `nonisolated`, because the project's default isolation is the main actor. Nested types do not repeat it, extensions say `nonisolated extension`, and `XmasTimeTests/Project/IsolationTests.swift` pins it.
- Loops are written with `forEach`, except per-frame loops (Snow, Scene, Render, figure tessellation, the synthesizer's sample loops) and loops that await, break or continue.
- One enum case per line.
- Repeating work and observers use `RepeatingTask` and `NotificationCenter.follow`, never `Timer` or selector-based observers. Menu item actions use selectors, as AppKit requires.
- No allocation or closure inside per-vertex loops, and nothing async on the frame path.
- Every user-visible string is in the catalog in all ten languages: through `String(localized:defaultValue:comment:)` in the app, and as `LocalizedStringResource` literals in the App Intents.
- Settings live in `AppSettings`, stored under the property's name.
- Comments say why, not the history.
- A commit message is one English sentence in the imperative ("Calm the scene when Reduce Motion is on").

## Add a theme

1. Write an enum without cases in `XmasTime/Themes/`, in a file of its own, conforming to `SceneTheme`. Read its doc comment for units, axes and anchors. Every member is a computed `static var`. Use paths and paints only (solid, linear, radial): no shaders, no images.
2. Add a case to `ThemeID` and its arm in `ThemeID.theme`.
3. Add a title in `ScenePane.swift`'s `ThemeID` extension, with the key `settings.theme.<name>` in all ten languages.
4. Run the tests:
   - `everyThemeStaysInsideTheFootprint` (failures name the theme and the figure);
   - `everyFigureReadsOnWhiteAndOnBlack` (contrast of at least 3 on white and on black);
   - `everyThemeHasItsCounts`;
   - `everyThemesSignSnowRestsOnItsBoard`;
   - `bulbGlassKeepsItsVertexCountAtEveryScreenHeight`;
   - `theWholeSceneStaysWithinItsVertexBudget`;
   - `everyNewStringIsInTheCatalog`, which requires `settings.theme.<name>`.
5. Look at it with `-theme <name>` in Light and Dark appearance, in both corners, and with `-fakeDate 2026-12-24T12:00:00` for every ornament and gift. No test pins Classic's look, so check by eye that your change left it as it was.
6. The light pattern and palette stay the user's choice.

## Add or fix a translation

The strings live in `XmasTime/Resources/Localizable.xcstrings`. English is the base. The language codes are `en ru be pl de nl fr es it pt-PT`.

Edit it in Xcode's catalog editor or as text. The file is kept in Xcode's own format: 2-space JSON with `" : "` after each key, and keys in case-insensitive order. As text, change the language's `stringUnit` value, keep its `"state" : "translated"` and keep that format, so a later save in Xcode changes only what you changed. Xcode finds every key in the code, so a key it marks as not found is no longer used.

Rules:

- Keep `%@`, `%lld` and `${intensity}`.
- Plural forms are one, few, many and other for ru, be and pl, and one and other for the rest.
- Never translate X-mas Time, Dock, GitHub, MIT or ⌃⌥⌘S.
- The snowman speaks informally.
- Use macOS's own terms in your language.
- The sign's lines must fit at 0.9 of their size, a greeting may hold one line break, the bubble is exactly three lines, and every character must be in the sign's font.

The checks are `everyLanguageTranslatesEveryKey`, `placeholdersSurviveTranslation`, `theSignAndTheBubbleFitInEveryLanguage` and `everyCharacterHasAGlyph`. A value that is the same as English on purpose goes on that language's `sameAsEnglish` list in `XmasTimeTests/Support/LocalizationTestSupport.swift`.

Look at it with `-AppleLanguages "(<code>)"`, plus `-fakeDate`, `-holiday newYear` or `-bubbleShown NO` to see the sign, the greeting and the bubble.

A new language starts with an issue. It needs every key, an entry in `translatedLanguageCodes`, its plural forms and the fit. A pull request that adds a string but cannot translate it should say so.

## Send a pull request

- Work on a branch, and run the full gate locally: the tests, `swiftformat --lint .` and `swiftlint --strict`.
- If the change changes what the app does, update the spec in `openspec/specs/` and run `openspec validate --all --strict`.
- Describe what you looked at by eye, because the scene's look is not tested automatically.
- Put pictures in the pull request's description, not in the repository.

## Releasing

For the maintainer.

1. Set `MARKETING_VERSION` and `CURRENT_PROJECT_VERSION` in `project.yml`.
2. Merge to `main` with CI green.
3. Optional: in Actions, choose **Release** > **Run workflow**, then download the `XmasTime-dmg` artifact and open the image.
4. Tag and push:
   ```sh
   git tag -a v<version> -m "X-mas Time <version>"
   git push origin v<version>
   ```
5. The workflow attaches the image and its checksum to a draft release. Download the image from the draft, install it as [README](README.md#install) says, check the app, edit the notes and publish.
6. The local equivalent of the workflow is `scripts/make-dmg.sh --tag v<version>`. It writes `dist/XmasTime-<version>.dmg` and its `.sha256`, then runs `scripts/check-dmg.sh` on them.
7. If the scene looks different, replace README's pictures. `screenshots/desktop.jpg` is a full-screen screenshot: a JPEG, 2400 pixels wide. `screenshots/demo.gif` is a short screen recording: a looping GIF, 960 pixels wide, 12 frames a second, under 8 MB.
8. If the repository moves to another owner or name, update `AboutInfo.sourceURL`, `theAboutPaneNamesTheVersionAndTheSource` in `SettingsWindowTests`, README's clone line, and the README link in the release notes that `.github/workflows/release.yml` writes.
