# X-mas Time

<p align="center">
  <img src="screenshots/desktop.jpg" width="100%" alt="X-mas Time on a Mac desktop: snow falls, a garland of lights hangs under the menu bar, and a tree, a snowman and a sign that counts 21 days until Christmas stand on a snowdrift">
</p>

<h3 align="center">🎄 Merry Christmas and a Happy New Year! ❄️</h3>

X-mas Time turns your Mac's desktop into a winter scene. Snow falls, a garland of lights hangs under the menu bar, and a snowdrift grows along the bottom of the screen. A tree and a snowman stand in the corner, next to a sign that counts the days to Christmas or New Year. X-mas Time is free and open source under the MIT License, for macOS 26 or later on Apple silicon.

## Features

- Snow with depth and gusts of wind, from **Light** to **Blizzard**. The flakes move out of the pointer's way.
- A snowdrift that grows where the snow lands, and a garland of blinking lights under the menu bar.
- A tree on a snowy hill that gets one ornament a day for the last 24 days before the holiday, and a snowman who watches the pointer and waves.
- A sign that counts down to **Christmas (December 25)** or **New Year (January 1)**. The day after the holiday it starts counting to the next one.
- Fireworks at New Year's midnight, a flare of the tree's star at Christmas midnight, a sleigh every hour and an optional hourly melody.
- Two themes, several displays and ten languages.

## Privacy

X-mas Time works entirely on your Mac.

- **No internet.** The app makes no network connections: it checks for no updates, downloads nothing and sends nothing. The App Sandbox it runs in gives it no network access, and it works the same with Wi-Fi off.
- **No telemetry.** No analytics, no crash reporting of its own, no tracking, no ads and no account.
- **No permissions.** It asks for no Screen Recording, Accessibility, location or any other access.
- **Everything is local.** The snow and the scene are drawn and the melodies are synthesized on your Mac, and the date comes from your Mac's clock. Your settings stay in `~/Library/Containers/pl.winter.time.XmasTime`; move that folder to the Trash along with the app to remove every trace of it.

## Install

Grab the latest `.dmg` from the [Releases](../../releases/latest) page, open it and drag **X-mas Time** onto **Applications**. You need macOS 26 or later on a Mac with Apple silicon (M1 or later).

> **Note:** The app is ad-hoc signed (no Apple Developer account), so macOS Gatekeeper blocks it on first launch. To open it:
>
> 1. Open **X-mas Time** and click **Done** in the dialog.
> 2. Open **System Settings** → **Privacy & Security**, scroll down to **Security** and click **Open Anyway** next to X-mas Time.
>
> Or via Terminal:
>
> ```sh
> xattr -dr com.apple.quarantine "/Applications/X-mas Time.app"
> ```
>
> Since macOS 15, right-click → **Open** no longer gets past Gatekeeper. Each new version is blocked once more, and you can always [build the app yourself](#build-from-source).

To check the download, put `XmasTime-<version>.dmg.sha256` from the same release next to the image and run `shasum -a 256 -c XmasTime-<version>.dmg.sha256`. It prints `OK` when the image is intact.

## Using X-mas Time

- Click the snowflake in the Dock, or press **⌃⌥⌘S** in any app, to switch the snow on or off.
- The snowflake in the menu bar shows the days left. Click it for the menu, **Settings…** and **Quit X-mas Time**.
- The snow pauses by itself while the screen is locked, in Low Power Mode and while the Mac is too hot.

## Build from source

You need Xcode 27 and Homebrew. Then:

```sh
git clone https://github.com/Toni77777/XmasTime.git
cd XmasTime
brew install xcodegen
xcodebuild -downloadComponent MetalToolchain
xcodegen generate
open XmasTime.xcodeproj
```

In Xcode, run the **XmasTime** scheme. Bug reports, translations and new themes are welcome: [CONTRIBUTING.md](CONTRIBUTING.md) explains how.

## License

X-mas Time is released under the MIT License: see [LICENSE](LICENSE).

The melodies are in the public domain: *Jingle Bells* (J. L. Pierpont, 1857), *We Wish You a Merry Christmas* (English traditional), *Deck the Halls* (Welsh traditional) and *Silent Night* (F. X. Gruber, 1818). The artwork, the sounds and the code are original.
