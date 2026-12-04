# controls Specification

## Purpose

The user controls the app from the Dock icon, the menu bar snowflake, a keyboard shortcut and the Shortcuts app. Every control does one of a few things: switch the snow on or off, change a setting, start a show, or open the settings window.

## Requirements

### Requirement: One state for every control

Every control MUST change the same on or off state and the same saved settings. So the Dock icon, both menus, the shortcut, the Shortcuts actions and the settings window always agree.

#### Scenario: Switch off with the shortcut

- **WHEN** the user presses ⌃⌥⌘S while the snow is on
- **THEN** the snow goes off
- **AND** the Dock icon turns grey
- **AND** both menus offer **Turn Snow On**

### Requirement: A Dock icon click switches the snow

A click on the Dock icon MUST switch the snow on or off. This also holds while the settings window is open. The click MUST NOT open a window.

#### Scenario: Switch off

- **WHEN** the snow is on
- **AND** the user clicks the Dock icon
- **THEN** the snow goes off

#### Scenario: Switch on with the settings window open

- **WHEN** the snow is off
- **AND** the settings window is open
- **AND** the user clicks the Dock icon
- **THEN** the snow goes on

### Requirement: Opening the app again

When the user opens the running app again from anywhere but the Dock, such as Finder, Spotlight or `open`, the app MUST switch the snow on if it is off. If the snow is already on, the app MUST open the settings window instead. When the app cannot tell who opened it, it MUST act as for a Dock click.

#### Scenario: Snow off

- **WHEN** the snow is off
- **AND** the user opens X-mas Time from Spotlight
- **THEN** the snow goes on

#### Scenario: Snow on

- **WHEN** the snow is on
- **AND** the user opens X-mas Time from Finder
- **THEN** the settings window opens
- **AND** the snow stays on

### Requirement: The Dock menu

A right-click on the Dock icon MUST show these items, in this order:

- **Turn Snow Off** while the snow is on, or **Turn Snow On** while it is off;
- **Snow Intensity**: **Light**, **Moderate**, **Heavy**, **Blizzard**;
- **Snowman and Tree**;
- **Layer**: **Behind Windows**, **Above Windows**;
- **Show Fireworks** and **Show Sleigh**;
- **Settings…**.

The app MUST build the menu again each time it opens, so its ticks follow the current settings.

#### Scenario: Right-click

- **WHEN** the snow is on with the intensity **Moderate**
- **AND** the user right-clicks the Dock icon
- **THEN** the menu starts with **Turn Snow Off**
- **AND** **Moderate** is ticked under **Snow Intensity**
- **AND** **Snowman and Tree** is ticked while the tree and the snowman are shown
- **AND** separators follow **Turn Snow Off**, **Layer** and **Show Sleigh**

#### Scenario: Paused

- **WHEN** the snow is paused
- **THEN** a pause line comes before **Turn Snow Off** (see `auto-pause`)

### Requirement: The menu bar snowflake and its menu

While **Menu bar icon** is on (the default), the app MUST show a snowflake in the menu bar. A click on it MUST open a menu with the items of the Dock menu, then a separator and **Quit X-mas Time**. The days left can show beside it (see `countdown`). When **Menu bar icon** is off, the snowflake MUST leave the menu bar.

#### Scenario: Menu bar menu

- **WHEN** the user clicks the menu bar snowflake
- **THEN** the menu shows the Dock menu's items
- **AND** it ends with **Quit X-mas Time**

#### Scenario: Icon switched off

- **WHEN** the user turns off **Menu bar icon**
- **THEN** the snowflake leaves the menu bar
- **AND** the settings window still opens from the Dock menu, with ⌘, and by opening the app again

### Requirement: What the menu items do

The items of both menus MUST act at once:

- **Turn Snow Off** and **Turn Snow On** switch the snow, as a Dock click does.
- A **Snow Intensity** choice, **Snowman and Tree** and a **Layer** choice change the matching setting and save it (see `settings`).
- **Show Fireworks** and **Show Sleigh** start the show (see `shows`).
- **Settings…** opens the settings window.
- **Quit X-mas Time** quits the app.

#### Scenario: Choose Blizzard

- **WHEN** the user chooses **Blizzard** in the menu bar snowflake's menu
- **THEN** the snow becomes a blizzard at once
- **AND** the Dock menu ticks **Blizzard**
- **AND** the app still uses **Blizzard** after a quit and a new launch

#### Scenario: Hide the tree and the snowman

- **WHEN** the user chooses **Snowman and Tree** while it is ticked
- **THEN** the tree and the snowman go away
- **AND** the item is no longer ticked

### Requirement: Show items only when a show can play

**Show Fireworks** and **Show Sleigh** MUST be enabled only while all of these hold: the snow is on, it is not paused, Metal is available and Reduce motion is off. Otherwise both items MUST be grey.

#### Scenario: Snow off

- **WHEN** the snow is off
- **AND** the user opens either menu
- **THEN** **Show Fireworks** and **Show Sleigh** are grey

### Requirement: The app menu

While the app is the active app, for example with the settings window in front, the menu bar MUST show the app's menus:

