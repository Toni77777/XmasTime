# settings Specification

## Purpose

The settings window lets the user choose how the app looks and acts. This spec lists every setting and its default. It also says where the app keeps the settings and which launch arguments help with testing.

## Requirements

### Requirement: One settings window with six tabs

The app MUST have only one settings window. It MUST show six tabs in this order: **Snow**, **Scene**, **Countdown**, **Sound**, **General** and **About**. It is 460 points wide, and the user cannot change its size. **Settings…** in the Dock icon's menu and in the menu bar snowflake's menu MUST open it. ⌘, and **About X-mas Time** open it too (see `controls`).

#### Scenario: First open

- **WHEN** the user chooses **Settings…** for the first time after launch
- **THEN** the window appears in the middle of the screen
- **AND** it shows the **Snow** tab
- **AND** the app comes to the front

#### Scenario: Open again

- **WHEN** the user closes the settings window
- **AND** opens it again
- **THEN** the same window comes back on the tab the user left open
- **AND** the app never shows a second settings window

#### Scenario: No menu bar snowflake

- **WHEN** **Menu bar icon** is off
- **THEN** the user can still open the settings window from the Dock icon's menu

### Requirement: Changes apply at once and stay

Every change in the settings window MUST apply at once. There is no button to apply or save. The app MUST save each change at once and use it again at the next launch. The menus and the Shortcuts actions change the same settings, so the app saves their changes too.

#### Scenario: Quit and open again

- **WHEN** the user sets **Corner** to **Left**
- **AND** quits the app and opens it again
- **THEN** the scene stands in the left corner
- **AND** **Corner** still shows **Left**

#### Scenario: Change from a menu

- **WHEN** the user chooses **Blizzard** under **Snow Intensity** in the Dock icon's menu
- **THEN** the **Intensity** slider in the **Snow** tab shows **Blizzard**
- **AND** the app keeps **Blizzard** after a restart

### Requirement: The Snow tab

The **Snow** tab MUST hold these settings:

- **Intensity**: a slider with four steps, **Light**, **Moderate**, **Heavy** and **Blizzard**. The default is **Moderate**. The slider shows the name of the chosen step.
- **Snowflakes avoid the pointer**: on by default.

When the Mac has no Metal device, the tab MUST show this line at the top: "This Mac cannot draw the snow: Metal is not available." (see `rendering`).

#### Scenario: Defaults

- **WHEN** the app starts with no saved settings
- **THEN** **Intensity** is **Moderate**
- **AND** **Snowflakes avoid the pointer** is on

#### Scenario: No Metal

- **WHEN** the Mac has no Metal device
- **AND** the user opens the **Snow** tab
- **THEN** the tab starts with the line about Metal

### Requirement: The Scene tab

The **Scene** tab MUST hold these settings:

- Four switches, all on by default: **Tree and snowman**, **Garland**, **Snowdrift** and **Sleigh every hour**.
- **Screen**: **Main screen** (default) or a connected screen.
- **Corner**: **Right** (default) or **Left**.
- **Lights**: **Twinkle** (default), **Wave**, **Chase** or **Steady**.
- **Colors**: **Multicolor** (default), **Warm White** or **Candy Cane**.
- **Theme**: **Classic** (default) or **Frost**.

#### Scenario: Defaults

- **WHEN** the app starts with no saved settings
- **THEN** every switch in the **Scene** tab is on
- **AND** the tab shows **Main screen**, **Right**, **Twinkle**, **Multicolor** and **Classic**

#### Scenario: Show buttons dimmed

- **WHEN** the snow is off or paused, Reduce motion is on, or the Mac has no Metal device
- **THEN** the **Show Fireworks** and **Show Sleigh** buttons at the end of the tab are dimmed
- **AND** the user cannot click them (see `shows`)

### Requirement: The list of screens

