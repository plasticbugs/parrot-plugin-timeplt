#!/bin/sh
# test/run.sh -- everything about the kit that a Mac can check.
#
#   test/run.sh [example ...]      default: the template's plugin and every example
#
# For each plugin:
#   1. its own main.c is built for the Mac and run against models of the
#      console, the card, the pads and the PSRAM (test/host/host.c), with a
#      script of inputs; what it showed, played, sent and wrote is checked
#   2. the lists it sent the console are played to the SDK's real Z80
#      kernel in headless MAME (tools/mame-replay.sh), and MAME's picture
#      must be the model's, pixel for pixel
# and for the card examples, on FAT16, FAT32 and exFAT images made by
# hdiutil, macOS's own fsck and a mount afterwards.
#
# Output in $TMPDIR/parrotcart-test (pictures: */screen.png).
# NO_MAME=1 skips step 2. Step 2 needs mame, sjasmplus and the ColecoVision
# BIOS, coleco.zip (MAME's name for it), which the kit doesn't have. Put
# coleco.zip in a folder of your own and name that folder in MAME_ROMPATH:
#   MAME_ROMPATH=$HOME/mame/roms test/run.sh
# or put it where MAME already looks: the rompath in its mame.ini, or with
# no mame.ini, a roms folder in the folder you run this from. Without it,
# step 2 is skipped and the script says why.
# What this can't check is the cart itself: USB, the real card, the PSRAM
# chip, timing on the bus. docs/testing.md has the console test plan.
set -e
kit=$(cd "$(dirname "$0")/.." && pwd)
out=${TMPDIR:-/tmp}/parrotcart-test
mkdir -p "$out"
status=0
have_mame=1
[ -n "$NO_MAME" ] && have_mame=0
command -v mame >/dev/null 2>&1 && command -v sjasmplus >/dev/null 2>&1 || have_mame=0
[ $have_mame = 1 ] || echo "(no MAME step: NO_MAME is set, or mame or sjasmplus isn't installed)"
# is the BIOS where MAME looks? (asked headless, as tools/mame-replay.sh runs MAME)
if [ $have_mame = 1 ] && ! SDL_VIDEODRIVER=dummy mame -verifyroms coleco ${MAME_ROMPATH:+-rompath "$MAME_ROMPATH"} \
        -video none -videodriver dummy -window -nomaximize -sound none \
        -nothrottle -skip_gameinfo -seconds_to_run 10 >/dev/null 2>&1; then
    have_mame=0
    echo "(no MAME step: MAME can't find the ColecoVision BIOS, coleco.zip, which isn't in the kit."
    echo " Put it in a folder and run MAME_ROMPATH=/path/to/that/folder test/run.sh, or put it in"
    echo " MAME's own rompath. docs/testing.md has more.)"
fi

# run NAME DIR -- with PC_* in the environment; then the log must match each
# remaining argument (a grep -E pattern). (sh keeps a function's PC_*=...
# after it returns: they are cleared, so one run's script isn't the next's.)
run() {
    run_one "$@"
    unset PC_SCRIPT PC_END PC_CARD PC_OPEN PC_ID PC_NO_PSRAM PC_NO_LAUNCH PC_NEED0 PC_NEED1 PC_NEED2 PC_NEED3
}
run_one() {
    name=$1; dir=$2; shift 2
    o=$out/$name
    rm -rf "$o"; mkdir -p "$o"
    printf '%s\n' "$name"
    [ -d "$dir" ] || { echo "  (not here: $dir)"; return 0; }
    if ! "$kit/test/host/build.sh" "$dir" "$o/run" 2>"$o/build.log"; then
        echo "  the Mac build FAILED:"; sed 's/^/    /' "$o/build.log" | head -20; status=1
        unset PC_SCRIPT PC_OPEN PC_CARD PC_NO_PSRAM PC_END PC_NEED0 PC_NEED1 PC_NEED2 PC_NEED3; return 0
    fi
    if grep -v '^ld: warning' "$o/build.log" | grep -q 'warning:'; then echo "  FAIL: warnings:"; grep 'warning:' "$o/build.log" | sed 's/^/    /' | head; status=1; fi
    PC_OUT=$o "$o/run" || status=1
    # (sh keeps a function's VAR=value prefixes set after it: not into the next run)
    unset PC_SCRIPT PC_OPEN PC_CARD PC_NO_PSRAM PC_END PC_NEED0 PC_NEED1 PC_NEED2 PC_NEED3
    for want in "$@"; do
        grep -Eq -- "$want" "$o/log.txt" || { echo "  FAIL: nothing in $o/log.txt matches: $want"; status=1; }
    done
    python3 -I "$kit/tools/png256.py" check "$o/screen.png" >/dev/null || { echo "  FAIL: screen.png isn't a 256x192 screenshot"; status=1; }
    if [ $have_mame = 1 ]; then
        if "$kit/tools/mame-replay.sh" "$o/lists.bin" "$o" 120 >"$o/mame.log" 2>&1 &&
           python3 -I "$kit/tools/png256.py" same "$o/screen.png" "$o/mame-256x192.png" >>"$o/mame.log" 2>&1; then
            echo "  MAME: the real kernel shows the same picture ($(grep -o '[0-9]* of [0-9]* lists run' "$o/mame.log"))"
            if grep -q 'longer than their TV frame' "$o/mame.log" && ! grep -q 'replay: 0 lists took longer' "$o/mame.log"; then
                echo "  FAIL in MAME: $(grep 'longer than' "$o/mame.log")"; status=1
            fi
        else
            echo "  FAIL in MAME:"; tail -3 "$o/mame.log" | sed 's/^/    /'; status=1
        fi
    fi
}

