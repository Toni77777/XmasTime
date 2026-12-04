# auto-pause Specification

## Purpose

The app pauses the snow by itself when nobody can see it, or when the Mac must save power or cool down. The user always knows why: the Dock icon wears a pause badge, and the menus name the reason.

## Requirements

### Requirement: Three states

The app MUST have three states: on, off and paused. Paused means on, but hidden because of the Mac's state. Only the user switches between on and off, and a pause MUST NOT change that choice. Every launch starts on, because the app does not save the on or off state.

#### Scenario: Launch

- **WHEN** the user quits the app with the snow off
- **AND** opens the app again
- **THEN** the snow is on

#### Scenario: A pause ends

- **WHEN** the snow is on and Low Power Mode pauses it
- **AND** Low Power Mode ends
- **THEN** the snow shows again without any action from the user

### Requirement: Pause reasons

The app MUST pause the snow while one of these holds:

- the screen is locked, or another user's session is in front;
- the screens sleep;
- the Mac is too hot;
- Low Power Mode is on, and **Pause in Low Power Mode** is on;
- the Mac runs on battery, and **Pause on battery power** is on;
- every screen shows a full-screen app.

#### Scenario: Any reason

- **WHEN** the snow is on
- **AND** the screen is locked
- **THEN** the snow pauses

### Requirement: One reason is named, in a fixed order

The app MUST name one reason for a pause. When several reasons hold, it MUST name the first one in this order: **Paused: Screen Locked**, **Paused: Display Asleep**, **Paused: Mac Is Too Hot**, **Paused: Low Power Mode**, **Paused: On Battery Power**, **Paused: Full-Screen App**.

#### Scenario: Two reasons at once

- **WHEN** Low Power Mode is on
- **AND** the Mac becomes too hot
- **THEN** both menus start with **Paused: Mac Is Too Hot**

#### Scenario: Locked and asleep

- **WHEN** the screen is locked
- **AND** the screens sleep
- **THEN** both menus start with **Paused: Screen Locked**

### Requirement: A pause hides and freezes the snow

When a pause starts, the app MUST take every snow window off the screen at once and stop drawing. The snow's clock MUST stand still during the pause. When the pause ends, the snow MUST come back exactly as it stopped, with no reveal (see `overlay-windows`). The app does not make up the paused time.

#### Scenario: Lock and unlock

- **WHEN** the user locks the screen for 20 seconds
- **THEN** the app draws nothing while the screen is locked
- **AND** after the unlock, the flakes go on from where they stopped

### Requirement: Switching on or off during a pause

When the user switches the snow on during a pause, the app MUST show nothing until the pause ends. When the user switches the snow off during a pause, the snow MUST stay hidden after the pause ends. While the snow is off, the app MUST NOT show any pause.

#### Scenario: Switch on in Low Power Mode

- **WHEN** Low Power Mode pauses the snow
- **AND** the snow is off
- **AND** the user clicks the Dock icon
- **THEN** no snow appears
- **AND** the Dock icon turns bright with the pause badge
- **AND** the snow appears when Low Power Mode ends

#### Scenario: Switch off during a pause

- **WHEN** the snow is paused
- **AND** the user switches the snow off
- **THEN** the Dock icon turns grey with no badge
- **AND** the menus show no pause line
- **AND** no snow appears when the pause reason ends

### Requirement: Low Power Mode

**Pause in Low Power Mode** is on by default. While it is on, the snow MUST pause as soon as Low Power Mode turns on. While it is off, Low Power Mode MUST NOT pause the snow.

#### Scenario: Switch on

- **WHEN** **Pause in Low Power Mode** is on
- **AND** the user turns on Low Power Mode
- **THEN** the snow pauses at once

#### Scenario: Switch off

- **WHEN** Low Power Mode is on
- **AND** the user turns off **Pause in Low Power Mode**
- **THEN** the snow shows again

### Requirement: Battery power

**Pause on battery power** is off by default. While it is on, the app MUST read the power source at once and then every 20 seconds, and pause the snow on battery. While it is off, the app MUST NOT read the power source.

#### Scenario: Unplug

- **WHEN** **Pause on battery power** is on
- **AND** the user unplugs the power cable
- **THEN** the snow pauses within about 20 seconds

#### Scenario: Switch off

- **WHEN** **Pause on battery power** is off
- **AND** the Mac runs on battery
- **THEN** the snow keeps falling

### Requirement: Locked screen and sleeping screens

The snow MUST pause while the screen is locked, while another user's session is in front, and while the screens sleep. If the app misses the message that the screen was unlocked, the lock pause MUST end the next time the app becomes the active app.

