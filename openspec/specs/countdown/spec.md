# countdown Specification

## Purpose

The countdown counts the days to the holiday. It sets the sign's text, the ornaments and the gifts on the tree, and the day count in the menu bar. It takes the date only from the Mac's own clock.

## Requirements

### Requirement: Two holidays

The user MUST be able to choose the holiday in **Holiday** in the **Countdown** tab:
- **Christmas (December 25)**, the default;
- **New Year (January 1)**.

The day and month in these names MUST be written by the system in the app's language. An old saved choice of Christmas on January 7 MUST read as **Christmas (December 25)**. When the user picks another holiday, the sign and the menu bar count MUST change at once.

#### Scenario: English on a Mac in the United Kingdom

- **WHEN** the app runs in English on a Mac with the United Kingdom region
- **THEN** the list shows **New Year (1 January)**

#### Scenario: The user picks New Year

- **WHEN** it is December 2 and the sign shows "23 days" and "until Christmas"
- **AND** the user picks **New Year (January 1)**
- **THEN** the sign shows "30 days" and "until New Year"

#### Scenario: An old January 7 choice

- **WHEN** the saved holiday is Christmas on January 7 from an older version
- **THEN** the app counts to **Christmas (December 25)**

### Requirement: The date comes only from the Mac's clock

The app MUST take the date and time only from the Mac's own clock, in the Mac's time zone. It MUST NOT take the date from anything else. It MUST use Gregorian dates for the holidays, whatever calendar the Mac's region uses. The `-fakeDate` launch argument moves this clock for testing only (see `settings`).

#### Scenario: A Mac with the Persian calendar

- **WHEN** the Mac's region uses the Persian calendar
- **AND** it is 23:59:30 on December 24 in local time
- **THEN** the sign shows "00:00:30" until Christmas

### Requirement: The sign counts calendar days

On an ordinary day, the sign MUST show two lines. The first line is the number of days left, such as "23 days", in the right plural form for the language. The second line is "until Christmas" or "until New Year". The days left MUST be the number of calendar dates from today to the holiday, in local time. The time of day MUST NOT change the count.

#### Scenario: Early and late on the same day

- **WHEN** it is 00:00 or 23:59 on December 1
- **AND** the holiday is Christmas
- **THEN** the sign shows "24 days" and "until Christmas"

### Requirement: The last day counts hours, minutes and seconds

On the day before the holiday, the sign MUST show the time left to the holiday's midnight. It shows hours, minutes and seconds, like "01:02:05". The time MUST change every second. The second line stays. At the start of the day it shows "24:00:00".

#### Scenario: Thirty seconds before Christmas

- **WHEN** it is 23:59:30 on December 24
- **THEN** the sign shows "00:00:30" and "until Christmas"

### Requirement: The greeting on the holiday

On the holiday, the sign MUST show a greeting for the whole day, with no second line:
- "Merry Christmas!" on Christmas;
- "Happy New Year!" on New Year.

In some languages, a greeting takes two lines.

#### Scenario: Christmas Day

- **WHEN** it is any time on December 25
- **AND** the holiday is Christmas
- **THEN** the sign shows "Merry Christmas!"

### Requirement: The count starts again after the holiday

From the day after the holiday, the count MUST go to the same holiday in the next year. It counts the real number of days, also in a leap year.

#### Scenario: The day after Christmas

- **WHEN** it is December 26, 2026
- **THEN** the sign shows "364 days" and "until Christmas"

#### Scenario: Early in January

- **WHEN** it is January 3, 2027
- **THEN** the sign and the menu bar count show 356 days to Christmas
- **AND** with **New Year (January 1)** they show 363 days

### Requirement: The New Year greeting during the midnight fireworks

While the fireworks of New Year's midnight run, the sign MUST show "Happy New Year!", for every holiday choice. After them, the sign MUST show the count again. Fireworks started with **Show Fireworks** MUST NOT change the sign (see `shows`). If New Year's midnight comes while those fireworks run, they MUST bring the greeting for the rest of their run.

#### Scenario: New Year's midnight with Christmas as the holiday