- the app menu: **About X-mas Time**, **Settings…** (⌘,), **Hide X-mas Time** (⌘H), **Hide Others** (⌥⌘H), **Show All** and **Quit X-mas Time** (⌘Q);
- the **Window** menu: **Minimize** (⌘M) and **Close** (⌘W).

**About X-mas Time** MUST open the settings window on its **About** tab.

#### Scenario: About

- **WHEN** the settings window is in front
- **AND** the user chooses **About X-mas Time**
- **THEN** the settings window shows the **About** tab

#### Scenario: Quit with the keyboard

- **WHEN** the settings window is in front
- **AND** the user presses ⌘Q
- **THEN** the app quits

### Requirement: The keyboard shortcut

While **Keyboard shortcut ⌃⌥⌘S** is on (the default), ⌃⌥⌘S MUST switch the snow on or off from any app, as a Dock click does. The keys are fixed, and the user cannot change them. The shortcut MUST work without any permission. When the switch is off, the app MUST give the shortcut back to the system.

#### Scenario: From another app

- **WHEN** another app is in front
- **AND** the user presses ⌃⌥⌘S
- **THEN** the snow goes on or off

#### Scenario: Switch off

- **WHEN** the user turns off **Keyboard shortcut ⌃⌥⌘S**
- **AND** presses ⌃⌥⌘S
- **THEN** the snow does not change

### Requirement: A shortcut that another app holds

The app MUST NOT share ⌃⌥⌘S with another app. When another app already holds it, the shortcut does not work, and the **General** tab MUST say that another app already uses it. Everything else keeps working. The app cannot see a system shortcut that takes the same keys, and it does not report one.

#### Scenario: Shortcut taken

- **WHEN** another app holds ⌃⌥⌘S
- **AND** the user opens the **General** tab
- **THEN** a line under the switch says that another app already uses this shortcut

### Requirement: Shortcuts actions

The app MUST offer four actions in the Shortcuts app: **Turn Snow On**, **Turn Snow Off**, **Toggle Snow** and **Set Snow Intensity**. **Set Snow Intensity** has one parameter, **Intensity**, with **Light**, **Moderate**, **Heavy** and **Blizzard**. It saves the choice as the menus do. The app offers no Siri phrases.

#### Scenario: Set the intensity

- **WHEN** the user runs **Set Snow Intensity** with **Heavy**
- **THEN** the snow becomes heavy
- **AND** both menus tick **Heavy**

#### Scenario: Turn on when on

- **WHEN** the snow is on
- **AND** the user runs **Turn Snow On**
- **THEN** nothing changes

### Requirement: Shortcuts while the app is quit

Running an action while the app is quit MUST launch the app, and the launch switches the snow on with its reveal. **Toggle Snow** in the first 2 seconds after the app starts MUST act as **Turn Snow On**. So **Toggle Snow** on a quit app ends with snow.

#### Scenario: Toggle Snow on a quit app

- **WHEN** the app is quit
- **AND** the user runs **Toggle Snow**
- **THEN** the app opens
- **AND** the snow is on

#### Scenario: Toggle Snow later

- **WHEN** the app has run for 3 seconds with the snow on
- **AND** the user runs **Toggle Snow**
- **THEN** the snow goes off

### Requirement: Open at login

**Open at login** is off by default. Turning it on or off MUST add or remove the app itself as a login item through macOS. The switch MUST always show what macOS reports. The app reads that again when the **General** tab appears and each time the app becomes active.

#### Scenario: Turn on

- **WHEN** the user turns on **Open at login**
- **AND** macOS accepts the login item
- **THEN** the switch stays on
- **AND** the app opens when the user logs in

#### Scenario: Changed in System Settings

- **WHEN** the user removes X-mas Time from the login items in **System Settings**
- **AND** comes back to the app
- **THEN** the switch shows off

### Requirement: Open at login needs approval

When macOS asks the user to approve the login item, the switch MUST show off. A line under it MUST ask the user to allow X-mas Time in **System Settings**. The button **Open Login Items Settings…** MUST open that place.

#### Scenario: Approval needed

- **WHEN** the user turns on **Open at login**
- **AND** macOS asks for approval
- **THEN** the switch shows off
- **AND** a line asks the user to allow X-mas Time in **System Settings**
- **AND** **Open Login Items Settings…** appears

### Requirement: Open at login when macOS refuses

When macOS does not take the change, a line under **Open at login** MUST say so. The line points to **System Settings** > **General** > **Login Items & Extensions**. The app MUST NOT try another way, such as a helper app or a script.

- macOS refuses to add the app: the switch goes back off, and the line gives macOS's reason.
- macOS adds nothing but gives no error: the line says that macOS did not add the app.
- macOS refuses to remove the app: the switch stays on, and the line gives the reason.

#### Scenario: Refused

- **WHEN** the user turns on **Open at login**
- **AND** macOS refuses with a reason
- **THEN** the switch goes back off
- **AND** the line under it shows that reason

#### Scenario: Removal refused

- **WHEN** the user turns off **Open at login**
- **AND** macOS refuses to remove the app
- **THEN** the switch stays on
- **AND** the line under it says that X-mas Time could not be removed
