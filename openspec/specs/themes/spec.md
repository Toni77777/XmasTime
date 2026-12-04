# themes Specification

## Purpose

A theme is a look for the scene. It sets the shapes and colors of the tree, the snowman, the sign, the gifts and the bulbs, and the look of the snowflakes. The app has two themes, **Classic** and **Frost**, and people can add new ones.

## Requirements

### Requirement: A theme sets the figures

A theme MUST set the shapes and colors of these figures:
- the tree, with the places of its bulbs and of its 24 ornaments;
- the snowman's snowballs, buttons, hat, scarf and arms;
- the sign's post and board, and how much the board tilts;
- the three gifts.

#### Scenario: The user picks Frost

- **WHEN** the user picks **Frost** in **Theme**
- **THEN** the tree, the snowman, the sign and the gifts take Frost's look

### Requirement: A theme sets the colors around the figures and the snowflakes

A theme MUST set the colors of the sign's text, the snowman's face and nose, the garland's wire, the star's halo and the outline of the snow on the figures. It MUST set the glass of the bulbs on the garland and on the tree. It MUST also set the shape of the near snowflakes and the color of all snowflakes.

#### Scenario: Frost's snowflakes

- **WHEN** the user picks **Frost** in **Theme**
- **THEN** the snowflakes on every screen turn pale blue
- **AND** the near snowflakes become plates with six arms

### Requirement: What a theme does not set

A theme MUST NOT change:
- the **Lights** pattern and the **Colors** of the bulbs, which stay the user's choice;
- where the figures stand and the size of the snowman's snowballs;
- how the scene moves: blinking, waving, following the pointer, the wind;
- the sleigh, the fireworks, the star flare and the bubble.

#### Scenario: The lights keep the user's choice

- **WHEN** **Lights** is **Chase** and **Colors** is **Candy Cane**
- **AND** the user picks **Frost** in **Theme**
- **THEN** the bulbs still run in red and white
- **AND** only the shape of their glass changes

### Requirement: Classic

**Classic** MUST be the default theme. It has a green tree with rounded tier edges and a gold star with five points. The sign is a wooden board with light text. The gifts are red, teal and violet, with gold and white ribbons. The snowman wears a black top hat with a red band and a red scarf. The bulbs are round. The snowflakes are white crystals with six branched arms.

#### Scenario: A fresh install

- **WHEN** the user opens the app for the first time
- **THEN** the scene uses **Classic**

### Requirement: Frost

**Frost** MUST look clearly different from **Classic**, in ice and blue. It has blue tiers with saw-tooth edges and a star with six points. The sign is an ice plaque with dark blue text, tilted the other way. The gifts are ice, blue and lilac. The snowman wears a knitted hat and a blue scarf. The bulbs look like icicles. Frost MUST NOT use any color of Classic's tree, sign board or gifts, except white.

#### Scenario: Frost next to Classic

- **WHEN** the user switches between **Classic** and **Frost**
- **THEN** the tree, the sign, the gifts and the snowflakes change their shapes and colors

### Requirement: Choosing a theme

The user MUST choose the theme in **Theme** in the **Scene** tab. A new theme MUST show on every screen from the next frame. A running show MUST go on. When the saved theme name is unknown, the app MUST use **Classic**.

#### Scenario: A theme change during the sleigh

- **WHEN** the sleigh flies
- **AND** the user picks **Frost** in **Theme**
- **THEN** the scene shows Frost at once
- **AND** the sleigh flies on

#### Scenario: An unknown saved theme

- **WHEN** the saved theme is a name the app does not know
- **THEN** the scene uses **Classic**

### Requirement: Themes use shapes and paints only

A theme MUST draw only with shapes: filled outlines and lines. Each shape MUST have one of three paints: one color, a gradient along a line, or a round gradient. A theme MUST NOT use shaders or images. Its sizes are in scene units (see `winter-scene`).

#### Scenario: A look at a theme's figures

- **WHEN** a contributor writes a new theme
- **THEN** every shape in it is an outline or a line with one of the three paints
- **AND** the theme has no image file

### Requirement: Every figure shows on white and on black

Each figure of a theme MUST have at least one color with a contrast of 3 or more against white. It MUST also have one with a contrast of 3 or more against black. This holds for the tree, the snowman, the sign and each gift. So the scene stays visible on light and dark wallpapers.

#### Scenario: A pale theme

- **WHEN** a theme's tree uses only pale colors
- **THEN** the project's tests fail for that tree

### Requirement: Every figure stays in its space

Each figure MUST stay inside its own space around its anchor. For example, the tree stays within 80 units to each side of its base and 202 units above it. The sign's board MUST cover the text box of 108 by 44 units. Both ends of the snow on the sign MUST rest on the board.

#### Scenario: A tree that is too wide

- **WHEN** a theme's tree reaches 90 units to the side of its base
- **THEN** the project's tests fail and name the theme and the figure

### Requirement: Every theme has all its parts

Every theme MUST have 24 ornaments, 3 gifts, at least one bulb on the tree and two arms for the snowman.

#### Scenario: A missing gift

- **WHEN** a theme has only 2 gifts
- **THEN** the project's tests fail

### Requirement: Themes keep the load low

The app draws the garland and the figures from small triangles. With any theme, the garland, the tree, the snowman and the sign together MUST have fewer than 42,000 triangle corners without snow on them. With full snow on them, they MUST have fewer than 50,000. This holds on a snow window of 1512 by 945 points. The glass of a bulb MUST have the same number of corners at every screen height.

#### Scenario: A very detailed theme

- **WHEN** a theme's figures need 60,000 triangle corners
- **THEN** the project's tests fail

### Requirement: Two rules that no test checks

The bulbs on the tree's light strings MUST hang clear of the tier above them. The band around the snowman's neck MUST have the scarf's color, so it matches the scarf's flying end. No test checks these two rules, so people check them by eye.

#### Scenario: A bulb under a tier

- **WHEN** a bulb on the tree hangs under the edge of the tier above it
- **THEN** the bulb shows in front of that tier
- **AND** the contributor moves the bulb lower

### Requirement: Adding a theme

A new theme MUST come as a pull request. It needs:
- one new file in the themes folder with all its figures;
- a place in the list of themes;
- a name in the **Theme** picker in all ten languages;
- all tests passing, with the checks in this spec.

#### Scenario: A new theme is ready

- **WHEN** a contributor adds a theme with its name in all ten languages
- **AND** the tests pass
- **THEN** the theme appears in **Theme**

### Requirement: A new theme is checked by eye

The person who adds a theme MUST look at it by eye. They look in Light and Dark appearance and in both corners. They also look with all 24 ornaments and 3 gifts on the tree. No test checks Classic's look, so a change MUST leave **Classic** as it was, checked by eye.

#### Scenario: The full tree

- **WHEN** the contributor opens the app with the launch argument `-fakeDate 2026-12-24T12:00:00`
- **THEN** the tree shows all 24 ornaments and 3 gifts in the new theme
