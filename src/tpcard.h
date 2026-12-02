// tpcard.h -- the ROMs on the card, through fsro: MAME's timeplt.zip as it
// is, or its files loose, where the menu found it (NEEDS, firmware 1.11),
// or in /ARCADE, /TIMEPLT or /TIMEPLT.ZIP. Portable: the plugin and the Mac
// test (test/tp/card.sh, on disk images) share it. (Donkey Kong's
// dkcard.h.)
#pragma once
#include <stdbool.h>
#include <stdint.h>

#include "cvsd.h"                       // (fs_t: the SDK's sdplayer/fsro.h)
#include "tproms.h"

#define TPCARD_HOME "/TIMEPLT"
#define TPCARD_ZIP  "/TIMEPLT.ZIP"

// Every file in TPCARD_HOME, then TPCARD_ZIP, until all are found: each
// ROM to its place (tproms.h). A zip is never read whole: its directory,
// then each wanted entry's packed bytes into buf and unpacked after them.
// buf: max bytes (the directory, and a packed ROM with the ROM after it,
// must fit); tick: called between sectors (the plugin serves the
// console), or NULL. Returns tproms' found bits.
uint32_t tpcard_load_roms(fs_t *fs, uint8_t *buf, uint32_t max, void (*tick)(void));

// The set from the plugin's need (cvplugin's NEEDS: /ARCADE/timeplt.zip):
// path and f as the menu found it (cvsd_need), that file first, then the
// other files in its folder (f left out by its first cluster), until all
// are found. path NULL (an older menu): dflt (CVPLUGIN_NEED0) and its
// folder if it's there, then TPCARD_HOME and TPCARD_ZIP as
// tpcard_load_roms has them. No ROM is taken twice. Returns tproms' found
// bits.
uint32_t tpcard_load_need(fs_t *fs, const char *path, const fs_file_t *f, const char *dflt, uint8_t *buf, uint32_t max,
                          void (*tick)(void));
