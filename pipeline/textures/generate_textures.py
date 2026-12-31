#!/usr/bin/env python3
"""Generate flat, limited-palette textures for the Cinderborn Godot slice.

The art direction is chunky and readable: large value blocks, little noise,
no filigree. Textures exist so ground and cloth do not look like untextured
plastic, not to add ornament.
"""
from __future__ import annotations

import math
import os
import struct
import zlib

import numpy as np
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "godot", "assets", "textures")


def _save(name: str, rgb: np.ndarray) -> None:
    os.makedirs(OUT, exist_ok=True)
    img = Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8), "RGB")
    path = os.path.join(OUT, name)
    img.save(path, optimize=True)
    print("wrote", path, img.size)


def _hash2(ix: np.ndarray, iy: np.ndarray, seed: int) -> np.ndarray:
    n = (ix * 374761393 + iy * 668265263 + seed * 1442695041) & 0xFFFFFFFF
    n = (n ^ (n >> 13)) * 1274126177
    n = n & 0xFFFFFFFF
    return (n & 0xFFFFFF) / 16777215.0


def value_noise(h: int, w: int, scale: float, seed: int) -> np.ndarray:
    ys = np.arange(h)[:, None] / scale
    xs = np.arange(w)[None, :] / scale
    x0 = np.floor(xs).astype(np.int32)
    y0 = np.floor(ys).astype(np.int32)
    fx = xs - x0
    fy = ys - y0
    fx = fx * fx * (3 - 2 * fx)
    fy = fy * fy * (3 - 2 * fy)
    n00 = _hash2(x0, y0, seed)
    n10 = _hash2(x0 + 1, y0, seed)
    n01 = _hash2(x0, y0 + 1, seed)
    n11 = _hash2(x0 + 1, y0 + 1, seed)
    nx0 = n00 * (1 - fx) + n10 * fx
    nx1 = n01 * (1 - fx) + n11 * fx
    return nx0 * (1 - fy) + nx1 * fy


def fbm(h: int, w: int, seed: int, octaves: int = 3, scale: float = 48.0) -> np.ndarray:
    total = np.zeros((h, w), dtype=np.float64)
    amp = 1.0
    norm = 0.0
    s = scale
    for i in range(octaves):
        total += value_noise(h, w, s, seed + i * 19) * amp
        norm += amp
        amp *= 0.5
        s *= 0.5
    return total / norm


def lerp_color(a, b, t):
    t = np.clip(t, 0, 1)[..., None]
    return np.array(a) * (1 - t) + np.array(b) * t


def ash_ground(size=512):
    n = fbm(size, size, 11, octaves=2, scale=96)
    # Two ash values. Large patches, no grit.
    bands = np.where(n > 0.52, 1.0, 0.0)
    return lerp_color((46, 42, 38), (62, 56, 48), bands)


def cobble(size=512):
    img = np.zeros((size, size, 3), dtype=np.float64)
    mortar = np.array((58, 54, 50), dtype=np.float64)
    img[:] = mortar
    # Eight by eight slabs. Flat fills, one value step, clear joints.
    palette = [
        (108, 104, 98),
        (90, 88, 84),
        (122, 116, 108),
        (98, 94, 90),
    ]
    cell = size // 8
    gap = 6
    for row in range(8):
        for col in range(8):
            shade = (row * 3 + col * 2) % 4
            y0 = row * cell + gap
            y1 = (row + 1) * cell - gap
            x0 = col * cell + gap
            x1 = (col + 1) * cell - gap
            img[y0:y1, x0:x1] = palette[shade]
            # A single lighter top edge so each slab reads as a chunk.
            img[y0 : y0 + 6, x0:x1] = tuple(min(255, c + 16) for c in palette[shade])
    return img


