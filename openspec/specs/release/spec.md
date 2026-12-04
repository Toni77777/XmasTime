# release Specification

## Purpose

This spec says how a change is checked and how the app is shipped. CI checks every change. A script builds a disk image and checks it. A workflow puts the image on a draft release on GitHub, and README tells the user how to open the app the first time.

## Requirements

### Requirement: CI checks every change

On every pull request and every push to `main`, CI MUST run two jobs on a Mac with Xcode 27. The test job MUST generate the project and run all the tests, within 30 minutes. The lint job MUST find nothing with `swiftformat --lint .` and `swiftlint --strict`, and it checks that the scripts can be read by `bash`, within 10 minutes. A new push to the same branch cancels the older CI run.

#### Scenario: A lint warning

- **WHEN** a pull request has a line that SwiftLint warns about
- **THEN** the lint job fails

#### Scenario: Two quick pushes

- **WHEN** the developer pushes twice to the same branch
- **AND** the first CI run has not finished
- **THEN** CI cancels the first run and checks the second push

### Requirement: Merge only on green CI

A change MUST reach `main` only when both CI jobs pass. Nothing is merged while a job is red.

#### Scenario: A failing test

- **WHEN** one test fails in a pull request
- **THEN** the pull request is not merged
- **AND** a fix commit comes first

### Requirement: Tests that CI skips

A test whose result depends on the Mac it runs on MUST carry the `.notOnCI` trait with a reason. CI sets a flag, so its virtual Mac skips these tests, and the log names each one with its reason. Every other Mac MUST run them. The trait MUST NOT be used to quiet a failing test. Today seven tests carry it: the power source read, the real global shortcut, and five pause tests that count drawn frames.

#### Scenario: CI log

- **WHEN** the test job runs on CI
- **THEN** the log shows `Test <name>() skipped: "<reason>"` for exactly these seven tests

#### Scenario: Local run

- **WHEN** a developer runs the tests on their own Mac
- **THEN** no test is skipped

### Requirement: The app's name and version

The app MUST be named "X-mas Time" in Finder and in the menu bar, with the bundle identifier `pl.winter.time.XmasTime`. The maintainer MUST set the version and the build number by hand in `project.yml` before each release. Today they are 1.0.0 and 1. The copyright line is "© 2026 Anton Paliakou".

#### Scenario: Get Info

- **WHEN** the user opens Get Info on the installed app
- **THEN** it shows the name X-mas Time, version 1.0.0 and "© 2026 Anton Paliakou"

### Requirement: The disk image

`scripts/make-dmg.sh` MUST build the Release app and pack it into `dist/XmasTime-<version>.dmg`, with the checksum file `XmasTime-<version>.dmg.sha256` beside it. The image MUST hold only **X-mas Time.app** and a link to **Applications**. Its volume name is "X-mas Time". It has no background picture, and the image itself is not signed. The script MUST finish by running the image check, so it never leaves an unchecked image behind.

#### Scenario: Open the image

- **WHEN** the user opens the disk image
- **THEN** Finder shows **X-mas Time** and **Applications**
- **AND** the user can drag the app onto **Applications**

#### Scenario: Busy disk

- **WHEN** creating the image fails because the disk is busy
- **THEN** the script tries again, up to three times, 5 seconds apart

#### Scenario: Local release build

- **WHEN** the maintainer runs `scripts/make-dmg.sh --tag v1.0.0`
- **THEN** it writes the image and its checksum to `dist/`
- **AND** it checks them against the tag

### Requirement: The image check

`scripts/check-dmg.sh` MUST refuse an image unless all of these hold:

- the file is named `XmasTime-<version>.dmg`, and its checksum file matches it exactly;
- the tag, when given, is `v` plus the version;
- the image verifies and mounts;
- it holds only **Applications**, a link to `/Applications`, and **X-mas Time.app**.

#### Scenario: Wrong tag

- **WHEN** the version is 1.0.0
- **AND** the check runs with the tag `v1.0.1`
- **THEN** the check fails
- **AND** no image is attached to a release

