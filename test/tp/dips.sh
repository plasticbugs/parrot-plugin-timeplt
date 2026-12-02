#!/bin/sh
# dips.sh "DSW0 DSW1" [frames] -- the board with these DIP switches (in hex,
# as MAME's ports read them; MAME's defaults are ff 4b) against MAME 0.288
# given the same through a cfg file, as if set in its menu (test/dipcfg.py),
# frame by frame as compare.sh's game: a coin, one player, then tp_host's
# bot plays, its inputs recorded as a script for MAME. And the same game on
# a board started again with them 500 frames after a power on with MAME's
# (tp_restart, as the cart's settings page does it), which must be the
# power on's frame for frame.
#
#   TP_ROMS=timeplt.zip test/tp/dips.sh "ff 29"      5 lives, difficulty 6
#
# MAME runs headless. Everything goes under $TMPDIR (TP_WORK).
set -e
here=$(cd "$(dirname "$0")" && pwd)
src=$(cd "$here/../../src" && pwd)
dsw=${1:?usage: test/tp/dips.sh "DSW0 DSW1" [frames]}
frames=${2:-6000}
set -- $dsw
d0=$1 d1=$2
work=${TP_WORK:-${TMPDIR:-/tmp}/timeplt-test}
set_dir=$("$here/setup.sh")
out="$work/dips-$d0-$d1"
rm -rf "${out:?}"; mkdir -p "$out"
cc -O2 -Wall -I"$src" -o "$out/tp_host" "$here/tp_host.c" "$src/tp.c" "$src/tpay.c" "$src/tpz80.c" -lm
printf '300 in0 01\n306 in0 00\n360 in0 08\n366 in0 00\n' > "$out/start.txt"
"$out/tp_host" "$set_dir" -dsw "$d0" "$d1" -frames "$frames" -script "$out/start.txt" -bot 420 -record "$out/script.txt" 2>/dev/null
"$out/tp_host" "$set_dir" -dsw "$d0" "$d1" -frames "$frames" -script "$out/script.txt" -dump "$out/model.dump" \
    -pix "$out/model.pix" -pixevery 60
"$out/tp_host" "$set_dir" -dsw "$d0" "$d1" -restart 500 -frames "$frames" -script "$out/script.txt" \
    -dump "$out/restart.dump" -pix "$out/restart.pix" -pixevery 60
if cmp -s "$out/model.dump" "$out/restart.dump" && cmp -s "$out/model.pix" "$out/restart.pix"; then
    echo "restart: the board started again is the power on's, all $frames frames"
else
    echo "restart: DIFFERS from the power on: $(cmp "$out/model.dump" "$out/restart.dump" | head -1)"; exit 1
fi
python3 -I "$here/../dipcfg.py" timeplt "DSW0=$d0" "DSW1=$d1" > "$out/timeplt.cfg"
TP_CFG="$out/timeplt.cfg" "$here/mamerun.sh" "$out" "$out/script.txt" "$frames" 60
python3 -I "$here/cmpdump.py" "$out/mame.dump" "$out/model.dump" "$out/mame.pix" "$out/model.pix"
