# garland Specification

## Purpose

The garland is a string of lights that hangs under the menu bar on every screen. This spec says how it hangs and sways, how it lifts out of the pointer's way, how its lights blink, which colors they have, and how they glow.

## Requirements

### Requirement: The garland hangs under the menu bar on every screen

When **Garland** is on, the app MUST hang a garland along the top edge of the snow window on every screen, right under the menu bar. The garland goes from the left edge to the right edge of the snow window. It shows on every screen, also on screens without the scene. **Garland** is on by default.

#### Scenario: Two screens

- **WHEN** the Mac has two screens
- **AND** the snow is on
- **THEN** a garland hangs right under the menu bar on both screens

#### Scenario: Garland off

- **WHEN** the user turns **Garland** off
- **THEN** no garland hangs on any screen
- **AND** the pointer lifts nothing at the top of the screen

### Requirement: Spans and bulbs

The garland MUST hang in spans between points on the top edge. Each span sags in a soft curve and holds 3 bulbs. The garland's size follows the height of the snow window. It uses the scene unit: 1 unit is 1/690 of the snow window's height (see `winter-scene`). A span is about 78 units long and sags about 13 units in the middle. The app uses the whole number of spans that fits the width best, from 1 to 64.

#### Scenario: A 14-inch MacBook Pro

- **WHEN** the snow window is 1512 × 945 points
- **THEN** the garland has 14 spans, each 108 points long
- **AND** it has 42 bulbs
- **AND** each span sags about 18 points in the middle

#### Scenario: A very low snow window

- **WHEN** the snow window is only 10 points high
- **THEN** the garland has 64 spans, not more

### Requirement: The garland sways

The garland MUST move gently all the time. Each span bobs up and down a little and swings from side to side. The wind of the snow (see `snowfall`) MUST push the wire sideways, so a gust moves the garland more. While Reduce motion is on, the garland hangs still (see `reduce-motion`).

#### Scenario: Wind to the right

- **WHEN** the wind blows to the right
- **THEN** the middle of every span moves to the right

#### Scenario: Wind to the left

- **WHEN** the wind blows to the left
- **THEN** the middle of every span moves to the left

### Requirement: The garland lifts out of the pointer's way

When the pointer comes near a span, the span MUST lift out of the way. The span nearest the pointer rises to the top edge of the snow window and out of sight, so the space under the menu bar is clear. Spans a little farther away rise less. The garland reacts inside 95 units around the middle of each span: about 130 points on a snow window 945 points high. The pointer also counts when it is in the menu bar above the snow window.

#### Scenario: Pointer in the menu bar

- **WHEN** the user moves the pointer into the menu bar, right above a span
- **THEN** that span rises out of the way
- **AND** the spans next to it rise a little
- **AND** spans far away do not move

### Requirement: The lift moves smoothly

A span MUST rise and fall smoothly: it moves most of the way in about a quarter of a second. It hangs down again when the pointer leaves. When a span rises more than about halfway, its bulbs turn to point up, away from the wire. The lift MUST NOT depend on **Snowflakes avoid the pointer**.

#### Scenario: Pointer leaves

- **WHEN** the pointer moves away from the garland
- **THEN** the span hangs down again within about a quarter of a second

#### Scenario: Snowflakes do not avoid the pointer

- **WHEN** **Snowflakes avoid the pointer** is off
- **AND** the pointer comes near a span
- **THEN** the span still lifts

### Requirement: Light patterns

The user MUST be able to choose how the bulbs light up in **Lights**. The default is **Twinkle**:

- **Twinkle**: each bulb gets brighter and dimmer on its own, at its own speed.
- **Wave**: light rolls from left to right. Each bulb gets bright about every 2 seconds.
- **Chase**: lit bulbs run from left to right, 7 bulbs per second. In each group of 5 bulbs, 1 is fully lit, 1 half lit and 3 dim.
- **Steady**: every bulb stays lit, with only a very small change.

#### Scenario: Chase

- **WHEN** the user picks **Chase**
- **THEN** a bright bulb runs from left to right along the garland
- **AND** the next bulb lights up 1/7 of a second later

#### Scenario: Steady

- **WHEN** the user picks **Steady**
- **THEN** every bulb stays almost fully lit

### Requirement: Bulbs never go dark

A bulb MUST never go fully dark: its brightness stays between 10 % and 100 % in every pattern. The patterns MUST keep running after the app runs for months.

#### Scenario: Twinkle

- **WHEN** the pattern is **Twinkle**
- **THEN** a bulb at its dimmest is still a little lit

#### Scenario: Months of running

- **WHEN** the app has run for months
- **THEN** the bulbs still change their brightness

### Requirement: Light colors

The user MUST be able to choose the bulbs' colors in **Colors**. The default is **Multicolor**:

- **Multicolor**: red, yellow, green, blue and pink bulbs, in this order along the garland.
- **Warm White**: every bulb is warm white.
- **Candy Cane**: red and white bulbs, one after the other.

The bulbs on the tree use the same **Lights** and **Colors** (see `winter-scene`). A new choice MUST show on every screen at once.

#### Scenario: Candy Cane

- **WHEN** the user picks **Candy Cane**
- **THEN** the bulbs are red and white, one after the other, on every screen

### Requirement: The theme and the garland

The theme MUST set the color of the wire and the shape of the bulbs (see `themes`). For example, **Classic** has round bulbs and **Frost** has icicles. The wire has one color in Light appearance and another in Dark appearance. The theme MUST NOT change the light pattern or the colors: they stay the user's choice in every theme.

#### Scenario: Frost

- **WHEN** the user picks **Frost** in **Theme**
- **THEN** the bulbs look like icicles
- **AND** they keep the chosen **Lights** and **Colors**

### Requirement: Bulbs glow

Every bulb MUST have a soft, round glow in its own color. A brighter bulb has a bigger and stronger glow. At full brightness, the glow reaches 24 units from the bulb: about 33 points on a snow window 945 points high. A dim bulb also looks darker. A bright bulb shows its full color, with a small white shine. The glow is drawn over the snowflakes (see `rendering`).

#### Scenario: Full brightness

- **WHEN** a bulb is fully lit
- **THEN** it shows its full color
- **AND** a soft glow in the same color reaches about 33 points around it

#### Scenario: Dim bulb

- **WHEN** a bulb is dim
- **THEN** the bulb looks darker
- **AND** its glow is smaller and weaker

### Requirement: The star's flare lights the bulbs

During the star's flare at Christmas midnight (see `shows`), every bulb on the scene's screen MUST light up fully for a moment. This covers the garland and the tree. Then the bulbs MUST go back to their pattern. The garlands on other screens do not change.

#### Scenario: Christmas midnight

- **WHEN** the star flares at midnight on December 25
- **THEN** every bulb of the garland on the scene's screen shines at full brightness at the peak of the flare
- **AND** the garland on another screen keeps its usual pattern
