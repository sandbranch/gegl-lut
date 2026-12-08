#!/bin/sh
# The filter's dialog in GIMP on a Broadway display, driven with a
# headless Chrome, for the screenshot docs/split-view.png: Colors > Color
# Lookup (LUT)... (opened by its name from Search Actions) on a CC0 photo
# of tests/images (tests/images/fetch.py; without it on a color
# gradient), a LUT file chosen in the file chooser (a split-tone look
# made by tests/gui/make-lut.py) and GIMP's split view. Checks that the
# dialog opened; the rest is to be seen on the screenshot (and the steps'
# shots in tests/output/gui). Run tests/gimp-check.sh first
# (it puts the module in place). Lists the user's folders before and
# after and fails if anything changed.
#
#   tests/gui/shots.sh
#
# Prints PASS or FAIL per step and exits non-zero if one failed.
#
# Copyright 2026 David
# SPDX-License-Identifier: LGPL-3.0-or-later
here=$(cd "$(dirname "$0")" && pwd)
# shellcheck source=SCRIPTDIR/common.sh
. "$here/common.sh"
docs=$top/docs
images=$top/tests/images
mkdir -p "$docs"
status=0
pass () { echo "PASS  gui_$1"; }
fail () { echo "FAIL  gui_$1"; status=1; }

# the dialog: the topmost canvas that is neither the whole page nor
# small, and shown; Broadway draws each window as a canvas with its
# shadow (26 pixels here), the title bar's middle 36 pixels below the
# canvas's top
dialog_rect () {
    $cdp "$view" "eval:(() => { const all = [...document.querySelectorAll('canvas')];
      const c = all.map(e => [e.getBoundingClientRect(), Number(e.style.zIndex) || 0, e])
      .filter(([r, z, e]) => r.width > 300 && r.width < 1200 && r.height > 150 && r.height < 780 &&
              getComputedStyle(e).display !== 'none')
      .sort((a, b) => b[1] - a[1])[0];
      return c ? [c[0].left, c[0].top, c[0].width, c[0].height].map(Math.round).join(',') : '' })()" \
      2>/dev/null | tail -1
}

# moves the dialog to the top right corner of the page; sets vx, vy (its
# visible top left corner) and vw (its visible width)
move_dialog () {
    tries=0
    while :; do
        r=$(dialog_rect)
        [ -n "$r" ] || return 1
        l=${r%%,*}; r=${r#*,}; t=${r%%,*}; r=${r#*,}; w=${r%%,*}
        vw=$((w - 52))
        tx=$((1278 - vw)); ty=${LUT_DIALOG_Y:-70}
        if [ $((l + 26 - tx)) -ge -8 ] && [ $((l + 26 - tx)) -le 8 ] &&
           [ $((t + 26 - ty)) -ge -8 ] && [ $((t + 26 - ty)) -le 8 ]; then
            break
        fi
        # a drag on Broadway does not always take: check where it went,
        # try again (as gegl-adjustments)
        tries=$((tries + 1))
        [ $tries -le 3 ] || return 1
        gx=$((l + w / 2)); gy=$((t + 36))
        $cdp "$view" move:$gx,$gy wait:300 down:$gx,$gy wait:300 \
          move:$(( (gx + tx + vw / 2) / 2 )),$(( (gy + ty + 10) / 2 )) wait:200 \
          move:$((tx + vw / 2)),$((ty + 10)) wait:200 up:$((tx + vw / 2 + 1)),$((ty + 10)) wait:1200 >/dev/null
    done
    vx=$((l + 26)); vy=$((t + 26))
}
# a point in the dialog, from its visible top left corner
p () { echo "$((vx + $1)),$((vy + $2))"; }

# Search Actions (/): on Broadway the search field needs a click before
# it takes the keys
SEARCH_FIELD=360,176

LUT_GUI_PHOTO=$images/baita-segantini.jpg
if [ ! -f "$LUT_GUI_PHOTO" ]; then
    echo "NOTE  gui: no $LUT_GUI_PHOTO (tests/images/fetch.py), a color gradient instead"
    LUT_GUI_PHOTO=
fi
export LUT_GUI_PHOTO
mkdir -p "$gui_out/luts"
lut=$gui_out/luts/split-tone-33.cube
python3 "$here/make-lut.py" "$lut" || { echo "FAIL  gui: make-lut.py"; exit 1; }

snapshot_begin gui
tries=0
until start_gimp lut; do
    stop_all
    tries=$((tries + 1))
    [ $tries -lt 3 ] || { fail "lut: GIMP did not start (log: $gui_out/gimp-lut.log)"; exit 1; }
done
$cdp "$view" key:/ wait:1500 click:$SEARCH_FIELD wait:500 text:"Color Lookup" wait:1500 \
  shot:"$gui_out/lut-search.png" key:Enter wait:4000 >/dev/null
if move_dialog; then
    pass "lut: the dialog opened"
    # the LUT file button, then its file chooser, which opens in GIMP's
    # folder, tests/output/gui/luts (start.sh), with the LUT as its only
    # file: a click on its row, Enter opens it (on Broadway keys typed
    # in the chooser go to its search, which finds nothing here, so a
    # typed path does not work)
    $cdp "$view" click:"$(p 200 "${LUT_FILE_Y:-115}")" wait:3000 click:"${LUT_FILE_ROW:-500,131}" wait:800 \
      shot:"$gui_out/lut-chooser.png" key:Enter wait:4000 >/dev/null
    move_dialog || true
    $cdp "$view" wait:1000 shot:"$gui_out/lut-chosen.png" >/dev/null
    # split view: the check box at the right of the Preview row
    $cdp "$view" click:"$(p $((vw - 80)) "${LUT_SPLIT_Y:-308}")" wait:6000 \
      shot:"$gui_out/lut-split.png" >/dev/null && pass "lut: file chosen, split view (see $gui_out/lut-split.png)"
    # docs/split-view.png: the image and the dialog, 1120 x 780 (with
    # Pillow; without it the whole page)
    python3 -c "import sys; from PIL import Image
Image.open(sys.argv[1]).crop((160, 30, 1280, 810)).save(sys.argv[2])" \
      "$gui_out/lut-split.png" "$docs/split-view.png" 2>/dev/null ||
      cp "$gui_out/lut-split.png" "$docs/split-view.png"
else
    fail "lut: no dialog, or it would not move into place"
fi
stop_all
snapshot_end gui || status=1
[ $status = 0 ] && echo "gui: all passed" || echo "gui: FAILED (screenshots and logs in $gui_out)"
exit $status
