# snowdrift Specification

## Purpose

The snowdrift is the snow that collects along the bottom of every screen. This spec says how it grows, how it settles when the snow stops, and how it looks. It also covers the snow caps that grow on the scene's figures.

## Requirements

### Requirement: The snowdrift lies along the bottom of every screen

When **Snowdrift** is on, the app MUST collect snow along the bottom edge of every screen. The snowdrift lies behind the Dock, so it shows on both sides of the Dock. The snow MUST NOT settle on windows or on the Dock. **Snowdrift** is on by default.

#### Scenario: A few minutes of snow

- **WHEN** snow falls for a few minutes
- **THEN** a white snowdrift grows along the bottom of every screen
- **AND** it shows to the left and to the right of the Dock

#### Scenario: A window in the way

- **WHEN** a window covers part of the screen
- **THEN** no snow collects on the window

### Requirement: The snowdrift grows where snowflakes land

Each snowflake that lands MUST add a little snow at the place where it lands, and half as much on each side. So the snowdrift grows unevenly, with small bumps and dips. The two ends of the screen grow as fast as the middle. Heavier snow MUST build the snowdrift faster. At **Moderate**, the snowdrift first grows about 0.03 points per second. After about 20 minutes of **Moderate** snow, it is about 35 points high on average.

#### Scenario: Blizzard and Light

- **WHEN** **Blizzard** snow falls for 1 minute on one screen
- **AND** **Light** snow falls for 1 minute on another screen
- **THEN** the **Blizzard** snowdrift holds more than 3 times as much snow

#### Scenario: Twenty minutes

- **WHEN** **Moderate** snow falls for about 20 minutes
- **THEN** the snowdrift is uneven
- **AND** it is about 35 points high on average

### Requirement: The snowdrift has a limit

The snowdrift MUST NOT be more than 60 points deep. Each part of it has its own limit, between 39 and 60 points. These limits change slowly along the screen. So a full snowdrift is wavy, not flat. On the hill, the depth counts from the top of the hill.

#### Scenario: Hours of snow

- **WHEN** snow falls for hours
- **THEN** the snowdrift stops growing
- **AND** it is between about 39 and 60 points deep, with gentle waves along the screen

### Requirement: Snow slides down steep slopes

The snowdrift is made of strips 8 points wide. When one strip is more than 3 points higher than the strip next to it, some snow MUST slide down to the lower strip. So the slopes stay soft, and no thin towers grow.

#### Scenario: Snow lands at one place

- **WHEN** many snowflakes land at the same place
- **THEN** the snow spreads to both sides
- **AND** two strips next to each other differ by not much more than 3 points

### Requirement: The snowdrift settles while the snow is off

While the snow is switched off, the snowdrift MUST sink by 0.05 points per second, but never below the ground. The app applies this when the user switches the snow on again. The first frame after the switch already shows the lower snowdrift. A full snowdrift is gone after about 20 minutes off. While the snow is paused (see `auto-pause`), the snowdrift MUST NOT change.

#### Scenario: Ten minutes off

- **WHEN** the snow is off for 10 minutes
- **AND** the user switches it on again
- **THEN** the snowdrift is 30 points lower than before, or gone where it was lower than that

#### Scenario: A pause

- **WHEN** Low Power Mode pauses the snow for an hour
- **AND** the pause ends
- **THEN** the snowdrift is exactly as high as before

### Requirement: Turning the snowdrift off

When the user turns **Snowdrift** off, the snow on the ground MUST go away at once on every screen, and no new snow collects. The snowflakes still land at the bottom. The hill under the scene stays (see `winter-scene`). When the user turns **Snowdrift** on again, the snowdrift starts from nothing.

#### Scenario: Switch off

- **WHEN** the snowdrift is high
- **AND** the user turns **Snowdrift** off
- **THEN** the snow at the bottom of every screen goes away at once
- **AND** the hill under the scene stays

#### Scenario: Switch on again

- **WHEN** the user turns **Snowdrift** on again
- **THEN** the snowdrift grows again from nothing

### Requirement: The snowdrift is not saved

The snowdrift MUST start with no snow every time the app opens. The app does not save it. A screen that the user connects later also starts with no snowdrift.

#### Scenario: Open again

- **WHEN** the user quits the app with a high snowdrift
- **AND** opens the app again
- **THEN** the bottom of the screen has no snow

### Requirement: The snowdrift follows changes of the screen

When the snow window gets wider or narrower, the snowdrift MUST keep the snow on the part that still fits. A new part on the right starts with no snow. When only the height of the snow window changes, the snowdrift MUST stay as it is.

#### Scenario: A wider screen

- **WHEN** the user picks a wider resolution
- **THEN** the old snowdrift stays where it was
- **AND** the new strip on the right starts with no snow

#### Scenario: The menu bar hides

- **WHEN** the menu bar hides itself
- **THEN** the snowdrift does not change

### Requirement: Snow lies on the hill

On the scene's screen, the snowdrift MUST lie on top of the hill (see `winter-scene`). The snowflakes MUST NOT fall through the hill. They land on it and add snow there.

#### Scenario: Snow on the hill

- **WHEN** snow falls on the scene's screen
- **THEN** the snowflakes land on the hill
- **AND** snow collects on top of the hill

### Requirement: How the snowdrift looks

The snowdrift MUST be white at its top and turn a cool, pale blue toward the bottom of the screen. A thin, cool blue edge, about 1.5 points wide, MUST fade out just above its top. This edge keeps the snowdrift visible on light wallpapers. It is stronger in Light appearance than in Dark appearance, like the snowflakes' shadow (see `snowfall`).

#### Scenario: White wallpaper

- **WHEN** the Mac is in Light appearance
- **AND** the wallpaper is white
- **THEN** the top of the snowdrift has a thin blue edge
- **AND** the user can see where the snowdrift ends

### Requirement: Snow caps grow on the scene

While the snow falls, snow caps MUST grow on the scene's figures: on the tree's branches and top, on the sign's board, on the snowman's hat and on the gifts. They grow faster in heavier snow. Full snow caps take about 16 minutes at **Light**, about 10 minutes at **Moderate** and about 5 minutes at **Blizzard**. The snow caps start with no snow when the app opens. They do not depend on the **Snowdrift** setting.

#### Scenario: Ten minutes of Moderate snow

- **WHEN** **Moderate** snow falls for about 10 minutes
- **THEN** the tree, the sign, the snowman's hat and the gifts wear full snow caps

#### Scenario: Snowdrift off

- **WHEN** **Snowdrift** is off
- **AND** snow falls
- **THEN** the snow caps still grow

### Requirement: Snow caps melt while the snow is off

While the snow is switched off, the snow caps MUST melt. Full snow caps are gone after about 21 minutes off. The app applies this when the user switches the snow on again. While the snow is paused, the snow caps MUST NOT change.

#### Scenario: About 8 minutes off

- **WHEN** the snow caps are full
- **AND** the snow is off for 500 seconds
- **THEN** the snow caps are 60 % as thick as before when the snow comes back

#### Scenario: A long time off

- **WHEN** the snow is off for an hour
- **THEN** the figures have no snow caps when the snow comes back
