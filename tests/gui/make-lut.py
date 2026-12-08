#!/usr/bin/env python3
# Writes a 33 point 3D .cube LUT with a film-like look, for the
# screenshots of tests/gui/shots.sh: a soft S curve for contrast, cool
# teal shadows, warm highlights and a little more saturation. Made here
# so that the screenshots need no LUT pack (which have their own
# licences).
#   tests/gui/make-lut.py <file.cube>
#
# Copyright 2026 David
# SPDX-License-Identifier: LGPL-3.0-or-later
import math
import sys

N = 33


def look(r, g, b):
    y = 0.2126 * r + 0.7152 * g + 0.0722 * b
    out = []
    for c, v in enumerate((r, g, b)):
        # saturation 1.15 around the luma
        v = y + 1.15 * (v - y)
        # soft S curve
        v = 0.5 + 0.5 * math.tanh(2.0 * (v - 0.5)) / math.tanh(1.0)
        # split tone: shadows to teal, highlights to orange
        v += (1 - y) ** 2 * (-0.05, 0.02, 0.06)[c] + y ** 2 * (0.06, 0.015, -0.06)[c]
        out.append(min(max(v, 0.0), 1.0))
    return out


with open(sys.argv[1], 'w') as f:
    f.write('TITLE "split tone"\nLUT_3D_SIZE %d\n' % N)
    for b in range(N):
        for g in range(N):
            for r in range(N):
                f.write('%.6f %.6f %.6f\n' % tuple(look(r / (N - 1), g / (N - 1), b / (N - 1))))
