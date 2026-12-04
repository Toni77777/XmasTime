# reduce-motion Specification

## Purpose

When the user turns on Reduce motion in macOS, the app keeps the desktop calm. The snow falls sparse and slow, the garland hangs still, nothing follows the pointer, and the big moving shows stay away.

## Requirements

### Requirement: The app follows the system setting

The app MUST read Reduce motion from **System Settings** > **Accessibility** > **Display** at launch. It MUST follow every change at once, with no restart. The app has no setting of its own for it.

#### Scenario: Turned on while the app runs

- **WHEN** the snow is falling
- **AND** the user turns on Reduce motion
- **THEN** the snow becomes calm at once

### Requirement: Calm snow

While Reduce motion is on, the snow MUST fall like **Light** at half speed, whatever intensity the user chose. It has the flakes of **Light**, and they fall and drift in the wind half as fast. The chosen intensity stays ticked in the menus and in the settings, and the user can still change it. When Reduce motion turns off, the chosen intensity MUST come back at once.

#### Scenario: Blizzard chosen

- **WHEN** the intensity is **Blizzard**
- **AND** Reduce motion is on
- **THEN** few flakes fall, and they fall slowly
- **AND** the menus still tick **Blizzard**

#### Scenario: Reduce motion turned off

- **WHEN** the intensity is **Blizzard**
- **AND** the user turns off Reduce motion
- **THEN** the blizzard comes back

### Requirement: The garland hangs still

While Reduce motion is on, the garland MUST NOT sway or bob, whatever the wind does. Its lights MUST keep blinking in the chosen pattern.

#### Scenario: Windy snow

- **WHEN** Reduce motion is on
- **AND** the wind blows
- **THEN** the garland does not move
- **AND** its lights keep their pattern, such as **Twinkle**

### Requirement: Nothing follows the pointer

While Reduce motion is on, the pointer MUST NOT move anything:

- the snowflakes do not move out of its way, even when **Snowflakes avoid the pointer** is on;
- the garland does not lift under it;
- the snowman does not look at it.

In **Above Windows**, the figures still fade while the pointer is over them, because a fade moves nothing (see `winter-scene`).

#### Scenario: Pointer in the snow

- **WHEN** Reduce motion is on
- **AND** **Snowflakes avoid the pointer** is on
- **AND** the user moves the pointer into falling snow
- **THEN** the flakes fall past the pointer

#### Scenario: Pointer near the garland

- **WHEN** Reduce motion is on
- **AND** the user moves the pointer just under the garland
- **THEN** the garland stays where it hangs
- **AND** the snowman does not turn his eyes to the pointer

### Requirement: No moving shows

While Reduce motion is on, the sleigh, the fireworks and the star's flare MUST NOT play. This covers the hourly sleigh, the New Year midnight fireworks, the Christmas midnight flare, and the shows from the menus. A skipped show MUST NOT play later. **Show Fireworks** and **Show Sleigh** are disabled in both menus and in the settings window.

#### Scenario: On the hour

- **WHEN** Reduce motion is on
- **AND** the clock reaches a full hour
- **THEN** no sleigh flies

#### Scenario: New Year midnight while counting to Christmas

- **WHEN** Reduce motion is on
- **AND** the holiday is **Christmas (December 25)**
- **AND** the clock reaches midnight on January 1
- **THEN** no fireworks play
- **AND** the sign keeps its day count instead of the New Year greeting

#### Scenario: Menus

- **WHEN** Reduce motion is on
- **AND** the user opens the Dock menu
- **THEN** **Show Fireworks** and **Show Sleigh** are grey

### Requirement: Running shows end at once

When Reduce motion turns on, a running sleigh, fireworks or star flare MUST end at once. A running reveal or lift MUST end at once too, and the snow windows go to the chosen layer (see `overlay-windows`).

#### Scenario: Fireworks from the menu

- **WHEN** fireworks started from a menu are playing above the windows
- **AND** the user turns on Reduce motion
- **THEN** the fireworks stop at once
- **AND** the snow goes back behind the windows when the layer is **Behind Windows**

### Requirement: Reduce motion is not a pause

Reduce motion MUST NOT pause the snow. The Dock icon gets no pause badge, and the menus show no pause line.

#### Scenario: Dock icon

- **WHEN** Reduce motion is on
- **AND** the snow is on
- **THEN** the Dock icon is the usual bright icon

### Requirement: Small moves stay

Reduce motion MUST NOT change anything else. These things go on as usual:

- the snowdrift and the snow caps on the figures;
- the sign, the ornaments, the ornament pop and the gifts;
- the bright star from the last day before the holiday;
- the snowman's blink and wave, and the first-launch bubble;
- the reveal at switch-on;
- the hourly melody (see `hourly-melody`).

#### Scenario: Hourly melody

- **WHEN** Reduce motion is on
- **AND** **Play a melody every hour** is on
- **AND** the clock reaches a full hour
- **THEN** the melody plays without the sleigh

#### Scenario: Switch on

- **WHEN** Reduce motion is on
- **AND** the user switches the snow on
- **THEN** the snow shows above the windows for 10 seconds, as usual
