# overlay-windows Specification

## Purpose

The snow windows hold everything the app draws on the desktop. There is one window on each screen. The windows stay out of the user's way: clicks pass through them, and they never take focus.

## Requirements

### Requirement: One snow window on each screen

The app MUST keep exactly one snow window on each connected screen. Every window shows the snow, the garland and the snowdrift. Only one screen also shows the scene and the shows (see `winter-scene`). Without Metal, the app makes no snow window (see `rendering`).

#### Scenario: Two screens

- **WHEN** the Mac has two screens
- **AND** the snow is on
- **THEN** each screen has its own snow window
- **AND** the snow falls on both screens

#### Scenario: No Metal

- **WHEN** Metal is not available
- **THEN** the app makes no snow window

### Requirement: Window size

A snow window MUST cover its screen from the bottom edge up to the menu bar. It also covers the strip under the Dock, so the snow falls behind the Dock. Its left edge and its width are those of the screen's visible area, so a Dock on the side stays outside it. When the menu bar hides itself, the window reaches the top of the screen but MUST stay below the camera housing.

#### Scenario: Dock at the bottom

- **WHEN** the Dock sits at the bottom of the screen
- **THEN** the window goes from the bottom edge of the screen to the lower edge of the menu bar
- **AND** the snow falls behind the Dock

#### Scenario: Dock on the left

- **WHEN** the Dock sits on the left side of the screen
- **THEN** the window starts at the right edge of the Dock
- **AND** it still reaches the bottom edge of the screen

#### Scenario: Hidden menu bar on a screen with a camera housing

- **WHEN** the menu bar hides itself
- **AND** the screen has a camera housing at the top
- **THEN** the window reaches up to the lower edge of the camera housing

### Requirement: Clicks pass through

A snow window MUST let every click and scroll through to what lies under it. It MUST NOT take keyboard focus or become the active window. It has no frame, no shadow and a clear background.

#### Scenario: Click through falling snow

- **WHEN** the user clicks a file or a window under the falling snow
- **THEN** the click reaches that file or window

### Requirement: Every Space, but not in window lists

