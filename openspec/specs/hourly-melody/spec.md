# hourly-melody Specification

## Purpose

The app can play a short Christmas melody at every full hour. The user can also play a melody at any time with the **Play Melody** button. This spec says which melodies play, when they play, how loud they are and when they stop.

## Requirements

### Requirement: Four public-domain melodies

The app MUST play only these four melodies, all in the public domain:

- *Jingle Bells* (J. L. Pierpont, 1857): the chorus, about 12.8 seconds.
- *We Wish You a Merry Christmas* (English traditional): the first verse, about 12.5 seconds.
- *Deck the Halls* (Welsh traditional): the first line, about 10.4 seconds.
- *Silent Night* (F. X. Gruber, 1818): the first and last lines, about 14.3 seconds.

The notes of each melody MUST last 8 to 15 seconds.

#### Scenario: Length of a melody

- **WHEN** any melody plays
- **THEN** its notes last 8 to 15 seconds
- **AND** the last note rings for up to 1.6 seconds more

### Requirement: The app makes the sound itself

The app MUST make every melody with its own synthesizer. It MUST NOT use sound files. The sound is like a music box: each note sounds like a small bell and rings for 1.6 seconds. Every melody has the same loudest point.

#### Scenario: Same sound each time

- **WHEN** the same melody plays twice
- **THEN** it sounds the same both times
- **AND** it starts and ends softly, with no click

### Requirement: Each hour has its melody

The melody of a full hour MUST depend only on the hour of the local clock, from 0 to 23. The four melodies take turns:

- 0, 4, 8, 12, 16 and 20 o'clock: *Jingle Bells*.
- 1, 5, 9, 13, 17 and 21 o'clock: *We Wish You a Merry Christmas*.
- 2, 6, 10, 14, 18 and 22 o'clock: *Deck the Halls*.
- 3, 7, 11, 15, 19 and 23 o'clock: *Silent Night*.

There is no setting to choose a melody.

#### Scenario: Two in the afternoon

- **WHEN** the hourly melody can play
- **AND** the clock reaches 14:00
- **THEN** *Deck the Halls* plays

#### Scenario: New Year's midnight

- **WHEN** the hourly melody can play
- **AND** the clock reaches midnight on January 1
- **THEN** *Jingle Bells* plays
- **AND** the New Year fireworks can play at the same time (see `shows`)

### Requirement: The hourly melody plays only while the snow is shown

**Play a melody every hour** MUST be off by default. When it is on, the app MUST play the melody of the hour at each full hour, within about 1 second. It MUST play only while the snow is shown: the snow is on and not paused for any reason (see `auto-pause`). When **Sleigh every hour** is on, the sleigh comes at the same moment (see `shows`).

#### Scenario: Default

- **WHEN** the user never switched on **Play a melody every hour**
- **AND** the clock reaches a full hour
- **THEN** the app plays no melody

#### Scenario: Switch on

- **WHEN** **Play a melody every hour** is on
- **AND** the snow is on and not paused
- **AND** the clock reaches 15:00
- **THEN** *Silent Night* plays within about 1 second

#### Scenario: Snow off

- **WHEN** **Play a melody every hour** is on
- **AND** the snow is off
- **AND** the clock reaches a full hour
- **THEN** the app plays no melody

#### Scenario: Snow paused

- **WHEN** **Play a melody every hour** is on
- **AND** the screen is locked or the Mac is in Low Power Mode at a full hour
- **THEN** the app plays no melody

#### Scenario: Reduce motion

- **WHEN** **Play a melody every hour** is on
- **AND** Reduce motion is on
- **AND** the clock reaches a full hour
- **THEN** the melody plays (see `reduce-motion`)

### Requirement: The hour comes from the Mac's local clock

The app MUST take the full hour from the Mac's local clock, in the Mac's current time zone. It checks the clock once a second. The `-fakeDate` launch argument moves this clock too (see `settings`).

#### Scenario: Half-hour time zone

- **WHEN** the Mac's time zone is 5 hours 30 minutes ahead of UTC
- **AND** the local clock reaches 15:00
- **THEN** *Silent Night* plays

#### Scenario: Fake date

- **WHEN** the user opens the app with `-fakeDate 2026-12-03T13:59:50 -hourlyMelody YES`
- **THEN** *Deck the Halls* plays about 10 seconds later, at 14:00 on the app's clock

