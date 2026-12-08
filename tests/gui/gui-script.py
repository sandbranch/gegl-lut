# Runs inside GIMP on a Broadway display (tests/gui/start.sh). Opens the
# photo LUT_GUI_PHOTO (a CC0 photo of tests/images), scaled to 640 pixels
# across, or without it makes a color gradient (red to the right, green
# down, blue to the left), and shows it in a window with the layer
# selected. When LUT_GUI_OUT/quit exists (or after 10 minutes) it quits
# GIMP.
#
# Copyright 2026 David
# SPDX-License-Identifier: LGPL-3.0-or-later
import array
import os
import time

import gi
gi.require_version('Gimp', '3.0')
gi.require_version('Gegl', '0.4')
from gi.repository import Gimp, Gegl, Gio  # noqa: E402

out = os.environ['LUT_GUI_OUT']
photo = os.environ.get('LUT_GUI_PHOTO', '')
W, H = 640, 400


def gradient():
    a = array.array('f')
    for y in range(H):
        for x in range(W):
            u, v = x / (W - 1), y / (H - 1)
            a.extend((u, v, 1 - u, 1.0))
    return a


if photo and os.path.exists(photo):
    image = Gimp.file_load(Gimp.RunMode.NONINTERACTIVE, Gio.File.new_for_path(photo))
    image.scale(W, round(image.get_height() * W / image.get_width()))
    layer = image.get_layers()[0]
else:
    image = Gimp.Image.new(W, H, Gimp.ImageBaseType.RGB)
    layer = Gimp.Layer.new(image, 'gradient', W, H, Gimp.ImageType.RGBA_IMAGE, 100,
                           Gimp.LayerMode.NORMAL)
    image.insert_layer(layer, None, 0)
    buf = layer.get_buffer()
    buf.set(Gegl.Rectangle.new(0, 0, W, H), "R'G'B'A float", gradient().tobytes())
    buf.flush()
    layer.update(0, 0, W, H)
image.set_selected_layers([layer])
image.clean_all()
display = Gimp.Display.new(image)
Gimp.displays_flush()
with open(os.path.join(out, 'ready'), 'w') as f:
    f.write('ready\n')

t0 = time.time()
while not os.path.exists(os.path.join(out, 'quit')) and time.time() - t0 < 600:
    time.sleep(0.3)

pdb = Gimp.get_pdb()
quit_proc = pdb.lookup_procedure('gimp-quit')
quit_config = quit_proc.create_config()
quit_config.set_property('force', True)
quit_proc.run(quit_config)