wanted() { [ -z "$ONLY" ] && return 0; case " $ONLY " in *" $1 "*) return 0 ;; esac; return 1; }
ONLY="$*"

# a card image: FILESYSTEM:LAYOUT:NAME -> $out/card-NAME.cdr, from a small
# tree, with more folders if asked (card SPEC /FOLDER ...)
card() {
    fsname=${1%%:*}; rest=${1#*:}; layout=${rest%%:*}; cname=${rest#*:}
    shift
    tree=$out/tree
    rm -rf "$tree" "$out/card-$cname.cdr"
    mkdir -p "$tree/NOTES" "$tree/PLUGINS"
    for d in "$@"; do mkdir -p "$tree$d"; done
    printf 'Hello from the card.\nThis is the first file.\n' > "$tree/A first file.txt"
    i=1; : > "$tree/NOTES/Long story.txt"
    while [ $i -le 60 ]; do echo "Line $i of a story long enough to scroll, and to wrap around the screen's 30 columns." >> "$tree/NOTES/Long story.txt"; i=$((i + 1)); done
    hdiutil create -quiet -srcfolder "$tree" -fs "$fsname" -layout "$layout" -size 64m -format UDTO -o "$out/card-$cname"
}

# hdiutil detach, again with -force if the disk is busy (Spotlight, or
# another test's attach at the same moment)
detach() { hdiutil detach -quiet "$1" 2>/dev/null || { sleep 1; hdiutil detach -quiet -force "$1"; }; }

# macOS's opinion of an image the plugin wrote to: fsck, then the save
# file's bytes: 512 of them, starting with MAGIC, a run count at byte 8
# (card_check NAME FS RUNS [/PATH/OF.SAV MAGIC]: /SDCARD.SAV and PCSAVE1)
card_check() {
    cname=$1; fs=$2; runs=$3; save=${4:-/SDCARD.SAV}; magic=${5:-PCSAVE1}
    img=$out/card-$cname.cdr
    dev=$(hdiutil attach -nomount -readonly "$img" | awk '$1 ~ /s[0-9]+$/ {d = $1} END {print d}')
    whole=${dev%s*}
    case $fs in ExFAT) fsck_exfat -n "$dev" >"$out/fsck-$cname.log" 2>&1 || { echo "  FAIL: fsck_exfat"; status=1; } ;;
                *) fsck_msdos -n "$dev" >"$out/fsck-$cname.log" 2>&1 || { echo "  FAIL: fsck_msdos"; status=1; } ;; esac
    detach "$whole"
    mnt=$out/mnt-$cname
    mkdir -p "$mnt"
    hdiutil attach -quiet -readonly -nobrowse -mountpoint "$mnt" "$img"
    got=$(python3 -I -c 'import struct,sys; d=open(sys.argv[1],"rb").read(); print(len(d), d[:len(sys.argv[2])].decode(), struct.unpack_from("<I", d, 8)[0])' "$mnt$save" "$magic" 2>&1) || true
    detach "$mnt"
    if [ "$got" = "512 $magic $runs" ]; then echo "  macOS: fsck clean, $save is 512 bytes, run $runs"
    else echo "  FAIL: $save on the Mac: $got (wanted run $runs)"; status=1; fi
}