### Requirement: Only full hours seen live

The app MUST play a melody only for a full hour that it sees as it happens. When more than 2 seconds passed since the last clock check, the app MUST NOT play. So the app never plays a melody late.

#### Scenario: Sleep across the hour

- **WHEN** the Mac sleeps at 13:50
- **AND** wakes at 14:10
- **THEN** the app plays no melody for 14:00

#### Scenario: Clock moved by hand

- **WHEN** the user moves the Mac's clock from 13:58 to 14:05
- **THEN** the app plays no melody for 14:00

#### Scenario: Snow back after the hour

- **WHEN** the snow was paused at 14:00
- **AND** the pause ends at 14:00:30
- **THEN** the app plays no melody until 15:00

### Requirement: The melody stops when the snow is hidden

A melody MUST stop at once when the snow stops being shown, because the user switches the snow off or the snow pauses. A melody MUST also stop at once when the user switches off **Play a melody every hour**. These rules stop a melody from **Play Melody** too. When the app quits, it MUST stop the melody first.

#### Scenario: Lock during a melody

- **WHEN** a melody plays
- **AND** the user locks the screen
- **THEN** the melody stops at once

#### Scenario: Switch off during a melody

- **WHEN** a melody from **Play Melody** plays
- **AND** the user switches off **Play a melody every hour**
- **THEN** the melody stops at once

#### Scenario: Quit during a melody

- **WHEN** a melody plays
- **AND** the user quits the app
- **THEN** the melody stops before the app ends

### Requirement: The Play Melody button

**Play Melody** MUST play a melody at once, at the current volume. The first press plays the melody of the next full hour. Each later press plays the next melody in turn. The button MUST work while **Play a melody every hour** is off, and while the snow is off or paused.

#### Scenario: Presses in turn

- **WHEN** the local time is 13:20
- **AND** the user presses **Play Melody** three times, one press after each melody
- **THEN** *Deck the Halls* plays first
- **AND** then *Silent Night*
- **AND** then *Jingle Bells*

#### Scenario: Press during a melody

- **WHEN** a melody plays
- **AND** the user presses **Play Melody**
- **THEN** that melody stops
- **AND** the next melody in turn starts

#### Scenario: Snow off

- **WHEN** the snow is off
- **AND** the user presses **Play Melody**
- **THEN** the melody plays to its end
- **AND** a change of another setting does not stop it

### Requirement: Volume

**Volume** MUST go from silent to full, and its default is the middle. The app multiplies the slider value by itself to get the loudness. So the middle of the slider gives one quarter of full loudness. A change MUST apply at once, also to a melody that plays.

#### Scenario: Move the slider during a melody

- **WHEN** a melody plays
- **AND** the user moves **Volume**
- **THEN** the loudness changes at once

#### Scenario: Silent

- **WHEN** **Volume** is at the silent end
- **AND** the user presses **Play Melody** or a full hour comes
- **THEN** nothing plays
- **AND** the app does not use the sound output

### Requirement: Never two melodies at once

The app MUST NOT play two melodies at the same time. A new melody stops the melody that plays. When two melodies are asked for very quickly, only the last one MUST sound.

#### Scenario: The hour during a melody

- **WHEN** a melody from **Play Melody** plays
- **AND** a full hour comes with the hourly melody on
- **THEN** the first melody stops
- **AND** the melody of the hour plays alone

#### Scenario: Two quick presses

- **WHEN** the user presses **Play Melody** twice very quickly
- **THEN** only the second melody sounds

### Requirement: Sound output only while a melody plays

The app MUST use the sound output only while a melody plays. Between melodies, it MUST hold no sound device. The app MUST NOT use any sound input, so macOS never shows that the microphone is in use (see `privacy`).

#### Scenario: After a melody

- **WHEN** a melody ends
- **THEN** the app stops using the sound output
- **AND** it holds no sound device until the next melody starts

### Requirement: Sound problems stay silent

When the app cannot play a sound, it MUST stay quiet. It MUST NOT crash or show a message. It tries again at the next melody.

#### Scenario: No sound output

- **WHEN** the Mac has no sound output device
- **AND** the user presses **Play Melody**
- **THEN** nothing plays
- **AND** the app keeps working

#### Scenario: Output changes during a melody

- **WHEN** a melody plays
- **AND** the user unplugs the headphones
- **THEN** that melody stops
- **AND** the next melody plays on the new output device