- **WHEN** the holiday is Christmas
- **AND** the sign shows "359 days" at 23:59:59 on December 31
- **AND** midnight comes
- **THEN** the sign shows "Happy New Year!" while the fireworks run
- **AND** after them it shows "358 days" and "until Christmas"

### Requirement: Advent ornaments

The tree MUST get one ornament for each of the last 24 days before the holiday. The number of ornaments is 25 minus the days left, from 0 to 24. The ornaments appear in a fixed order on the four tiers. Their colors come from the theme (see `themes`).

#### Scenario: Ornaments before Christmas

- **WHEN** the holiday is Christmas
- **THEN** the tree has 1 ornament on December 1
- **AND** 18 ornaments on December 18
- **AND** 24 ornaments on December 24

#### Scenario: Ornaments before New Year

- **WHEN** the holiday is New Year
- **THEN** the first ornament appears on December 8

### Requirement: The newest ornament pops

The newest ornament MUST pop: it grows to almost twice its size and back in 0.6 seconds. It pops:
- at local midnight in advent, when a new ornament comes and the app sees that midnight live;
- at the first launch of a day in advent.

Advent runs from the day of the first ornament to the day before the holiday. The app MUST remember the launch pop only after it was shown. If it could not show, it MUST come at the next launch.

#### Scenario: Midnight in advent

- **WHEN** the app runs at midnight between December 2 and December 3
- **THEN** a third ornament appears and pops

#### Scenario: Two launches on one day

- **WHEN** the user opens the app twice on December 3
- **THEN** the newest ornament pops only at the first launch

### Requirement: Gifts

Gifts MUST appear under the tree 7, 4 and 1 days before the holiday: first one gift, then two, then three.

#### Scenario: Gifts before Christmas

- **WHEN** the holiday is Christmas
- **THEN** there is no gift on December 17
- **AND** one gift on December 18
- **AND** two gifts on December 21
- **AND** three gifts on December 24

### Requirement: The tree after the holiday

On the holiday and for 14 days after it, the tree MUST keep 24 ornaments and 3 gifts. No ornament pops in those days. From the 15th day after the holiday, the tree MUST have no ornaments and no gifts until the next advent.

#### Scenario: Two weeks after Christmas

- **WHEN** the holiday is Christmas
- **THEN** the tree is fully decorated on January 3 and January 8
- **AND** on January 9 it has no ornaments and no gifts
- **AND** the sign shows "350 days"

### Requirement: The bright star

On the last day and on the holiday, the halo around the tree's star MUST be 1.5 times larger than on other days.

#### Scenario: The day before Christmas

- **WHEN** it is December 24
- **THEN** the star's halo is larger than on December 23

### Requirement: The day count in the menu bar

When **Day count in the menu bar** is on (the default), the menu bar snowflake MUST show the days left next to it. It is the same count as on the sign. On the last day it shows "1". On the holiday it MUST show nothing. The count stays while the snow is off. It MUST update every minute, at midnight, when the clock or the time zone changes, and when its menu opens. Without the menu bar snowflake there is no count (see `controls`).

#### Scenario: Days in the menu bar

- **WHEN** the holiday is Christmas
- **THEN** the menu bar shows "22" on December 3
- **AND** "1" on December 24
- **AND** no number on December 25

#### Scenario: The user hides the count

- **WHEN** the user switches off **Day count in the menu bar**
- **THEN** the menu bar snowflake shows no number

### Requirement: The date, the clock or the time zone changes

When the date, the clock or the time zone changes, the sign MUST show the new count within about 1 second. The ornaments and the gifts MUST change with it. A jump in time MUST NOT make an ornament pop or start a show (see `shows`).

#### Scenario: The user changes the time zone

- **WHEN** it is 04:00 on December 24 in Los Angeles
- **AND** the user moves the Mac's time zone to Auckland, where it is 01:00 on December 25
- **THEN** the sign shows "Merry Christmas!" within about 1 second

#### Scenario: The user sets the clock forward past midnight

- **WHEN** it is December 10 in advent
- **AND** the user sets the clock to December 11
- **THEN** the tree has one more ornament
- **AND** no ornament pops