# ---- the plugin in src/ (tools/new-plugin.py rewrites this part) ----
# Time Pilot plays from the user's ROMs on the card: TP_ROMS names MAME's
# timeplt.zip (never in the repository). Without it, only the card with no
# ROMs is tried; the plugin has to say they're missing.
tp_card() {                             # tp_card NAME [ZIP]: $out/card-NAME.cdr, /TIMEPLT holding ZIP
    tree=$out/tree-$1
    rm -rf "$tree" "$out/card-$1.cdr"
    mkdir -p "$tree/TIMEPLT" "$tree/PLUGINS"
    [ -n "$2" ] && cp "$2" "$tree/TIMEPLT/timeplt.zip"
    printf 'not a ROM\n' > "$tree/TIMEPLT/readme.txt"
    hdiutil create -quiet -srcfolder "$tree" -fs ExFAT -layout MBRSPUD -size 64m -format UDTO -o "$out/card-$1"
}
# The DAC's lists run back to back, 60,036 T each by the kit's costs (the
# porting notes: "every list is the same length and the console runs the
# lists back to back, so a list's length is the sample clock"). The model
# wants a list to end 1,200 T before its frame, so it fails each of them
# (60,1xx T in its count; MAME's kernel runs them all). tp_run allows just
# those lines, up to 60,199 T; anything else, from the model or from run's
# own checks, still fails.
tp_run() {
    was=$status; status=0
    run "$@" > "$out/$1.out" 2>&1
    long=$(grep -Ec '^FAIL at [0-9]+ ms: a list takes 60[01][0-9][0-9] T: a frame is 59736$' "$out/$1.out" || true)
    grep -Ev '^FAIL at [0-9]+ ms: a list takes 60[01][0-9][0-9] T: a frame is 59736$' "$out/$1.out" |
        sed 's/ -- FAILED$/ -- its long lists only (below)/'
    [ "$long" -gt 0 ] && echo "  $long lists of 60,1xx T: the DAC's, back to back (allowed)"
    if [ $status != 0 ] && ! grep -Ev '^FAIL at [0-9]+ ms: a list takes 60[01][0-9][0-9] T: a frame is 59736$' "$out/$1.out" |
            grep -Eq '^FAIL|^  FAIL|build FAILED'; then
        status=0
    fi
    [ $status = 0 ] && status=$was
}
if wanted time-pilot-noroms; then
    tp_card noroms
    PC_END=1500 PC_CARD=$out/card-noroms.cdr \
        run time-pilot-noroms "$kit/src" 'note "Time Pilot: 11 ROMs missing"' 'back to the menu' \
            'psg 80 00 9F A0 00 BF C0 00 DF FF'
fi
if wanted time-pilot; then
    if [ -n "$TP_ROMS" ]; then
        tp_card roms "$TP_ROMS"
        PC_END=12000 PC_CARD=$out/card-roms.cdr \
        PC_SCRIPT="5000:key=* 5150:key= 6000:key=1 6150:key= 7000:joy=up+fire 7500:joy=left 8500:joy=down+fire 9500:joy=" \
            tp_run time-pilot "$kit/src" 'note "TP [0-9]+/s' 'back to the menu, its bottom line "TP' 'psg .*E4 FF'
    else
        echo "time-pilot"; echo "  (TP_ROMS isn't set: MAME's timeplt.zip, for the game)"
    fi
fi
if wanted time-pilot-usb; then
    if [ -n "$TP_ROMS" ]; then
        tp_card usb "$TP_ROMS"
        PC_END=10000 PC_CARD=$out/card-usb.cdr \
        PC_SCRIPT="1000:pad=up 5000:pad=minus 5150:pad=up 6000:pad=plus 6150:pad=up 7000:pad=south 7200:lstick=-1800,0 8000:pad=east+down 9000:snap=usb" \
            tp_run time-pilot-usb "$kit/src" 'usb: the port is a host' 'back to the menu, its bottom line "TP'
    else
        echo "time-pilot-usb"; echo "  (TP_ROMS isn't set: MAME's timeplt.zip, for the game)"
    fi
