# privacy Specification

## Purpose

The app works entirely on the user's Mac. It uses no network, collects no data and asks for no permission. This spec also lists the limits of the platform: macOS 26 or later, Apple silicon only, and no third-party code.

## Requirements

### Requirement: No network

The app MUST NOT make any network connection. It MUST NOT check for updates, download anything or send anything. The shipped app has no network entitlement, so the App Sandbox blocks network access. The date and time come only from the Mac's own clock.

#### Scenario: Wi-Fi off

- **WHEN** the Mac has no network connection
- **THEN** the app works the same as with a connection

#### Scenario: Source code link

- **WHEN** the user clicks **Source code on GitHub** in the **About** tab
- **THEN** the user's browser opens the page
- **AND** the app itself sends nothing

### Requirement: No data collection

The app MUST NOT collect, send or share any data about the user or the Mac. It has no analytics, no crash reporting of its own, no tracking, no ads and no account.

#### Scenario: Normal use

- **WHEN** the user uses the app for a whole season
- **THEN** no data about the user or the Mac leaves the Mac through the app

### Requirement: No permissions

The app MUST NOT ask for any system permission: no Screen Recording, Accessibility, microphone, camera, location, Automation or any other access. Every feature MUST work without these permissions:

- ⌃⌥⌘S works without Accessibility.
- The app reads only the pointer's position, which needs no permission.
- The full-screen check asks only about the app's own windows, so it needs no Screen Recording.
- The melodies use only the sound output, never the microphone.

#### Scenario: First launch

- **WHEN** the user opens the app for the first time
- **THEN** macOS shows no permission request for the app

#### Scenario: Open at login

- **WHEN** the user switches on **Open at login**
- **THEN** macOS may ask the user to allow the login item in System Settings
- **AND** this is the only approval, and it comes only after the user's own choice (see `controls`)

### Requirement: App Sandbox

The app MUST run in the App Sandbox. The shipped app MUST carry the App Sandbox entitlement and no other entitlement. The release check refuses any other result (see `release`).

#### Scenario: Entitlements of the shipped app

- **WHEN** someone reads the entitlements of the app in the disk image
- **THEN** the only entitlement is the App Sandbox

### Requirement: Everything stays on the Mac

The app MUST keep everything it stores on the Mac, inside its own App Sandbox container: `~/Library/Containers/pl.winter.time.XmasTime`. It stores only the settings (see `settings`), whether the first-launch bubble was shown, and the day of the last launch. It MUST NOT copy them anywhere, and it MUST NOT sync them through iCloud.

#### Scenario: Remove every trace

- **WHEN** the user moves the app and the container folder to the Trash
- **THEN** nothing of the app is left on the Mac

### Requirement: The app reads only what it needs

The app MUST read the state of the Mac only to show, pause or calm the snow. It reads the clock, the pointer's position, the screens, screen lock, display sleep, heat, Low Power Mode and Reduce motion. It reads the power source every 20 seconds, but only while **Pause on battery power** is on. The app MUST NOT read what is on the screen or inside other apps' windows.

#### Scenario: Battery switch off

- **WHEN** **Pause on battery power** is off
- **THEN** the app does not read the power source

### Requirement: macOS 26 or later

The app MUST need macOS 26 or later. The app sets 26.0 as its lowest macOS version, so macOS does not open it on an older system.

#### Scenario: Older macOS

- **WHEN** the user tries to open the app on macOS 15
- **THEN** macOS does not open it

### Requirement: Apple silicon only

The app MUST be built only for Apple silicon (M1 or later). There is no version for Intel Macs.

#### Scenario: Intel Mac

- **WHEN** the user tries to open the app on an Intel Mac
- **THEN** macOS does not open it

### Requirement: No third-party code

The app MUST use only Apple's frameworks and its own code. It MUST NOT contain a third-party library or package. A change MUST NOT add a dependency, a network use or a permission.

#### Scenario: Build from source

- **WHEN** someone builds the app from source
- **THEN** no library or package is downloaded for the app
- **AND** the build tools, such as XcodeGen, SwiftFormat and SwiftLint, do not go into the app