A snow window MUST be on every ordinary Space and stay in place when the user changes Space. Mission Control MUST NOT move it or show it as a window. Window cycling with ⌘` and the **Window** menu MUST NOT list it. A snow window MUST NOT appear on the Space of a full-screen app.

#### Scenario: Another Space

- **WHEN** the user moves to another ordinary Space
- **THEN** the snow is there too and does not slide with the Space

#### Scenario: Mission Control

- **WHEN** the user opens Mission Control
- **THEN** the snow window is not shown among the app windows

#### Scenario: Full-screen app

- **WHEN** the user opens an app in full screen
- **THEN** no snow window appears over the full-screen app

### Requirement: Hide does not remove the snow

**Hide X-mas Time** and **Hide Others** MUST NOT hide the snow windows. Only switching the snow off or a pause takes them off the screen.

#### Scenario: Hide Others in another app

- **WHEN** the user chooses **Hide Others** in another app
- **THEN** the snow stays on the desktop

### Requirement: The layer

The **Layer** setting MUST set where the snow windows sit:

- **Behind Windows** (the default): above the desktop picture, below the desktop icons and below every app window.
- **Above Windows**: above app windows, but below the Dock and the menu bar.

A change of the layer MUST apply at once, unless the reveal or a lift still holds the windows above (see the next requirements). In both layers, clicks pass through.

#### Scenario: Behind Windows

- **WHEN** the layer is **Behind Windows**
- **AND** the reveal is over
- **THEN** app windows cover the snow
- **AND** the desktop icons show in front of the snow

#### Scenario: Above Windows

- **WHEN** the user chooses **Above Windows**
- **THEN** the snow moves above the app windows at once
- **AND** the Dock and the menu bar stay in front of the snow

### Requirement: The reveal at switch-on

Each time the snow is switched on, the snow windows MUST stay above all app windows for 10 seconds. After that, with **Behind Windows**, they MUST move behind the windows at once, with no fade. This happens at launch and after every way of switching on: a Dock click, a menu item, the keyboard shortcut, a Shortcuts action or opening the app again. With **Above Windows**, the windows simply stay above.

#### Scenario: Switch on with a Dock click

- **WHEN** the layer is **Behind Windows**
- **AND** the user switches the snow on with a Dock click
- **THEN** the snow shows above all app windows
- **AND** after 10 seconds it moves behind them in one step

#### Scenario: Layer change during the reveal

- **WHEN** the layer is **Above Windows**
- **AND** the user chooses **Behind Windows** 3 seconds after switching the snow on
- **THEN** the snow stays above the windows until the 10 seconds are over
- **AND** then it moves behind them

#### Scenario: Switch off and on again

- **WHEN** the user switches the snow off and on again
- **THEN** a new reveal of 10 seconds starts

### Requirement: No reveal after a pause

The end of a pause MUST NOT bring a reveal. A pause that starts during the reveal MUST end the reveal at once. When the user switches the snow on during a pause, no reveal waits for the end of the pause. When Reduce motion turns on, a running reveal also ends at once (see `reduce-motion`).

#### Scenario: Pause during the reveal

- **WHEN** the screen sleeps 3 seconds after the snow was switched on
- **AND** the screen wakes again
- **THEN** the snow comes back behind the windows
- **AND** it does not rise above them

#### Scenario: Switch on during a pause

- **WHEN** Low Power Mode pauses the snow
- **AND** the user switches the snow on
- **AND** Low Power Mode ends later
- **THEN** the snow shows in the chosen layer with no reveal

### Requirement: A lift for shows from the menus

When the user starts **Show Fireworks** or **Show Sleigh** from a menu or from the settings window, the snow windows MUST rise above all app windows while the show plays. Then they MUST go back to the chosen layer at once. A show that the app refuses MUST NOT lift the windows. Also:

- A second show started during the lift keeps the later end.
- Shows that come by the clock, such as the hourly sleigh, do not lift the windows.

#### Scenario: Show Sleigh behind windows

- **WHEN** the layer is **Behind Windows**
- **AND** the user chooses **Show Sleigh**
- **THEN** the snow rises above the app windows
- **AND** it goes back behind them when the sleigh has flown past

#### Scenario: Two shows

- **WHEN** the user chooses **Show Fireworks**
- **AND** chooses **Show Sleigh** 1 second later
- **THEN** the snow stays above the windows until the last sparks of the fireworks fade

#### Scenario: Pause during a lift

- **WHEN** the screen is locked during a lifted show
- **AND** the user unlocks the screen
- **THEN** the snow comes back in the chosen layer
- **AND** the show goes on from where it stopped

### Requirement: Windows appear and go without a blink

A snow window MUST appear and disappear at once, with no fade animation. Before a window becomes visible, it MUST already hold a fresh frame of the snow. So the user never sees an empty or old frame. This holds at switch-on, at the end of a pause and for a new screen.

#### Scenario: End of a pause

- **WHEN** the display wakes after a sleep
- **THEN** the snow appears in one step, with the flakes where they stopped
- **AND** no empty or old frame shows first

### Requirement: Windows show only while the snow shows

The snow windows MUST be on the screen exactly while the snow is on and not paused. Switching the snow off MUST take every window off the screen at once. A screen that rests for a full-screen app keeps its window (see `auto-pause`).

#### Scenario: Switch off

- **WHEN** the user switches the snow off
- **THEN** every snow window leaves the screen at once

### Requirement: Screens added, removed or changed

The app MUST follow screen changes while it runs:

- A new screen gets a snow window. The window shows at once when the snow is on and not paused, otherwise when the snow next shows.
- A removed screen loses its snow window.
- When a screen changes size, or its menu bar or Dock changes, the window MUST change size in place. The flakes on that screen stay.

#### Scenario: Screen plugged in while it snows

- **WHEN** the snow is on and not paused
- **AND** the user connects a second screen
- **THEN** the snow starts on the new screen at once

#### Scenario: Screen plugged in during a pause

- **WHEN** the snow is paused
- **AND** the user connects a second screen
- **THEN** the new screen shows no snow
- **AND** it gets the snow when the pause ends

#### Scenario: New resolution

- **WHEN** the user changes the resolution of a screen
- **THEN** the snow window fits the new size
- **AND** the flakes already falling stay

### Requirement: The scene follows screen changes

The scene MUST stay on the chosen screen while that screen is connected (see `winter-scene`). When the chosen screen is removed, the main screen MUST show the scene. When the chosen screen comes back, the scene MUST move back to it.

#### Scenario: Chosen screen unplugged and plugged in again

- **WHEN** the scene is on a second screen
- **AND** the user unplugs that screen
- **THEN** the scene moves to the main screen
- **AND** it moves back when the user plugs the second screen in again