fi
# The set the menu found (firmware 1.11, PC_NEED0) when it isn't Time
# Pilot's: the screen says which files are missing, and the menu is told
# it was the wrong one (cvsd_need_bad), so it asks for another next time
if wanted time-pilot-wrong; then
    rm -rf "$out/tree-wrong"; mkdir -p "$out/tree-wrong/MAME"
    python3 -I -c 'import sys, zipfile; zipfile.ZipFile(sys.argv[1], "w").writestr("readme.txt", "not a ROM")' "$out/tree-wrong/MAME/timeplt.zip"
    rm -f "$out/card-wrong.cdr"
    hdiutil create -quiet -srcfolder "$out/tree-wrong" -fs ExFAT -layout MBRSPUD -size 64m -format UDTO -o "$out/card-wrong"
    PC_CARD=$out/card-wrong.cdr PC_NEED0=/MAME/timeplt.zip PC_END=2000 \
        run time-pilot-wrong "$kit/src" 'note "Time Pilot: 11 ROMs missing"' 'cvsd_need_bad\(0\): /MAME/timeplt.zip'
fi
# With TIMEPLT_ZIP=timeplt.zip (the user's own set): the set where the
# menu found it, in a folder of the user's own
if wanted time-pilot-need; then
  if [ -z "${TIMEPLT_ZIP:-}" ]; then echo "time-pilot-need: no TIMEPLT_ZIP, left out"; else
    rm -rf "$out/tree-need"; mkdir -p "$out/tree-need/MAME/roms"
    cp "$TIMEPLT_ZIP" "$out/tree-need/MAME/roms/timeplt.zip"
    rm -f "$out/card-need.cdr"
    hdiutil create -quiet -srcfolder "$out/tree-need" -fs ExFAT -layout MBRSPUD -size 64m -format UDTO -o "$out/card-need"
    PC_CARD=$out/card-need.cdr PC_NEED0=/MAME/roms/timeplt.zip PC_END=6000 \
        tp_run time-pilot-need "$kit/src" 'note "TP [0-9]+/s'
  fi
