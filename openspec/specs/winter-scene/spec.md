# winter-scene Specification

## Purpose

The scene is the hill, the tree, the snowman and the sign in a bottom corner of one screen. This spec says where the scene stands, how it looks and moves, and when the app does not show it. It also covers the snowman's speech bubble at the first launch.

## Requirements

### Requirement: The scene stands on one screen

The app MUST show the scene on one screen only. This spec calls it the scene's screen. The user chooses it in **Screen** in the **Scene** tab. **Main screen** is the default: the screen with the menu bar. The snow, the garland and the snowdrift appear on every screen (see `overlay-windows`).

#### Scenario: Two screens with the default setting

- **WHEN** two screens are connected
- **AND** **Screen** is **Main screen**
- **THEN** the scene stands only on the screen with the menu bar
- **AND** the other screen shows the snow, the garland and the snowdrift without the scene

#### Scenario: The user picks another screen

- **WHEN** the user picks the second screen in **Screen**
- **THEN** the scene moves to that screen at once

### Requirement: The chosen screen is not connected

When the chosen screen is not connected, the app MUST show the scene on the screen with the menu bar. The app MUST keep the user's choice. The **Screen** list shows it as **Disconnected screen**. When that screen is connected again, the scene MUST move back to it.

#### Scenario: The user unplugs the chosen screen

- **WHEN** the scene stands on an outside screen
- **AND** the user unplugs that screen
- **THEN** the scene moves to the screen with the menu bar
- **AND** **Screen** shows **Disconnected screen**

#### Scenario: The screen comes back

- **WHEN** the user plugs the same screen in again
- **THEN** the scene moves back to it

### Requirement: The scene grows with the screen

The scene MUST grow and shrink with the height of the snow window. Its sizes use a scene unit. One scene unit is 1/690 of the snow window's height. The tree is about 190 units tall, about 28% of that height.

#### Scenario: A laptop screen

- **WHEN** the snow window is 945 points high
- **THEN** one scene unit is about 1.37 points
- **AND** the tree is about 260 points tall

#### Scenario: The screen changes its height

- **WHEN** the user changes the screen's resolution
- **THEN** the scene is drawn again at the new size

### Requirement: The scene stands in a corner

The user chooses the corner in **Corner**: **Right** (the default) or **Left**. In the **Right** corner, the figures MUST stand at these distances from the right edge of the snow window:
- the middle of the sign at 335 units;
- the middle of the tree at 215 units;
- the middle of the snowman at 92 units.

In the **Left** corner, the scene MUST be a mirror image at the left edge. The text on the sign and in the bubble MUST still read from left to right.

#### Scenario: The left corner

- **WHEN** the user picks **Left** in **Corner**
- **THEN** the snowman stands nearest to the left edge, then the tree, then the sign
- **AND** the sign's text reads normally

### Requirement: The hill

The figures MUST stand on a snowy hill. The top of the hill is 87 units above the top of the Dock. The hill is flat under the figures. On the side toward the middle of the screen, it slopes down to the bottom over 330 units. On the side of the screen's edge, it drops to 80% of its height over 60 units. The snowdrift lies on the hill (see `snowdrift`).

#### Scenario: The Dock is at the bottom

- **WHEN** the Dock stands at the bottom of the scene's screen
- **THEN** the top of the hill is 87 units above the top of the Dock
- **AND** the Dock does not cover the figures

#### Scenario: The Dock is hidden or at the side

- **WHEN** the Dock is hidden or stands at the left or right side
- **THEN** the hill is about 87 units high

### Requirement: The hill comes and goes with the figures

The app MUST show the hill only on the scene's screen, and only while the tree and the snowman are shown. Without them, the ground MUST be flat. Snow that already lies there MUST stay.

#### Scenario: The user hides the tree and the snowman

- **WHEN** the user switches off **Tree and snowman**
- **THEN** the hill goes away
- **AND** the snow that lay on it stays

### Requirement: The figures stand on the snow

The tree, the snowman, the sign and the gifts MUST stand on the snow under them. When the snowdrift grows under a figure, the figure MUST rise with it.

#### Scenario: Snow collects under the tree

- **WHEN** the snowdrift grows under the tree
- **THEN** the tree rises with the top of the snow

### Requirement: The tree and the snowman can be hidden

When **Tree and snowman** is off, the app MUST NOT show the tree, the snowman, the sign, the gifts or the hill. The menu item **Snowman and Tree** switches the same setting. The snow, the garland, the snowdrift, the sleigh and the fireworks MUST still appear.

#### Scenario: The user switches them off in the menu

- **WHEN** the user chooses **Snowman and Tree** in the menu bar snowflake's menu
- **THEN** the tree, the snowman and the sign go away
- **AND** **Snowman and Tree** has no tick mark
- **AND** the snow keeps falling

### Requirement: A narrow screen gets no figures

The figures need a snow window at least 480 units wide. On a narrower scene's screen, the app MUST NOT show the tree, the snowman, the sign, the gifts, the hill or the bubble. The app MUST NOT move them to another screen. The sleigh and the fireworks still fly there (see `shows`).

