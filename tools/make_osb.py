#!/usr/bin/env python3
"""Draw the floor panel's wood flakes into a tile that repeats. Needs numpy and Pillow.

Usage: python3 tools/make_osb.py assets/textures/osb.webp
"""
import sys

import numpy as np
from PIL import Image

SIZE = 768
CELLS = 14  # across one tile, which covers about 0.93 m of floor
LAYERS = 9

rng = np.random.default_rng(4)
y, x = np.mgrid[0:SIZE, 0:SIZE] / SIZE * CELLS
color = np.full((SIZE, SIZE, 3), (0.55, 0.38, 0.20))
dark, light = np.array((0.60, 0.41, 0.22)), np.array((0.84, 0.66, 0.42))
for layer in range(LAYERS):
    for cy in range(CELLS):
        for cx in range(CELLS):
            ox, oy, turn, shade, half = rng.random(5)
            # Wrap around, so the tile has no seams.
            dx = (x - cx - ox + CELLS / 2) % CELLS - CELLS / 2
            dy = (y - cy - oy + CELLS / 2) % CELLS - CELLS / 2
            a = turn * 2 * np.pi
            along, across = np.cos(a) * dx + np.sin(a) * dy, np.cos(a) * dy - np.sin(a) * dx
            wide = 0.22 + 0.2 * half
            inside = (np.abs(along) < 0.95) & (np.abs(across) < wide)
            edge = np.clip((np.abs(across[inside]) / wide - 0.7) / 0.3, 0, 1)
            fiber = 0.95 + 0.09 * np.sin(across[inside] * 70 + shade * 40)
            flake = dark + (light - dark) * shade
            color[inside] = flake * (fiber * (1 - 0.28 * edge))[:, None]
Image.fromarray((np.clip(color, 0, 1) * 255).astype(np.uint8)).save(sys.argv[1], quality=82)
