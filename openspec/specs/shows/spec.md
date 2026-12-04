# shows Specification

## Purpose

Shows are short moments of motion on the scene's screen: the New Year fireworks, the Christmas star flare and the sleigh every hour. The user can also start the fireworks and the sleigh at any time. Shows never change the date or the sign.

## Requirements

### Requirement: The New Year fireworks

At local midnight on January 1, the app MUST show fireworks for about 60 seconds, for every holiday choice. A burst of colored sparks comes about every half second. The bursts appear between 12% and 88% of the screen's width, in the upper half of the screen. The sparks fly out, slow down, fall and fade within 2 seconds. At this midnight the sleigh MUST NOT fly.

#### Scenario: New Year's midnight

- **WHEN** the app runs at midnight between December 31 and January 1
- **THEN** fireworks burst on the scene's screen for about 60 seconds
- **AND** no sleigh flies

#### Scenario: Christmas is the holiday

- **WHEN** the holiday is **Christmas (December 25)**
- **AND** New Year's midnight comes
- **THEN** the fireworks still play

### Requirement: The Christmas star flare

At local midnight on December 25, the tree's star MUST flare for 3.5 seconds, for every holiday choice. A soft glow and twelve turning rays grow around the star and fade. During the flare, every bulb on the tree and on the garland of the same screen MUST shine at full brightness. There MUST be no fireworks at Christmas. The flare MUST NOT play when the tree is not shown.

#### Scenario: Christmas midnight

- **WHEN** the app runs at midnight between December 24 and December 25
- **THEN** the star flares for 3.5 seconds
- **AND** every bulb on that screen shines at full brightness
- **AND** the sleigh of that hour flies too

#### Scenario: The tree is hidden

- **WHEN** **Tree and snowman** is off at Christmas midnight
- **THEN** no flare plays

### Requirement: The sleigh every hour

When **Sleigh every hour** is on (the default), a sleigh MUST cross the scene's screen at every full hour of local time. It is a flat shape of a sleigh with three reindeer. It flies from left to right through the top third of the screen in 9 seconds. A trail of golden sparks follows it. It MUST be dark in Light appearance and light in Dark appearance.

#### Scenario: A full hour

- **WHEN** the local time reaches 15:00
- **THEN** a sleigh crosses the top third of the screen from left to right in 9 seconds

#### Scenario: The user switches the sleigh off

- **WHEN** **Sleigh every hour** is off
- **THEN** no sleigh flies at the full hour
- **AND** **Show Sleigh** still starts a sleigh

### Requirement: Show Fireworks and Show Sleigh

**Show Fireworks** MUST start 15 seconds of fireworks at once. **Show Sleigh** MUST start one sleigh at once. Both are in the Dock icon's menu, in the menu bar snowflake's menu, and as buttons in the **Scene** tab of the settings window. They MUST be grey and do nothing unless all of these are true:
- the snow is on;
- the snow is not paused;
- the Mac can draw the snow with Metal;
- Reduce motion is off.

#### Scenario: The user starts the fireworks

- **WHEN** the snow is on and not paused
- **AND** the user chooses **Show Fireworks**
- **THEN** fireworks burst at once for about 15 seconds

#### Scenario: The snow is off

- **WHEN** the snow is off
- **THEN** **Show Fireworks** and **Show Sleigh** are grey in both menus and in the settings window

### Requirement: Shows started by hand never change the date or the sign

**Show Fireworks** and **Show Sleigh** MUST NOT change the date. They MUST NOT change the sign's text. The sign MUST keep showing what the Mac's clock says (see `countdown`).

#### Scenario: Fireworks in December

- **WHEN** it is noon on December 4
- **AND** the user chooses **Show Fireworks** and then **Show Sleigh**
- **THEN** the sign keeps showing "21 days" and "until Christmas"

### Requirement: A show started by hand comes above the windows

A show started with **Show Fireworks** or **Show Sleigh** MUST hold the snow above all windows while it plays: about 17 seconds for the fireworks and 9 seconds for the sleigh. Then the snow MUST go back to the chosen **Layer** at once. Shows that come at their time by the clock MUST NOT lift the snow.

#### Scenario: Windows cover the desktop

- **WHEN** **Layer** is **Behind Windows**
- **AND** windows cover the desktop
- **AND** the user chooses **Show Sleigh**
- **THEN** the sleigh flies above the windows
- **AND** after 9 seconds the snow goes back behind the windows

#### Scenario: The hourly sleigh behind windows

- **WHEN** **Layer** is **Behind Windows**
- **AND** the sleigh comes at a full hour
- **THEN** it flies behind the windows

### Requirement: Shows play only on the scene's screen

Every show MUST play only on the scene's screen (see `winter-scene`). The fireworks and the sleigh MUST play also when the tree and the snowman are hidden. They MUST also play when the screen is too narrow for the figures.

#### Scenario: Two screens

- **WHEN** two screens are connected
- **AND** the sleigh comes at a full hour
- **THEN** it flies only on the scene's screen

#### Scenario: The tree and the snowman are hidden

- **WHEN** **Tree and snowman** is off
- **AND** the user chooses **Show Sleigh**
- **THEN** the sleigh flies on the scene's screen

### Requirement: A show by the clock needs its moment seen live

The app MUST start a show by the clock only when it sees the moment pass while it runs. It looks at the clock with every frame it draws. If more than 2 seconds pass between two looks, it MUST NOT start a show for that time. The app MUST NOT start a missed show later. So nothing plays late after a sleep, a lock, a pause, a switch-off, a clock change or a time zone change.

#### Scenario: The Mac sleeps at New Year's midnight

- **WHEN** the Mac sleeps from 23:50 on December 31 to 00:10 on January 1
- **THEN** no fireworks play after it wakes

#### Scenario: The user sets the clock past a full hour

- **WHEN** it is 14:30
- **AND** the user sets the clock to 15:05
- **THEN** no sleigh flies

### Requirement: One show of each kind at a time

While a show runs, a second show of the same kind MUST NOT start. The running show goes on. Shows of different kinds can run together.

#### Scenario: Show Sleigh twice

- **WHEN** the user chooses **Show Sleigh** twice within a few seconds
- **THEN** only one sleigh flies

#### Scenario: Fireworks at midnight

- **WHEN** the New Year fireworks run
- **AND** the user chooses **Show Fireworks**
- **THEN** no second fireworks start

### Requirement: Shows wait while the snow is off or paused

A running show MUST stand still while the snow is off or paused. It MUST go on from the same point when the snow comes back.

#### Scenario: The screen locks during the sleigh

- **WHEN** the sleigh is in the middle of the screen
- **AND** the screen locks
- **AND** the user unlocks it later
- **THEN** the sleigh goes on from the middle of the screen

### Requirement: When shows end early

When the scene moves to another screen, the shows on the old screen MUST end at once. A new theme MUST NOT stop a show. Reduce motion ends the sleigh, the fireworks and the star flare and keeps them away (see `reduce-motion`).

#### Scenario: The user picks another screen during the fireworks

- **WHEN** fireworks run on the scene's screen
- **AND** the user picks another screen in **Screen**
- **THEN** the fireworks end

#### Scenario: The user picks another theme during the sleigh

- **WHEN** the sleigh flies
- **AND** the user picks **Frost** in **Theme**
- **THEN** the same sleigh flies on
