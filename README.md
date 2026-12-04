# X-mas Time

<p align="center">
  <img src="screenshots/demo.gif" width="100%" alt="X-mas Time on a Mac desktop: snow falls, Santa's sleigh flies across the sky, a garland of lights blinks under the menu bar, and a tree, a snowman and a sign that counts 21 days until Christmas stand on a snowdrift">
</p>

<h3 align="center">🎄 Merry Christmas and a Happy New Year! ❄️</h3>

<p align="center">
  <a href="https://github.com/Toni77777/XmasTime/releases/latest"><b>⬇️ Download the latest version</b></a>
  &nbsp;·&nbsp;
  <a href="#install"><b>📖 How to install</b></a>
</p>

X-mas Time turns your Mac's desktop into a winter scene. Snow falls, a garland of lights hangs under the menu bar, and a snowdrift grows along the bottom of the screen. A tree and a snowman stand in the corner, next to a sign that counts the days to Christmas or New Year. X-mas Time is free and open source under the MIT License, for macOS 26 or later on Apple silicon.

## Features

<p align="center">
  <img src="screenshots/desktop.jpg" width="100%" alt="X-mas Time on a Mac desktop: snow falls, a garland of lights hangs under the menu bar, and a tree, a snowman and a sign that counts 21 days until Christmas stand on a snowdrift">
</p>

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

---

## Install

> [!NOTE]
> You need macOS 26 or later on a Mac with Apple silicon (M1 or later).

> [!TIP]
> **The quick way.** Download the `.dmg` and open it. Then run this line in Terminal. It copies the app to **Applications**, removes the quarantine flag and opens the app:
>
> ```sh
> ditto "/Volumes/X-mas Time/X-mas Time.app" "/Applications/X-mas Time.app" && xattr -dr com.apple.quarantine "/Applications/X-mas Time.app" && open "/Applications/X-mas Time.app"
> ```
>
> The steps below do the same, one at a time.

### 1. Download

Open the [Releases](../../releases/latest) page and download `XmasTime-<version>.dmg`.

### 2. Copy the app to Applications

1. Double-click `XmasTime-<version>.dmg` in **Downloads**. A window opens with **X-mas Time** and **Applications**.
2. Drag **X-mas Time** onto **Applications**.
3. Eject the disk image: click ⏏ next to **X-mas Time** in the Finder sidebar.

Always open the app from **Applications**, not from the disk image.

Or do the same in Terminal while the disk image is open:

```sh
ditto "/Volumes/X-mas Time/X-mas Time.app" "/Applications/X-mas Time.app"
hdiutil detach "/Volumes/X-mas Time"
```

### 3. Open the app the first time

> [!IMPORTANT]
> **macOS blocks the first launch.** The app is ad-hoc signed: it has no Apple Developer ID and is not notarized. So macOS Gatekeeper cannot check it. Open it in one of the two ways below.

**With System Settings**

1. Open **X-mas Time** from **Applications**. macOS says it could not verify the app. Click **Done**.
2. Open **System Settings** → **Privacy & Security**, scroll down to **Security** and click **Open Anyway** next to X-mas Time.
3. If macOS asks again, click **Open Anyway** and confirm with your password or Touch ID.

**With Terminal**

macOS marks every downloaded file with a quarantine flag. This command removes the flag from the app, and the second one opens it. Neither needs `sudo`.

```sh
xattr -dr com.apple.quarantine "/Applications/X-mas Time.app"
open "/Applications/X-mas Time.app"
```

If `xattr` says `No such file`, the app is not in **Applications** yet. Do step 2 first.

After the first launch, the app opens normally. Each new version is blocked once more, and the same steps open it. Since macOS 15, right-click → **Open** no longer gets past Gatekeeper. You can also [build the app yourself](#build-from-source).

### 4. Check that it runs

Snow starts to fall on the desktop, and a garland of lights hangs under the menu bar. A snowflake with the days left appears in the menu bar. Press **⌃⌥⌘S** to switch the snow on or off.

### Check the download (optional)

Put `XmasTime-<version>.dmg.sha256` from the same release next to the image and run `shasum -a 256 -c XmasTime-<version>.dmg.sha256`. It prints `OK` when the image is intact.

---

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
