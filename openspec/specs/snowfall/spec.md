# snowfall Specification

## Purpose

The snowfall is the snow that falls on every screen. This spec says how the snowflakes look and move: their depth, the wind, the four intensity levels, the pointer and the shadow. It also sets the limits on the number of snowflakes.

## Requirements

### Requirement: Snow falls on every screen

The app MUST show falling snow in the snow window of every screen while the snow is on and not paused. The snowflakes fall from the top edge of the snow window down to the bottom of the screen. When a snow window first starts, its snowflakes MUST already fill the whole height of the window.

#### Scenario: The app opens

- **WHEN** the user opens the app
- **THEN** snowflakes are already spread over the whole height of every screen
- **AND** they fall down

#### Scenario: Two screens

- **WHEN** the Mac has two screens
- **THEN** the snow falls on both screens

### Requirement: Snowflakes have depth

Every snowflake MUST have its own depth, from far to near. Near snowflakes are bigger, fall faster and are less see-through than far ones:

- The farthest snowflakes are soft dots about 2 points across. They are faint and fall about 20 points per second.
- The nearest snowflakes are up to about 15 points across. They are fully white and fall about 85 points per second at **Moderate**.

The nearer snowflakes fall in front of the scene, and the farther ones behind it (see `rendering`).

#### Scenario: Snow seen from close

- **WHEN** the user looks at the falling snow
- **THEN** big, clear snowflakes fall fast
- **AND** small, faint snowflakes fall slowly

### Requirement: Near snowflakes are crystals

Snowflakes with a radius of 2.6 points or more MUST look like crystals with six arms. Smaller snowflakes MUST look like soft round dots. Each snowflake turns slowly as it falls, at most about one full turn in 6 seconds. The theme sets the crystals' shape and the color of all snowflakes (see `themes`).

#### Scenario: A near snowflake

- **WHEN** a near snowflake falls past
- **THEN** it has six arms
- **AND** it turns slowly

#### Scenario: A far snowflake

- **WHEN** a far snowflake falls past
- **THEN** it is a small round dot

### Requirement: Wind and sway

All snowflakes on one screen MUST move with the same wind. The wind blows to the left and to the right and changes slowly. About once a minute, a gust makes it up to 2.2 times as strong for a few seconds. Near snowflakes move more than 3 times as much with the wind as far ones. Each snowflake also sways a little from side to side, about every 5 seconds.

#### Scenario: A gust

- **WHEN** a gust comes
- **THEN** the snowflakes blow sideways faster for a few seconds
- **AND** then the wind calms down again

### Requirement: Snowflakes come back on the other side

A snowflake that the wind blows off one side of the snow window MUST come back on the other side. It moves across about 40 points outside the edge, so it never pops up inside the window.

#### Scenario: Strong wind to the right

- **WHEN** the wind blows a snowflake off the right edge of the screen
- **THEN** the snowflake comes in again from the left edge
- **AND** it keeps falling

### Requirement: Four intensity levels

The user MUST be able to choose one of four intensity levels: **Light**, **Moderate**, **Heavy** and **Blizzard**. The default is **Moderate**. The user chooses the level in the settings and in the menus (see `settings` and `controls`). On an area of 1512 × 982 points, the levels give these numbers of snowflakes:

- **Light**: 66;
- **Moderate**: 199;
- **Heavy**: 530;
- **Blizzard**: 1200.

A bigger or smaller snow window gets more or fewer snowflakes, in proportion to its area.

#### Scenario: A 14-inch MacBook Pro

- **WHEN** the snow window is 1512 × 945 points
- **AND** the level is **Moderate**
- **THEN** 191 snowflakes fall on it

### Requirement: Heavier snow falls faster

A heavier level MUST make the snowflakes fall faster and the wind blow harder. At **Blizzard**, the snowflakes fall about 1.6 times as fast as at **Light**, and the wind is about 2 times as strong. While Reduce motion is on, the snow is sparse and slow, whatever the level (see `reduce-motion`).

#### Scenario: Blizzard

- **WHEN** the user changes the level from **Light** to **Blizzard**
- **THEN** more snowflakes fall, and they fall faster
- **AND** the wind blows harder

### Requirement: Changing the intensity