The **Screen** menu MUST list **Main screen** first, then each connected screen by its name. **Main screen** is the screen with the menu bar, whichever screen that is. When the saved screen is not connected, the list MUST show it at the end as **Disconnected screen**. Where the scene stands then is part of `winter-scene`.

#### Scenario: Two screens

- **WHEN** a built-in screen and an external screen are connected
- **THEN** the list shows **Main screen**, then the name of each of the two screens

#### Scenario: Saved screen unplugged

- **WHEN** the user chose an external screen
- **AND** that screen is unplugged
- **THEN** the list ends with **Disconnected screen**
- **AND** **Disconnected screen** stays chosen

### Requirement: The Countdown tab

The **Countdown** tab MUST hold these settings:

- **Holiday**: **Christmas (December 25)** by default. The other choice is **New Year (January 1)**.
- **Sign with the countdown**: on by default.

macOS writes the dates in the holiday names, in the app's language (see `localization`).

#### Scenario: Defaults

- **WHEN** the app starts with no saved settings
- **THEN** **Holiday** is **Christmas (December 25)**
- **AND** **Sign with the countdown** is on

### Requirement: The Sound tab

The **Sound** tab MUST hold these controls:

- **Play a melody every hour**: off by default.
- **Volume**: a slider from silent to full. The default is the middle of the slider.
- The **Play Melody** button.

A note under them MUST say "Plays on the hour while the snow is shown." The slider and the button MUST work while the switch is off. The melody rules are in `hourly-melody`.

#### Scenario: Defaults

- **WHEN** the app starts with no saved settings
- **THEN** **Play a melody every hour** is off
- **AND** **Volume** is in the middle

#### Scenario: Set the volume first

- **WHEN** **Play a melody every hour** is off
- **AND** the user moves **Volume** and presses **Play Melody**
- **THEN** a melody plays at the new volume

### Requirement: The General tab

The **General** tab MUST hold these settings:

- **Layer**: **Behind Windows** (default) or **Above Windows**.
- Switches that are on by default: **Pause in Low Power Mode**, **Menu bar icon**, **Day count in the menu bar** and **Keyboard shortcut ⌃⌥⌘S**.
- Switches that are off by default: **Pause on battery power** and **Open at login**.

**Day count in the menu bar** MUST be dimmed while **Menu bar icon** is off. **Open at login** MUST show what macOS reports (see `controls`).

#### Scenario: Defaults

- **WHEN** the app starts with no saved settings
- **THEN** **Layer** is **Behind Windows**
- **AND** **Pause on battery power** and **Open at login** are off
- **AND** every other switch in the **General** tab is on

#### Scenario: No menu bar icon

- **WHEN** the user switches off **Menu bar icon**
- **THEN** **Day count in the menu bar** is dimmed

#### Scenario: Open at login changed in System Settings

- **WHEN** the user removes the app from the login items in System Settings
- **AND** comes back to the app
- **THEN** **Open at login** is off

### Requirement: The About tab

The **About** tab MUST show the app icon at 64 points, the name "X-mas Time" and a version line, for example "Version 1.0.0 (1)". The version line gives the version, then the build number. Under it, the tab MUST say "Free and open source under the MIT License." and show the link **Source code on GitHub**.

#### Scenario: Source code link

- **WHEN** the user clicks **Source code on GitHub**
- **THEN** the browser opens https://github.com/Toni77777/XmasTime

### Requirement: Where the app keeps the settings

The app MUST keep the settings on the Mac, in its own preferences inside its App Sandbox container: `~/Library/Containers/pl.winter.time.XmasTime`. The app MUST NOT save whether the snow is on or off.

#### Scenario: Snow off at quit

- **WHEN** the user switches the snow off
- **AND** quits the app and opens it again
- **THEN** the snow is on (see `controls`)

#### Scenario: Start fresh

- **WHEN** the user moves the container folder to the Trash
- **AND** opens the app
- **THEN** every setting has its default

### Requirement: Stored names

Each setting MUST be stored under its own name:

- **Snow** tab: `preset`, `avoidsPointer`.
- **Scene** tab: `showsTreeAndSnowman`, `sceneScreen`, `corner`, `showsGarland`, `lightPattern`, `lightPalette`, `showsDrift`, `hourlySleigh`, `theme`.
- **Countdown** tab: `holiday`, `showsSign`.
- **Sound** tab: `hourlyMelody`, `melodyVolume`.
- **General** tab: `layer`, `pausesInLowPowerMode`, `pausesOnBattery`, `showsMenuBarIcon`, `showsMenuBarDays`, `usesHotKey`.

#### Scenario: Values

- **WHEN** the app saves a setting
- **THEN** a choice is a short code, such as `moderate`, `left` or `newYear`
- **AND** a switch is a yes or no value
- **AND** the screen is a screen number, where 0 means **Main screen**
- **AND** the volume is a number from 0 to 1

### Requirement: Unreadable values fall back to the default

When a stored value is unknown or cannot be read, the app MUST use the default of that setting. A volume below 0 or above 1 MUST move to the nearer end. The app MUST NOT crash on a bad value.

#### Scenario: Unknown intensity

- **WHEN** `preset` holds `storm`
- **THEN** **Intensity** is **Moderate**

#### Scenario: Old holiday choice

- **WHEN** `holiday` holds `orthodoxChristmas`, a choice the app no longer offers
- **THEN** **Holiday** is **Christmas (December 25)**

#### Scenario: Volume out of range

- **WHEN** `melodyVolume` holds 7
- **THEN** **Volume** is full
- **AND** when it holds the text `loud`, **Volume** is in the middle

### Requirement: Launch arguments for settings

A launch argument with a setting's stored name MUST replace the saved value for that launch only. The app MUST NOT save the argument. A switch takes `YES` or `NO`, for example `-showsGarland NO` or `-hourlyMelody YES`. These are the most useful:

- `-preset blizzard`: `light`, `moderate`, `heavy` or `blizzard`.
- `-theme frost`: `classic` or `frost`.
- `-corner left`: `right` or `left`.
- `-holiday newYear`: `christmas` or `newYear`.

#### Scenario: Corner for one launch

- **WHEN** the saved corner is **Right**
- **AND** the user opens the app with `-corner left`
- **THEN** the scene stands in the left corner
- **AND** at the next launch without the argument, it stands in the right corner again

### Requirement: Other launch arguments for testing

The app MUST also accept these launch arguments, for one launch only:

- `-fakeDate 2026-12-24T12:00:00`: the date and local time the app believes it is at launch. The clock runs on from there.
- `-bubbleShown NO`: shows the snowman's first-launch bubble again.
- `-AppleLanguages "(pl)"`: the app's language.
- `-frameRate 30`: the snow runs at 30 frames per second, not 60 (see `rendering`).

Two more help to test pauses: `-simulateLowPowerMode` and `-spaceCheck` (see `auto-pause`).

#### Scenario: Fake date

- **WHEN** the user opens the app with `-fakeDate 2026-12-24T23:59:50`
- **THEN** the app acts as if it is 23:59:50 on December 24 in the Mac's time zone
- **AND** ten seconds later it acts as if it is midnight

#### Scenario: Unreadable fake date

- **WHEN** the user opens the app with `-fakeDate tomorrow`
- **THEN** the app uses the Mac's real clock

#### Scenario: Bubble again

- **WHEN** the user opens the app with `-bubbleShown NO`
- **THEN** the snowman shows the first-launch bubble
- **AND** it shows the bubble at every launch with this argument

### Requirement: Tests never touch the user's settings

Tests MUST NOT read or write the app's real settings. A test that needs settings MUST use its own empty store and remove it at the end.

#### Scenario: Tests on a Mac in use

- **WHEN** the user runs the tests on a Mac where the app has saved settings
- **THEN** the saved settings are the same after the tests
