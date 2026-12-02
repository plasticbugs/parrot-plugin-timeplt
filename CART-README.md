# Time Pilot

This plugin plays Konami's 1982 Time Pilot arcade game on the ColecoVision. It needs your own copy of the game's ROMs.

## Setup

1. Copy `TIMEPLT.CVP` into the `/PLUGINS` folder on the card.
2. Put MAME's `timeplt.zip` anywhere on the card, as it is, or its 11 files loose. The cart looks for `/ARCADE/timeplt.zip` first. If it isn't there, the cart asks you to pick it the first time and remembers where it is. For loose files, pick any one of them. Cart firmware older than 1.11 looks only in `/ARCADE`, `/TIMEPLT` and `/TIMEPLT.ZIP`.
3. Start Time Pilot from the Plugins page in the menu.

The files can have any names, because the plugin knows each ROM by its size and contents. If a ROM is missing, the screen names it. Only MAME's `timeplt` set works. The clones have different ROMs.

Settings are kept in `timeplt.dip` next to the set, with cart firmware 1.14 or later. Changing one restarts the game.

## Controls

On the ColecoVision controller:

- The joystick steers the plane in eight directions.
- Either fire button fires.
- Keypad * or # adds a coin.
- Keypad 1 starts a one-player game, and keypad 2 a two-player game.
- Keypad 3 opens the settings page: lives, bonus life, difficulty, demo sounds and coinage, the arcade's DIP switches.
- Press RESET on the console to go back to the menu, or hold both fire buttons and \* for 2 seconds (Select and Start on a USB pad).

On a USB pad, through a powered hub:

- The D-pad or the left stick steers.
- Any face button fires.
- Minus adds a coin, plus starts a one-player game, and Home opens the settings page.

## The picture and the sound

The arcade screen is taller than the TV's, so the sky is scaled to fit in the middle of the screen. The scores, the lives, the stage and the year go in the margins on both sides, at the arcade's size. Each era's sky is a different colour.

The sound is the arcade board's two sound chips, mixed and played as samples on the ColecoVision's sound chip.

## Credits

Parts of this plugin are ports of MAME's code, or were checked against it. That code is under the BSD-3-Clause license, and its authors are:

- Nicola Salmoria, for the Time Pilot driver and its sound board.
- Juergen Buchmueller, for the Z80 CPU, and Andrei I. Holub for its instruction list.
- Couriersud, for the AY-3-8910 sound chip.
- Derrick Renaud and Couriersud, for the sound board's filters.
- Aaron Giles and O. Galibert, for MAME's scheduler, screen timing and sound streams.
- Miodrag Milanovic, AJR and Manuel Abadia, for the sound latch, the LS259 latch and Konami's input ports.

You can find MAME at https://www.mamedev.org. The zip reader follows Mark Adler's puff, from zlib. USB support comes from TinyUSB by Ha Thach, under the MIT license. The Xbox pad support is ported from OGX-Mini by wiredOpposite, OpenStickCommunity, Jason Skuby and Ryan Wendland, under the MIT license. The plugin is built with the Raspberry Pi Pico SDK (BSD-3-Clause) and the Parrot Cart SDK (MIT).

The plugin itself is by Parrot Cart, and it's free. Its source is linked next to its download.

Time Pilot is a trademark of its owner. This plugin isn't made or approved by them. It contains none of the game.