#### Scenario: A screen in portrait

- **WHEN** the scene's screen is 1080 points wide and 1920 points high
- **THEN** no tree, snowman or sign appears on it
- **AND** no other screen shows them

### Requirement: The tree

The tree MUST have a trunk, four tiers and a star at the top with a soft halo. Three light strings hang on the lower three tiers, with 5, 4 and 3 bulbs. These bulbs MUST blink with the garland's **Lights** pattern and **Colors** (see `garland`). The ornaments and the gifts follow the countdown (see `countdown`).

#### Scenario: The user changes the lights

- **WHEN** the user picks **Chase** in **Lights** and **Candy Cane** in **Colors**
- **THEN** the bulbs on the tree run in red and white, like the garland

### Requirement: The snowman

The snowman MUST have three snowballs, two eyes, a mouth, a carrot nose, a hat, a scarf and two stick arms. He MUST close his eyes for a moment every 4.2 seconds. He MUST wave one arm for about 2 seconds after a pause of 30 to 60 seconds. The pause is random each time. The end of his scarf MUST fly in the wind.

#### Scenario: The user watches the snowman

- **WHEN** the scene runs for 1 minute
- **THEN** the snowman blinks about 14 times
- **AND** he waves at least once

### Requirement: The snowman watches the pointer

The snowman's face and nose MUST turn toward the pointer. He also follows it above the snow window, in the menu bar. The turn is full when the pointer is 220 units or more from his head. When the pointer is not on the scene's screen, he MUST look a little toward the middle of the screen. Under Reduce motion he does not follow the pointer (see `reduce-motion`).

#### Scenario: The pointer is far to the left

- **WHEN** the scene stands in the **Right** corner
- **AND** the pointer is far to the left of the snowman
- **THEN** his face and nose turn fully to the left

#### Scenario: The pointer is on another screen

- **WHEN** the user moves the pointer to a screen without the scene
- **THEN** the snowman looks a little toward the middle of his screen

### Requirement: The sign

The sign MUST stand on a post next to the tree, on the side toward the middle of the screen. Its board MUST be tilted by about 2 degrees. The text MUST sit on the board, inside a box of 108 by 44 units. A count has a large first line and a small second line. A greeting has one or two lines of middle size. The words come from the countdown (see `countdown`). When **Sign with the countdown** is off, the app MUST NOT show the sign or its text.

#### Scenario: An ordinary day

- **WHEN** 23 days are left to Christmas
- **THEN** the board shows "23 days" in large letters
- **AND** "until Christmas" in small letters under it

#### Scenario: The user hides the sign

- **WHEN** the user switches off **Sign with the countdown**
- **THEN** the sign and its text go away
- **AND** the tree and the snowman stay

### Requirement: The first-launch bubble

At the first launch on a Mac, the snowman MUST show a speech bubble for 9 seconds. It fades in and out over 0.4 seconds. The bubble is a white box above his head, with a tail that points to him. In English it says, on three lines: "Hi! Click the snowflake / in the Dock to turn / the snow off." The app MUST show the bubble only once on each Mac.

#### Scenario: The first launch

- **WHEN** the user opens the app for the first time on this Mac
- **THEN** the bubble appears above the snowman
- **AND** it shows while the snow is still above the windows after the launch
- **AND** it goes away after 9 seconds

#### Scenario: The second launch

- **WHEN** the user opens the app again
- **THEN** no bubble appears

### Requirement: A bubble that could not be shown comes later

The app MUST remember the bubble only after it was shown. If it could not show, the app MUST try again at the next launch. This happens when:
- **Tree and snowman** is off;
- the scene's screen is too narrow;
- the snow is paused at launch;
- the Mac cannot draw the snow with Metal.

#### Scenario: The first launch in Low Power Mode

- **WHEN** the user opens the app for the first time in Low Power Mode
- **AND** **Pause in Low Power Mode** is on
- **THEN** no bubble appears
- **AND** the bubble appears at the next launch when the snow is not paused

### Requirement: The figures fade under the pointer above windows

When **Layer** is **Above Windows**, the figures MUST fade while the pointer is over them. They go down to 35% opacity in about a quarter of a second. When the pointer leaves, they come back the same way. The text on the sign and in the bubble fades with them. The area runs from the outer edge of the sign to the outer edge of the snowman, and from just above the star to the bottom.

#### Scenario: The pointer moves over the tree

- **WHEN** **Layer** is **Above Windows**
- **AND** the user moves the pointer over the tree
- **THEN** the tree, the snowman and the sign become pale
- **AND** they become solid again when the pointer leaves them

### Requirement: The figures do not fade behind windows

When **Layer** is **Behind Windows**, the figures MUST NOT fade under the pointer. This is also true while the snow is above the windows for a short time.

#### Scenario: The snow is above the windows after the launch

- **WHEN** **Layer** is **Behind Windows**
- **AND** the snow is above the windows for the first 10 seconds after the launch
- **AND** the pointer moves over the tree
- **THEN** the figures do not fade