def canvas(size=256, color=(128, 104, 78), seam=(96, 76, 56)):
    img = np.zeros((size, size, 3), dtype=np.float64)
    img[:] = color
    # One broad seam. No weave.
    img[size // 2 : size // 2 + 4, :] = seam
    return img


def bark(size=256):
    img = np.zeros((size, size, 3), dtype=np.float64)
    n = fbm(size, size, 5, octaves=2, scale=40)
    bands = np.floor(n * 3) / 3
    img[:] = lerp_color((48, 36, 28), (78, 58, 42), bands)
    # Vertical grain as wide strips.
    xs = np.arange(size)[None, :]
    stripe = ((xs // 28) % 2) * 8
    img -= stripe[..., None]
    return img


def pine(size=256):
    img = np.zeros((size, size, 3), dtype=np.float64)
    n = fbm(size, size, 17, octaves=2, scale=36)
    bands = np.floor(n * 3) / 3
    img[:] = lerp_color((28, 42, 34), (46, 64, 48), bands)
    return img


def stone(size=256):
    img = np.zeros((size, size, 3), dtype=np.float64)
    n = fbm(size, size, 41, octaves=2, scale=50)
    bands = np.floor(n * 3) / 3
    img[:] = lerp_color((70, 72, 76), (108, 108, 110), bands)
    return img


def water_normal_like(size=256):
    # Stored as a simple blue albedo; the water shader does the motion.
    img = np.zeros((size, size, 3), dtype=np.float64)
    n = fbm(size, size, 3, octaves=2, scale=40)
    img[:] = lerp_color((28, 48, 58), (42, 70, 78), n)
    return img


def cloak(size=256, color=(46, 44, 48), patch=(72, 58, 46)):
    img = np.zeros((size, size, 3), dtype=np.float64)
    img[:] = color
    # Two large patches, readable at gameplay distance.
    img[40:110, 30:100] = patch
    img[150:210, 140:220] = tuple(max(0, c - 12) for c in color)
    return img


def write_icon_atlas():
    """Bold geometric ability icons, 64px, limited palette."""
    atlas = Image.new("RGBA", (320, 64), (0, 0, 0, 0))
    icons = [
        ("steel", (236, 220, 184)),
        ("fire", (240, 128, 48)),
        ("mend", (132, 188, 140)),
        ("dash", (176, 204, 220)),
        ("draught", (196, 92, 72)),
    ]
    for i, (_name, col) in enumerate(icons):
        tile = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
        px = tile.load()
        cx, cy = 32, 32
        for y in range(64):
            for x in range(64):
                dx, dy = x - cx, y - cy
                if i == 0:
                    # Thick diagonal blade and a block hilt.
                    on = abs(dx - dy) < 7 and abs(dx) < 22
                    hilt = abs(dx + 12) < 6 and abs(dy + 12) < 12
                    if on or hilt:
                        px[x, y] = (*col, 255)
                elif i == 1:
                    # One flame diamond with a lighter core.
                    if abs(dx) + abs(dy + 2) < 20 and dy < 16:
                        px[x, y] = (*col, 255)
                    if abs(dx) + abs(dy + 8) < 9:
                        px[x, y] = (255, 220, 150, 255)
                elif i == 2:
                    if (abs(dx) < 8 and abs(dy) < 20) or (abs(dy) < 8 and abs(dx) < 20):
                        px[x, y] = (*col, 255)
                elif i == 3:
                    if abs(dy) < 18 and -16 < dx < 18 and abs(dy) > abs(dx - 2) - 8 and dx > -10:
                        px[x, y] = (*col, 255)
                else:
                    # Flask: block body and a short neck.
                    if abs(dx) < 12 and  -4 < dy < 18:
                        px[x, y] = (*col, 255)
                    if abs(dx) < 6 and -18 < dy <= -4:
                        px[x, y] = (*col, 255)
        atlas.paste(tile, (i * 64, 0))
    path = os.path.join(OUT, "icons.png")
    atlas.save(path)
    print("wrote", path)


def main():
    os.makedirs(OUT, exist_ok=True)
    _save("ash_ground.png", ash_ground())
    _save("cobble.png", cobble())
    _save("canvas.png", canvas())
    _save("canvas_dark.png", canvas(color=(78, 68, 60), seam=(56, 48, 42)))
    _save("bark.png", bark())
    _save("pine.png", pine())
    _save("stone.png", stone())
    _save("water.png", water_normal_like())
    _save("cloak_ash.png", cloak())
    _save("cloak_rook.png", cloak(color=(52, 68, 72), patch=(40, 52, 56)))
    _save("cloak_iona.png", cloak(color=(62, 84, 70), patch=(48, 66, 56)))
    _save("cloak_sable.png", cloak(color=(96, 74, 52), patch=(74, 56, 40)))
    write_icon_atlas()


if __name__ == "__main__":
    main()
