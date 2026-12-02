// timeplt_dips.h -- made by tools/mkdips.py from MAME 0.288's timeplt (Time Pilot); don't edit.
// Its ports: 0 DSW1, 1 DSW0.
// Cheats left out: Lives: 255 (Cheat).
// Command: tools/mkdips.py timeplt --title 'TIME PILOT' -o src/timeplt_dips.h
#pragma once
#include "dips/dips.h"

static const dips_switch_t timeplt_dips_sw[] = {
    {"LIVES", 0, 0x03, 0, 3},   // DSW1 Lives
    {"BONUS LIFE", 0, 0x08, 3, 2},   // DSW1 Bonus Life
    {"DIFFICULTY", 0, 0x70, 5, 8},   // DSW1 Difficulty
    {"DEMO SOUNDS", 0, 0x80, 13, 2},   // DSW1 Demo Sounds
    {"COIN A", 1, 0x0f, 15, 16},   // DSW0 Coin A
};

static const dips_option_t timeplt_dips_opt[] = {
    {0x03, DIPS_ALWAYS, 0, 0, "3"},
    {0x02, DIPS_ALWAYS, 0, 0, "4"},
    {0x01, DIPS_ALWAYS, 0, 0, "5"},
    {0x08, DIPS_ALWAYS, 0, 0, "10000 50000"},
    {0x00, DIPS_ALWAYS, 0, 0, "20000 60000"},
    {0x70, DIPS_ALWAYS, 0, 0, "1 (EASIEST)"},
    {0x60, DIPS_ALWAYS, 0, 0, "2"},
    {0x50, DIPS_ALWAYS, 0, 0, "3"},
    {0x40, DIPS_ALWAYS, 0, 0, "4"},
    {0x30, DIPS_ALWAYS, 0, 0, "5"},
    {0x20, DIPS_ALWAYS, 0, 0, "6"},
    {0x10, DIPS_ALWAYS, 0, 0, "7"},
    {0x00, DIPS_ALWAYS, 0, 0, "8 (DIFFICULT)"},
    {0x80, DIPS_ALWAYS, 0, 0, "OFF"},
    {0x00, DIPS_ALWAYS, 0, 0, "ON"},
    {0x02, DIPS_ALWAYS, 0, 0, "4 COINS/1 CREDIT"},
    {0x05, DIPS_ALWAYS, 0, 0, "3 COINS/1 CREDIT"},
    {0x08, DIPS_ALWAYS, 0, 0, "2 COINS/1 CREDIT"},
    {0x04, DIPS_ALWAYS, 0, 0, "3 COINS/2 CREDITS"},
    {0x01, DIPS_ALWAYS, 0, 0, "4 COINS/3 CREDITS"},
    {0x0f, DIPS_ALWAYS, 0, 0, "1 COIN/1 CREDIT"},
    {0x03, DIPS_ALWAYS, 0, 0, "3 COINS/4 CREDITS"},
    {0x07, DIPS_ALWAYS, 0, 0, "2 COINS/3 CREDITS"},
    {0x0e, DIPS_ALWAYS, 0, 0, "1 COIN/2 CREDITS"},
    {0x06, DIPS_ALWAYS, 0, 0, "2 COINS/5 CREDITS"},
    {0x0d, DIPS_ALWAYS, 0, 0, "1 COIN/3 CREDITS"},
    {0x0c, DIPS_ALWAYS, 0, 0, "1 COIN/4 CREDITS"},
    {0x0b, DIPS_ALWAYS, 0, 0, "1 COIN/5 CREDITS"},
    {0x0a, DIPS_ALWAYS, 0, 0, "1 COIN/6 CREDITS"},
    {0x09, DIPS_ALWAYS, 0, 0, "1 COIN/7 CREDITS"},
    {0x00, DIPS_ALWAYS, 0, 0, "FREE PLAY"},
};

static const dips_game_t timeplt_dips = {
    "TIME PILOT", "timeplt", 2, 5, 0,
    {0x4b, 0xff},
    {0xfb, 0x0f},
    timeplt_dips_sw, timeplt_dips_opt,
};