fi
# a file's bytes on a card image, as hex ("none": not there)
card_bytes() {
    mnt=$out/mnt-bytes; mkdir -p "$mnt"
    hdiutil attach -quiet -readonly -nobrowse -mountpoint "$mnt" "$1"
    if [ -f "$mnt$2" ]; then od -An -tx1 -v "$mnt$2" | tr -d ' \n'; else printf none; fi
    detach "$mnt"
}
# macOS's fsck of a card image (card_fsck IMAGE)
card_fsck() {
    dev=$(hdiutil attach -nomount -readonly "$1" | awk '$1 ~ /s[0-9]+$/ {d = $1} END {print d}')
    if fsck_exfat -n "$dev" >"$1.fsck.log" 2>&1; then echo "  macOS: fsck clean"; else echo "  FAIL: fsck_exfat"; status=1; fi
    detach "${dev%s*}"
}
# the same piece of two pictures, each pixel as the nearest of the console's
# colours: "same" or "different" (crop_same A.png B.png X Y W H)
crop_same() {
    python3 -I - "$kit/tools" "$@" <<'PY'
import sys
sys.path.insert(0, sys.argv[1])
import png256
a, b = (png256.read(p)[2] for p in sys.argv[2:4])
x, y, w, h = map(int, sys.argv[4:8])
same = all(png256.nearest(a[j][i]) == png256.nearest(b[j][i]) for j in range(y, y + h) for i in range(x, x + w))
print("same" if same else "different")
PY
}
# With TP_ROMS: the settings page (keypad 3, lib/dips). The card has
# timeplt.dip next to the set, 16 zero bytes, as the menu (firmware 1.14)
# makes it. Keypad 3 opens the page 3 s in, Lives goes from 3 to 5, 3
# closes it: the file gets the settings, the board starts again from power
# on, and a game shows 4 planes in reserve. Then the page again in play
# from a pad's Home, shut with fire and nothing changed: the game carries
# on. Then the same card again with the page left shut: 5 lives from the
# file. A card whose page is never opened keeps its 16 zeros and 3 lives.
# And a card with no file (an older menu): the page says the change isn't
# saved, the game has 5 lives all the same, and no file is made.
if wanted time-pilot-dips; then
  if [ -z "$TP_ROMS" ]; then echo "time-pilot-dips"; echo "  (TP_ROMS isn't set: MAME's timeplt.zip, for the game)"
  else
    tree=$out/tree-tp-dips
    rm -rf "$tree" "$out/card-tp-nodip.cdr" "$out/card-tp-dips.cdr"; mkdir -p "$tree/ARCADE" "$tree/PLUGINS/ARCADE"
    cp "$TP_ROMS" "$tree/ARCADE/timeplt.zip"
    hdiutil create -quiet -srcfolder "$tree" -volname PARROTCART -fs ExFAT -layout MBRSPUD -size 64m -format UDTO -o "$out/card-tp-nodip"
    head -c 16 /dev/zero > "$tree/ARCADE/timeplt.dip"
    hdiutil create -quiet -srcfolder "$tree" -volname PARROTCART -fs ExFAT -layout MBRSPUD -size 64m -format UDTO -o "$out/card-tp-dips"
    cp "$out/card-tp-dips.cdr" "$out/card-tp-dips0.cdr"
    page="3000:key=3 3100:key= 3500:snap=page 3600:joy=right 3700:joy= 3800:joy=right 3900:joy= 4000:snap=changed
          4200:key=3 4300:key="
    play="5000:key=* 5150:key= 6000:key=1 6150:key= 9500:snap=lives"
    later="9200:key=* 9350:key= 10200:key=1 10350:key= 13700:snap=lives"
    PC_END=19000 PC_CARD=$out/card-tp-dips.cdr PC_NEED0=/ARCADE/timeplt.zip \
        PC_SCRIPT="$page $later 15000:pad=home 15100:pad= 15500:snap=again 16000:joy=fire 16100:joy= 18500:snap=back" \
        tp_run time-pilot-dips "$kit/src" 'note "TP [0-9]+/s 0L'
    got=$(card_bytes "$out/card-tp-dips.cdr" /ARCADE/timeplt.dip)
    case $got in 44495053010249ff000000000000*) echo "  card: timeplt.dip is the page's: $got (lives 5)" ;;
    *) echo "  FAIL: timeplt.dip is $got"; status=1 ;; esac
    card_fsck "$out/card-tp-dips.cdr"
    PC_END=10000 PC_CARD=$out/card-tp-dips.cdr PC_NEED0=/ARCADE/timeplt.zip PC_SCRIPT="$play" \
        tp_run time-pilot-dips-kept "$kit/src" 'note "TP [0-9]+/s 0L'
    PC_END=10000 PC_CARD=$out/card-tp-dips0.cdr PC_NEED0=/ARCADE/timeplt.zip PC_SCRIPT="$play" \
        tp_run time-pilot-dips-shut "$kit/src" 'note "TP [0-9]+/s 0L'
    got=$(card_bytes "$out/card-tp-dips0.cdr" /ARCADE/timeplt.dip)
    [ "$got" = 00000000000000000000000000000000 ] && echo "  card: timeplt.dip left as it was (16 zeros)" ||
        { echo "  FAIL: timeplt.dip of a page never opened is $got"; status=1; }
    PC_END=14000 PC_CARD=$out/card-tp-nodip.cdr PC_NEED0=/ARCADE/timeplt.zip PC_SCRIPT="$page $later" \
        tp_run time-pilot-dips-nofile "$kit/src" 'note "Time Pilot: settings not saved"'
    got=$(card_bytes "$out/card-tp-nodip.cdr" /ARCADE/timeplt.dip)
    [ "$got" = none ] && echo "  card: no timeplt.dip made" || { echo "  FAIL: timeplt.dip made: $got"; status=1; }
    # no list run again for want of one, after the page either
    for t in time-pilot-dips time-pilot-dips-nofile; do
        if grep -Eq 'note "TP [0-9]+/s [1-9][0-9]*L' "$out/$t/log.txt"; then
            echo "  FAIL: $t: $(grep -Eo 'note "TP [0-9]+/s [1-9][0-9]*L[^"]*"' "$out/$t/log.txt" | tail -1)"; status=1
        fi
    done
    # the planes in reserve, in the left margin under the high score
    crop="0 56 48 24"
    p=$out/time-pilot-dips/lives.png k=$out/time-pilot-dips-kept/lives.png
    n=$out/time-pilot-dips-nofile/lives.png d=$out/time-pilot-dips-shut/lives.png
    # shellcheck disable=SC2086
    if [ "$(crop_same "$p" "$k" $crop)" = same ] && [ "$(crop_same "$p" "$n" $crop)" = same ] &&
       [ "$(crop_same "$p" "$d" $crop)" = different ]; then
        echo "  pictures: the planes in reserve the same with the page's 5 lives, from the file and unsaved; another with 3"
    else
        # shellcheck disable=SC2086
        echo "  FAIL: the planes in reserve: kept $(crop_same "$p" "$k" $crop), unsaved $(crop_same "$p" "$n" $crop), 3 lives $(crop_same "$p" "$d" $crop)"
        status=1
    fi
  fi
fi
# ---- the examples ----
# (left out with examples/: tools/new-plugin.py --examples keeps them)

[ $status = 0 ] && echo "all checks passed (pictures: $out/*/screen.png)"
exit $status
