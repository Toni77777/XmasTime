# app-icon Specification

## Purpose

The app icon is a white snowflake on a deep blue ground. The same flake shows in the Dock, in Finder and in the menu bar. The Dock icon also shows the snow's state: bright while it snows, grey while it is off, and with a pause badge while it is paused.

## Requirements

### Requirement: One icon file

The app icon MUST be one Icon Composer document, `AppIcon.icon`, written as text: a JSON file and three SVG layers. The repository MUST NOT hold a PNG or JPEG copy of the icon, not even as a fallback. Xcode builds the default, dark, clear and tinted versions from this one file. The icon is made for macOS only.

#### Scenario: Build

- **WHEN** Xcode builds the app
- **THEN** the app names `AppIcon` as its icon
- **AND** Finder and the Dock show the snowflake icon, also while the app is not running

### Requirement: The layers

The icon MUST have three layers, from front to back:

- the highlight: a soft white sheen at the upper left, hidden in the dark version;
- the snowflake: a white glass flake with a soft shadow;
- the background: a deep blue gradient from #1D428F at the top to #0A1740 at the bottom, with a soft blue glow in the middle.

#### Scenario: Dark version

- **WHEN** the Mac shows the dark version of the icon
- **THEN** the white sheen at the upper left is not there

### Requirement: The flake

The flake MUST have six arms, with one arm pointing up. Each arm carries two pairs of twigs at 60 degrees and a thin carved line. The heart is a white hexagon with a small dark blue hexagon inside.

#### Scenario: The icon at 64 pixels

- **WHEN** the icon is drawn at 64 by 64 pixels
- **THEN** the corners are clear, as the standard icon margin asks
- **AND** the ground is deep blue
- **AND** the upper arm of the flake is bright

### Requirement: The Dock icon while it snows

While the snow is on and not paused, the Dock MUST show the app's own icon from the app bundle. So the Dock icon follows the Mac's appearance and icon style: Dark, Clear or Tinted.

#### Scenario: Dark icon style

- **WHEN** the Mac uses the Dark icon style
- **AND** the snow is on and not paused
- **THEN** the Dock shows the dark version of the icon

### Requirement: A grey icon while off

While the snow is off, the Dock icon MUST be a grey copy of the app icon. The same grey icon MUST show while Metal is not available, even when the snow is on. The grey copy keeps the icon's shape, margins and shadow, and the flake stays easy to read. A veil of #8C8C8C at 45% lies over the grey picture.

#### Scenario: Switch off

- **WHEN** the user switches the snow off
- **THEN** the Dock icon turns grey
- **AND** the dark blue ground becomes mid grey and the flake light grey

#### Scenario: No Metal

- **WHEN** Metal is not available
- **AND** the snow is on
- **THEN** the Dock icon is grey

### Requirement: A pause badge while paused

While the snow is on but paused, the Dock icon MUST be the bright icon with a pause badge over its lower right corner. The badge is an amber disc (#F5A623) with a thin white rim and two white bars. While the snow is off, the Dock icon MUST NOT show the badge, even when a pause reason applies.

#### Scenario: Paused

- **WHEN** Low Power Mode pauses the snow
- **THEN** the Dock icon is bright
- **AND** an amber pause badge sits on its lower right corner

#### Scenario: Off and in Low Power Mode

- **WHEN** the snow is off
- **AND** Low Power Mode is on
- **THEN** the Dock icon is grey, with no badge

### Requirement: The grey and the badged icons use the light version

The app MUST draw the grey icon and the badged icon from the light version of the app icon. So in a Dark, Clear or Tinted style, they show the light-style picture. When the snow shows again, the Dock MUST go back to the icon of the current style. The app draws a new Dock picture only when the Dock state changes, never once per frame.

#### Scenario: Dark style, snow off and on

- **WHEN** the Mac uses the Dark icon style
- **AND** the user switches the snow off and on again
- **THEN** the Dock icon is the light-style grey icon while the snow is off
- **AND** it is the dark version again when the snow is on

### Requirement: The menu bar icon

The menu bar icon MUST be the icon's flake as an 18-point template image. It has the same arms, twigs and hexagon heart as the app icon, without the carved line, and one arm points up. macOS tints it to fit a light or a dark menu bar. It is drawn sharp for Retina screens, and VoiceOver reads it as "X-mas Time".

#### Scenario: Dark menu bar

- **WHEN** the menu bar is dark
- **THEN** the snowflake shows light on the dark menu bar

### Requirement: The menu bar icon while the snow is off

The menu bar snowflake MUST look dimmed while the snow is off or Metal is not available. While the snow is paused, it MUST keep its usual look, with no badge.

#### Scenario: Snow off

- **WHEN** the user switches the snow off
- **THEN** the menu bar snowflake turns grey

#### Scenario: Paused

- **WHEN** the screen sleeps and the snow pauses
- **THEN** the menu bar snowflake keeps its usual look

### Requirement: The icon in the About tab

The **About** tab of the settings window MUST show the app icon at 64 points, sharp on Retina screens (see `settings`).

#### Scenario: About

- **WHEN** the user opens the **About** tab
- **THEN** it shows the snowflake icon