#### Scenario: Extra file

- **WHEN** the image holds a third item next to the app and the link
- **THEN** the check fails and names what the image holds

### Requirement: The app check

`scripts/check-dmg.sh` MUST refuse an image unless the app in it passes all of these:

- it has a valid ad-hoc signature with the hardened runtime;
- its only entitlement is the App Sandbox;
- it is built only for Apple silicon;
- its Info.plist gives the name "X-mas Time", the identifier `pl.winter.time.XmasTime`, the version, macOS 26.0 as the lowest system and the icon "AppIcon";
- it holds its Shortcuts actions data, the compiled icon, the compiled shaders and the ten language folders.

#### Scenario: Missing language

- **WHEN** a language folder is missing from the app
- **THEN** the check fails and names the missing folder

### Requirement: Local signing without notarization

The app MUST be signed only locally ("ad-hoc"), with the hardened runtime. It is not notarized, because notarization needs a paid Apple Developer ID. The shipped app MUST NOT carry the entitlement that lets a debugger attach. The app is not in the Mac App Store or in Homebrew, because a Homebrew cask needs notarization.

#### Scenario: Gatekeeper

- **WHEN** macOS checks the downloaded app
- **THEN** macOS does not trust it at first
- **AND** the user follows the first-launch steps in README

### Requirement: The release workflow

When the maintainer pushes a tag that starts with `v`, the release workflow MUST build and check the image. Then it MUST attach the image and its checksum to a draft release named "X-mas Time <version>". The notes name macOS 26 or later and Apple silicon, and link to the Install section of README. The workflow does not run the tests again.

#### Scenario: Tag push

- **WHEN** the maintainer pushes the tag `v1.0.0`
- **THEN** a draft release "X-mas Time 1.0.0" appears with `XmasTime-1.0.0.dmg` and `XmasTime-1.0.0.dmg.sha256`

#### Scenario: Run again for the same tag

- **WHEN** the workflow runs again for a tag that has a release
- **THEN** it replaces the two files on that release

#### Scenario: Manual run

- **WHEN** the maintainer chooses **Release** > **Run workflow** in Actions
- **THEN** the workflow builds and checks the image
- **AND** keeps it as the `XmasTime-dmg` artifact
- **AND** creates no release

### Requirement: The maintainer publishes the draft

The workflow MUST NOT publish a release. The maintainer MUST download the image from the draft, install it as README says and check the app. Only then does the maintainer edit the notes and publish.

#### Scenario: Check before publishing

- **WHEN** the draft release is ready
- **THEN** the maintainer installs the app from it and opens it
- **AND** publishes the release only after that

### Requirement: First-launch steps in README

README MUST explain how to open the app the first time:

- Open the app. macOS says it could not verify the app. Click **Done**.
- Open **System Settings** > **Privacy & Security**, scroll down to **Security**, and click **Open Anyway** next to X-mas Time.

README MUST say why macOS asks, and that each new version asks once more. README MUST say that right-click > **Open** no longer works since macOS 15.

#### Scenario: First launch

- **WHEN** the user opens the app for the first time
- **AND** follows the steps in README
- **THEN** the app opens
- **AND** from then on it opens normally

#### Scenario: New version

- **WHEN** the user installs a new version
- **THEN** macOS asks once more
- **AND** the same steps open it

### Requirement: The Terminal way in README

README MUST also give one Terminal command as another way to open the app the first time: `xattr -dr com.apple.quarantine "/Applications/X-mas Time.app"`. The command MUST NOT need `sudo`.

#### Scenario: First launch from Terminal

- **WHEN** the user runs the command from README after the install
- **THEN** the app opens without the **Open Anyway** step

### Requirement: Checking the download

README MUST tell the user how to check the image with its checksum file: put both files in one folder and run `shasum -a 256 -c XmasTime-<version>.dmg.sha256`.

#### Scenario: Intact image

- **WHEN** the user runs the command next to an intact image
- **THEN** it prints `OK` after the image's name
