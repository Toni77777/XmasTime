# rendering Specification

## Purpose

Rendering is how the app draws the snow and the scene on the screen. This spec covers Metal, the order of the layers, the frame rate, when the app draws nothing, the load on the Mac, and what happens when Metal is missing.

## Requirements

### Requirement: Metal draws everything in the snow windows

The app MUST draw everything in the snow windows with Metal, Apple's system for drawing with the graphics chip. This covers the snowflakes, the snowdrift, the garland, the scene, the sign's text and the shows. SwiftUI is used only for the settings window. The app MUST NOT use image files (such as PNG or JPEG) for anything it draws. Every figure is made of shapes. A shape has a plain color, a straight color blend or a round color blend.

#### Scenario: The snow is on

- **WHEN** the snow is on
- **THEN** Metal draws every snowflake, bulb and figure
- **AND** the app loads no image file to draw them

### Requirement: Smooth edges

Every edge MUST look smooth. A shape's edge fades out over about 1 point. A snowflake's edge fades over about 1.5 points.

#### Scenario: A round shape

- **WHEN** the app draws a round bulb or an ornament
- **THEN** its edge has no steps between pixels

### Requirement: Layers in a fixed order

Each frame MUST draw its layers in this order, from back to front:

- the far snowflakes;
- the garland's wire and bulbs;
- the snowdrift, with the hill under the scene;
- the scene: the tree, the snowman, the sign, the gifts and the bubble;
- the text on the sign and in the bubble;
- the near snowflakes;
- the sleigh;
- the glow: the bulbs' glow, the star's halo and flare, the fireworks and the sleigh's sparks.

Snowflakes in the nearer 55 % of the depth count as near snowflakes (see `snowfall`).

#### Scenario: A near snowflake passes the sign

- **WHEN** a near snowflake falls past the sign
- **THEN** the snowflake covers the sign's text

#### Scenario: A far snowflake passes the tree

- **WHEN** a far snowflake falls past the tree
- **THEN** the tree hides the snowflake

### Requirement: Glow and appearance

In Dark appearance, the glow MUST add light to what is under it. In Light appearance, the glow MUST cover what is under it like paint, so it stays visible on a white background. The app MUST follow a change between Light and Dark appearance from the next frame, with no restart. The same change sets the strength of the snowflakes' shadow (see `snowfall`).

#### Scenario: White wallpaper

- **WHEN** the Mac is in Light appearance
- **AND** a bulb glows over a white wallpaper
- **THEN** the user can see the glow

#### Scenario: Switch to Dark

- **WHEN** the user switches the Mac to Dark appearance
- **THEN** the glow adds light from the next frame

### Requirement: Sharp text

The app MUST draw text at the pixel scale of its screen, so the text stays sharp. For example, it uses 2 pixels per point on a Retina screen. The app MUST make the image of a text again only when the text or the screen's scale changes.

#### Scenario: The same day count

- **WHEN** the sign shows the same text for many frames
- **THEN** the app makes the text's image only once

#### Scenario: A new text

- **WHEN** the sign's text changes
- **THEN** the app makes a new image of the text

### Requirement: Frame rate

Each snow window MUST draw 60 frames per second by default, also on a screen that can show 120 frames per second. The frame rate is lower in two cases (see `auto-pause`):

- at serious heat, every screen that does not rest draws half its frame rate;
- a screen that rests for a full-screen app draws 2 frames per second.

#### Scenario: Default

- **WHEN** the user opens the app
- **THEN** every snow window draws 60 frames per second

### Requirement: A hidden frame rate for tests

A hidden setting, `frameRate`, MUST lower the normal frame rate to 30 when its value is 30. It exists to compare the load, for example with the launch argument `-frameRate 30`. Any other value MUST give 60. At serious heat, a frame rate of 30 drops to 15.

#### Scenario: Hidden setting

- **WHEN** the user opens the app with `-frameRate 30`
- **THEN** every snow window draws 30 frames per second

#### Scenario: Unknown value

- **WHEN** `frameRate` is 240
- **THEN** every snow window draws 60 frames per second

### Requirement: Nothing is drawn while the snow is hidden

While the snow is off, and while a pause hides it (see `auto-pause`), the app MUST NOT draw any frame. Windows that cover the snow MUST NOT stop the drawing. While the snow is on and not paused, each snow window draws at its frame rate.

#### Scenario: Snow off

- **WHEN** the user switches the snow off
- **THEN** no snow window draws a frame

#### Scenario: Covered by windows

- **WHEN** the layer is **Behind Windows**
- **AND** app windows cover the whole desktop
- **THEN** every snow window still draws

### Requirement: One clock and no jumps

On each screen, the snowflakes, the snowdrift, the garland, the snowman and the shows MUST all move on one clock. This clock stands still while the snow is hidden. When the snow shows again, everything MUST go on from where it stopped. One frame MUST move things by at most 0.05 seconds. So a late frame, or a stall such as sleep, never makes the snow jump. The date and the countdown follow the Mac's own clock instead (see `countdown`).

#### Scenario: After a pause

- **WHEN** the snow is paused for an hour
- **AND** the pause ends
- **THEN** every snowflake and bulb is where it was when the pause began
- **AND** a running show goes on from where it stopped

#### Scenario: A long stall

- **WHEN** the Mac stops for an hour between two frames
- **THEN** the next frame moves the snow by only 0.05 seconds

### Requirement: Load on the Mac

With the default settings, the app MUST use about 10–15 % of one CPU core on an M1 Pro Mac at 60 frames per second. While the snow is off, or a pause hides it, the app MUST use about 0 % of the CPU. While every screen rests for a full-screen app, it uses only a few percent.

#### Scenario: Default settings

- **WHEN** the snow runs with the default settings on an M1 Pro Mac
- **THEN** the app uses about 10–15 % of one CPU core

#### Scenario: Snow off

- **WHEN** the snow is off
- **THEN** the app uses about 0 % of the CPU

### Requirement: A limit on shapes

On a snow window of 1512 × 945 points, the garland and the scene together MUST stay under 42,000 vertices per frame without snow caps. With full snow caps, they MUST stay under 50,000. A vertex is a corner of the small triangles that Metal draws. This limit MUST hold for every theme.

#### Scenario: A new theme

- **WHEN** a contributor adds a theme
- **THEN** the garland and the scene in that theme stay under these limits

### Requirement: Still parts are not built again

The app MUST NOT build the still parts of the scene again in every frame. The sign, the tree, its ornaments and the gifts MUST be built again only when they change in a way the user can see. For example, the snow under them or on them grows, a new ornament comes, or the theme changes. A screen without the scene MUST NOT build them at all.

#### Scenario: Nothing changes

- **WHEN** the snow under the figures and on them does not change for many frames
- **THEN** the app builds the sign and the tree only once

#### Scenario: A screen without the scene

- **WHEN** a screen shows only the snow and the garland
- **THEN** the app builds no sign and no tree for it

### Requirement: Metal is missing

When the app cannot use Metal, it MUST keep running without a crash. This happens when the Mac has no Metal device, or when the app cannot prepare its drawing. Then:

- the app shows no snow window (see `overlay-windows`);
- the **Snow** tab of the settings window starts with the line **This Mac cannot draw the snow: Metal is not available.**;
- the Dock icon and the menu bar snowflake look grey (see `app-icon`);
- **Show Fireworks** and **Show Sleigh** are disabled (see `controls`).

#### Scenario: No Metal device

- **WHEN** the Mac has no Metal device
- **AND** the user opens the app
- **THEN** the app runs without snow
- **AND** the **Snow** tab explains that Metal is not available
- **AND** the Dock icon is grey