#### Scenario: Screens sleep

- **WHEN** the screens go to sleep
- **THEN** the snow pauses with **Paused: Display Asleep**
- **AND** it shows again when the screens wake

#### Scenario: Missed unlock

- **WHEN** the app still counts the screen as locked after an unlock
- **AND** the user brings the app to the front
- **THEN** the lock pause ends

### Requirement: Heat

The app MUST follow the Mac's heat level:

- nominal or fair heat: no change;
- serious heat: every screen that does not rest MUST run at half its frame rate, for example 30 instead of 60 frames per second;
- critical heat: the snow MUST pause with **Paused: Mac Is Too Hot**.

A heat level that macOS adds in the future MUST count as critical.

#### Scenario: Serious heat

- **WHEN** the Mac reaches serious heat
- **THEN** the snow runs at 30 frames per second
- **AND** it returns to 60 frames per second when the Mac cools down

#### Scenario: Critical heat

- **WHEN** the Mac reaches critical heat
- **THEN** the snow pauses
- **AND** both menus start with **Paused: Mac Is Too Hot**

### Requirement: Full-screen apps rest one screen at a time

A screen that shows a full-screen app MUST rest: its snow window stays in place but draws only 2 frames per second. Other screens MUST keep snowing at the full rate. The app MUST count as paused with **Paused: Full-Screen App** only while every screen rests. When a screen leaves the full-screen app, it MUST return to the full rate at once, with no reveal.

#### Scenario: One of two screens

- **WHEN** the Mac has two screens
- **AND** a full-screen app fills the first screen
- **THEN** the first screen rests
- **AND** the snow keeps falling on the second screen
- **AND** the menus show no pause line

#### Scenario: Every screen

- **WHEN** the Mac has one screen
- **AND** the user opens an app in full screen
- **THEN** both menus start with **Paused: Full-Screen App**
- **AND** the snow runs at full speed again as soon as the user leaves full screen

### Requirement: Full screen is found without other apps' windows

The app MUST find a full-screen app only by asking about its own snow windows. It checks again at every Space change and every screen change. It MUST NOT read other apps' windows and MUST NOT ask for the Screen Recording permission.

#### Scenario: No permission

- **WHEN** the user opens an app in full screen
- **THEN** the app finds out without any permission prompt

### Requirement: Covered snow does not pause

The snow MUST NOT pause because app windows cover it, or because the user moves to another ordinary Space. While the snow is on and not paused, it keeps drawing at its frame rate.

#### Scenario: Covered desktop

- **WHEN** the layer is **Behind Windows**
- **AND** app windows cover the whole desktop
- **THEN** the snow keeps running behind the windows
- **AND** the menus show no pause line

### Requirement: The pause badge and the menu line

While the snow is paused, the Dock icon MUST stay bright and wear the pause badge (see `app-icon`). The Dock menu and the menu bar snowflake's menu MUST both start with a grey line that names the reason, followed by a separator. The menu bar snowflake MUST keep its usual look. When the pause ends, the badge and the line MUST go away.

#### Scenario: Low Power Mode

- **WHEN** Low Power Mode pauses the snow
- **THEN** the Dock icon wears the amber pause badge
- **AND** both menus start with **Paused: Low Power Mode**, which cannot be clicked

### Requirement: No shows during a pause

While the snow is paused, **Show Fireworks** and **Show Sleigh** MUST be disabled in both menus and in the settings window. The app MUST NOT keep a show to play after the pause. The hourly melody stays silent too (see `hourly-melody`).

#### Scenario: Show items

- **WHEN** the snow is paused
- **AND** the user opens the Dock menu
- **THEN** **Show Fireworks** and **Show Sleigh** are grey

### Requirement: Hidden launch arguments for testing

Two hidden launch arguments help to test pauses:

- `-simulateLowPowerMode YES` MUST make the app read Low Power Mode as on.
- `-spaceCheck` MUST choose how the app finds full-screen apps: `activeSpace` (the default), `windowList` (asks the window server about the app's own window), `everywhere` (no screen ever rests) or `simulatedFullScreen` (every screen rests). An unknown value gives `activeSpace`.

#### Scenario: Simulated Low Power Mode

- **WHEN** the user opens the app with `-simulateLowPowerMode YES`
- **THEN** the snow pauses with **Paused: Low Power Mode**

#### Scenario: Every screen rests

- **WHEN** the user opens the app with `-spaceCheck simulatedFullScreen`
- **THEN** the menus show **Paused: Full-Screen App**