A new intensity level MUST apply to every screen at once. When the level goes up, the new snowflakes MUST start above the top edge and fall in. When the level goes down, the extra snowflakes MUST leave only when they land. So the sky never empties at once.

#### Scenario: From Blizzard to Light

- **WHEN** the level changes from **Blizzard** to **Light**
- **THEN** the snowflakes do not vanish at once
- **AND** snow keeps falling in the upper part of the screen
- **AND** after 150 seconds, the screen has the number of snowflakes for **Light**

#### Scenario: From Moderate to Blizzard

- **WHEN** the level changes from **Moderate** to **Blizzard**
- **THEN** new snowflakes come in from above the top edge

### Requirement: Snowflake limits

The app MUST keep at most 2000 snowflakes on all screens together. Each screen gets at most its share: 2000 divided by the number of screens. When a screen is added, the share of every screen gets smaller. The extra snowflakes leave when they land, so for up to about a minute the total can be higher.

#### Scenario: Two large screens

- **WHEN** two large screens show **Blizzard**
- **THEN** each screen has at most 1000 snowflakes

#### Scenario: Very large screen

- **WHEN** one very large screen shows **Blizzard**
- **THEN** it has at most 2000 snowflakes

### Requirement: Snowflakes avoid the pointer

When **Snowflakes avoid the pointer** is on, the snowflakes MUST move out of the pointer's way. They react inside about 85 points around the pointer. The push is strongest close to the pointer. The setting is on by default. While Reduce motion is on, the snowflakes ignore the pointer (see `reduce-motion`).

#### Scenario: Pointer in the snow

- **WHEN** the setting is on
- **AND** the user moves the pointer into falling snow
- **THEN** the snowflakes near the pointer move away from it
- **AND** far fewer snowflakes stay close to the pointer

#### Scenario: Setting off

- **WHEN** the user turns **Snowflakes avoid the pointer** off
- **THEN** the snowflakes fall past the pointer

### Requirement: The push fades when the pointer leaves

When the pointer moves away, the push MUST fade within about 1 second. Then the snowflakes fall as usual again. The pointer counts only inside the snow window of its own screen. In the menu bar or on another screen, it MUST NOT push the snowflakes.

#### Scenario: Pointer leaves

- **WHEN** the pointer leaves the snow window
- **THEN** the snowflakes stop moving away within about 1 second

#### Scenario: Pointer on another screen

- **WHEN** the Mac has two screens
- **AND** the pointer is on the second screen
- **THEN** the snowflakes on the first screen fall as usual

### Requirement: A shadow keeps the snow visible

Every snowflake MUST have a thin, cool blue shadow, about 1 point wide. The shadow keeps white snow visible on light wallpapers. The app cannot see the wallpaper, so the shadow is always there. It is stronger in Light appearance (55 %) than in Dark appearance (25 %). A change between Light and Dark appearance MUST change the shadow at once, with no restart.

#### Scenario: White wallpaper

- **WHEN** the Mac is in Light appearance
- **AND** a snowflake falls over a white wallpaper
- **THEN** the snowflake is visible because of its shadow

#### Scenario: Switch to Dark

- **WHEN** the user switches the Mac to Dark appearance
- **THEN** the shadow becomes weaker on the next frame

### Requirement: Snowflakes land at the bottom

A snowflake MUST land when it reaches the top of the snowdrift, or the bottom edge of the screen where there is no snow. On the scene's screen, it lands on the hill (see `winter-scene`). It falls behind the Dock down to the bottom edge. A landed snowflake adds snow to the snowdrift (see `snowdrift`). Then a new snowflake starts just above the top edge of the snow window.

#### Scenario: A snowflake lands

- **WHEN** a snowflake reaches the snowdrift
- **THEN** it disappears
- **AND** a new snowflake starts above the top edge

#### Scenario: Behind the Dock

- **WHEN** a snowflake falls where the Dock is
- **THEN** it goes on behind the Dock to the bottom edge of the screen

### Requirement: The snow runs for months

The snow MUST keep moving smoothly when the app runs for a long time. After months of running, the wind and the sway MUST still change smoothly from one frame to the next.

#### Scenario: 115 days

- **WHEN** the app has run for 115 days
- **THEN** the wind still changes a little between two frames
- **AND** it does not jump
