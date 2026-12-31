"""Low-poly camp, road, and arena props. Flat vertex colors, no texture maps."""
from __future__ import annotations

import math
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
from lib import box, clear_scene, export_glb, limb, loft, paint_faces, ring  # noqa: E402

OUT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", "godot", "assets", "models"))


def _paint(obj, color):
    paint_faces(obj, color)
    return obj


def _join(name, objects):
    import bpy

    objects = [o for o in objects if o is not None]
    bpy.ops.object.select_all(action="DESELECT")
    for o in objects:
        o.select_set(True)
        bpy.context.view_layer.objects.active = o
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    bpy.context.view_layer.objects.active = objects[0]
    bpy.ops.object.join()
    obj = bpy.context.view_layer.objects.active
    obj.name = name
    return obj


def export_static(name, builder):
    clear_scene()
    builder()
    export_glb(os.path.join(OUT, f"{name}.glb"), animated=False)


def tent():
    parts = []
    # Two canvas slopes and a back wall. Simple A-frame, no trim.
    for sign, label in ((-1.0, "left"), (1.0, "right")):
        panel = loft(
            label,
            [
                ring(0.0, 0.0, 1.55, 0.04, 1.15, 4, rot=0.2),
                ring(1.05 * sign, 0.0, 0.18, 0.05, 1.20, 4, rot=0.2),
            ],
        )
        parts.append(_paint(panel, (0.55, 0.46, 0.34)))
    pole = limb("pole", (0, -1.15, 0.05), (0, -1.15, 1.55), 0.04, 0.035, 5)
    pole2 = limb("pole2", (0, 1.15, 0.05), (0, 1.15, 1.55), 0.04, 0.035, 5)
    ridge = limb("ridge", (0, -1.2, 1.55), (0, 1.2, 1.55), 0.035, 0.035, 5)
    parts.extend([_paint(pole, (0.28, 0.20, 0.14)), _paint(pole2, (0.28, 0.20, 0.14)), _paint(ridge, (0.28, 0.20, 0.14))])
    back = loft("back", [ring(0, 1.12, 0.15, 1.0, 0.04, 4), ring(0, 1.12, 1.15, 0.15, 0.04, 4)])
    parts.append(_paint(back, (0.42, 0.34, 0.26)))
    return _join("tent", parts)


def lean_to():
    roof = loft("roof", [ring(0, -0.2, 1.45, 1.15, 0.7, 4, rot=0.4), ring(0, 0.55, 1.05, 1.15, 0.7, 4, rot=0.4)])
    parts = [_paint(roof, (0.36, 0.28, 0.20))]
    for x in (-0.9, 0.9):
        post = limb(f"post{x}", (x, 0.55, 0.02), (x, 0.55, 1.35), 0.05, 0.045, 5)
        parts.append(_paint(post, (0.30, 0.22, 0.15)))
    crate = loft("crate", [ring(0.35, 0.05, 0.02, 0.28, 0.28, 4, rot=0.78), ring(0.35, 0.05, 0.42, 0.28, 0.28, 4, rot=0.78)])
    parts.append(_paint(crate, (0.46, 0.34, 0.22)))
    return _join("lean_to", parts)


def campfire():
    parts = []
    for i in range(7):
        a = i / 7 * math.tau
        stone = loft(
            f"stone{i}",
            [
                ring(math.cos(a) * 0.55, math.sin(a) * 0.55, 0.02, 0.14, 0.12, 5),
                ring(math.cos(a) * 0.55, math.sin(a) * 0.55, 0.16, 0.11, 0.10, 5),
            ],
        )
        parts.append(_paint(stone, (0.40, 0.39, 0.37)))
    for i, ang in enumerate((0.4, 2.2, 4.0)):
        log = limb(
            f"log{i}",
            (math.cos(ang) * 0.28, math.sin(ang) * 0.28, 0.08),
            (math.cos(ang + 2.2) * 0.28, math.sin(ang + 2.2) * 0.28, 0.10),
            0.055,
            0.05,
            5,
        )
        parts.append(_paint(log, (0.28, 0.18, 0.12)))
    flame = loft("flame", [ring(0, 0, 0.18, 0.22, 0.22, 6), ring(0, 0, 0.55, 0.16, 0.16, 6), ring(0, 0, 0.95, 0.03, 0.03, 6)])
    parts.append(_paint(flame, (0.95, 0.48, 0.14)))
    core = loft("core", [ring(0, 0, 0.22, 0.10, 0.10, 5), ring(0, 0, 0.62, 0.02, 0.02, 5)])
    parts.append(_paint(core, (1.0, 0.78, 0.32)))
    return _join("campfire", parts)


def pine():
    trunk = limb("trunk", (0, 0, 0.0), (0.04, -0.02, 1.85), 0.15, 0.09, 6)
    parts = [_paint(trunk, (0.34, 0.24, 0.15))]
    # Offset, uneven crowns so the tree reads as a faceted pine, not stacked cones.
    layers = [
        (0.08, -0.04, 1.05, 1.05, 0.92, 1.20, (0.20, 0.36, 0.22)),
        (-0.10, 0.08, 1.95, 0.78, 0.70, 1.05, (0.16, 0.32, 0.20)),
        (0.06, 0.02, 2.75, 0.48, 0.42, 0.90, (0.22, 0.38, 0.24)),
        (0.42, -0.18, 1.55, 0.42, 0.36, 0.70, (0.18, 0.34, 0.21)),
    ]
    for i, (ox, oy, z, rx, ry, h, col) in enumerate(layers):
        crown = loft(
            f"crown{i}",
            [
                ring(ox, oy, z, rx, ry, 6, rot=0.2 * i),
                ring(ox * 0.6, oy * 0.6, z + h * 0.5, rx * 0.62, ry * 0.58, 6, rot=0.35 + 0.15 * i),
                ring(ox * 0.3, oy * 0.2, z + h, 0.05, 0.04, 6),
            ],
        )
        parts.append(_paint(crown, col))
    return _join("pine", parts)


def oak():
    trunk = limb("trunk", (0, 0, 0.0), (0.06, 0.02, 1.55), 0.18, 0.12, 6)
    parts = [_paint(trunk, (0.36, 0.25, 0.16))]
    clumps = [
        (0.0, 0.0, 1.45, 0.95, 0.85, 1.15, (0.24, 0.40, 0.22)),
        (0.45, -0.2, 1.70, 0.62, 0.55, 0.85, (0.20, 0.36, 0.20)),
        (-0.40, 0.25, 1.62, 0.58, 0.52, 0.80, (0.26, 0.42, 0.24)),
        (0.05, 0.15, 2.25, 0.48, 0.42, 0.70, (0.22, 0.38, 0.22)),
    ]
    for i, (ox, oy, z, rx, ry, h, col) in enumerate(clumps):
        crown = loft(
            f"oak{i}",
            [
                ring(ox, oy, z, rx * 0.7, ry * 0.7, 6, rot=0.3 * i),
                ring(ox, oy, z + h * 0.45, rx, ry, 6, rot=0.5),
                ring(ox * 0.8, oy * 0.8, z + h, rx * 0.45, ry * 0.4, 6),
            ],
        )
        parts.append(_paint(crown, col))
    return _join("oak", parts)


def rock():
    r = loft(
        "rock",
        [
            ring(0, 0, 0.02, 0.42, 0.34, 6, rot=0.3),
            ring(0.04, -0.02, 0.22, 0.36, 0.30, 6, rot=0.5),
            ring(-0.02, 0.03, 0.40, 0.18, 0.16, 6, rot=0.2),
        ],
    )
    _paint(r, (0.42, 0.42, 0.40))
    return r


def barrel():
    b = loft(
        "barrel",
        [
            ring(0, 0, 0.02, 0.24, 0.24, 8),
            ring(0, 0, 0.28, 0.28, 0.28, 8),
            ring(0, 0, 0.62, 0.24, 0.24, 8),
        ],
    )
    _paint(b, (0.42, 0.30, 0.18))
    return b


def crate():
    c = loft(
        "crate",
        [
            ring(0, 0, 0.02, 0.30, 0.30, 4, rot=0.78),
            ring(0, 0, 0.46, 0.30, 0.30, 4, rot=0.78),
        ],
    )
    _paint(c, (0.48, 0.36, 0.22))
    return c


def pillar():
    parts = []
    base = loft("base", [ring(0, 0, 0.0, 0.55, 0.55, 6), ring(0, 0, 0.22, 0.50, 0.50, 6)])
    shaft = loft("shaft", [ring(0, 0, 0.22, 0.32, 0.32, 6), ring(0, 0, 3.3, 0.28, 0.28, 6)])
    cap = loft("cap", [ring(0, 0, 3.3, 0.46, 0.46, 6), ring(0, 0, 3.52, 0.42, 0.42, 6)])
    for o in (base, shaft, cap):
        parts.append(_paint(o, (0.52, 0.51, 0.48)))
    return _join("pillar", parts)


def broken_pillar():
    parts = []
    base = loft("base", [ring(0, 0, 0.0, 0.55, 0.55, 6), ring(0, 0, 0.22, 0.48, 0.48, 6)])
    shaft = loft("shaft", [ring(0, 0, 0.22, 0.32, 0.32, 6), ring(0.04, 0, 1.45, 0.28, 0.26, 6)])
    chunk = loft("chunk", [ring(0.55, 0.25, 0.02, 0.28, 0.22, 5), ring(0.62, 0.30, 0.28, 0.22, 0.18, 5)])
    for o in (base, shaft, chunk):
        parts.append(_paint(o, (0.48, 0.47, 0.44)))
    return _join("broken_pillar", parts)


def bridge():
    deck = loft("deck", [ring(0, 0, 0.08, 4.0, 1.5, 4, rot=0.78), ring(0, 0, 0.28, 4.0, 1.5, 4, rot=0.78)])
    parts = [_paint(deck, (0.46, 0.42, 0.36))]
    for x in (-3.5, 3.5):
        for y in (-1.35, 1.35):
            post = limb(f"post{x}{y}", (x, y, 0.2), (x, y, 1.15), 0.08, 0.07, 5)
            parts.append(_paint(post, (0.32, 0.24, 0.16)))
    for y in (-1.35, 1.35):
        rail = limb(f"rail{y}", (-3.6, y, 1.1), (3.6, y, 1.1), 0.05, 0.05, 5)
        parts.append(_paint(rail, (0.36, 0.28, 0.18)))
    return _join("bridge", parts)


def stump():
    s = loft("stump", [ring(0, 0, 0.0, 0.28, 0.28, 7), ring(0, 0, 0.38, 0.24, 0.24, 7)])
    _paint(s, (0.34, 0.24, 0.16))
    return s


def log():
    l = limb("log", (-0.7, 0, 0.14), (0.7, 0.15, 0.16), 0.14, 0.12, 6)
    _paint(l, (0.32, 0.22, 0.14))
    return l


def bush():
    parts = []
    clumps = [
        (0.0, 0.0, 0.18, 0.42, 0.36, 0.55, (0.22, 0.36, 0.18)),
        (0.22, -0.08, 0.22, 0.28, 0.24, 0.42, (0.18, 0.32, 0.16)),
        (-0.18, 0.12, 0.16, 0.26, 0.22, 0.38, (0.26, 0.40, 0.20)),
    ]
    for i, (ox, oy, z, rx, ry, h, col) in enumerate(clumps):
        crown = loft(
            f"bush{i}",
            [
                ring(ox, oy, z, rx * 0.7, ry * 0.7, 5, rot=0.4 * i),
                ring(ox, oy, z + h * 0.5, rx, ry, 5, rot=0.2),
                ring(ox * 0.7, oy * 0.7, z + h, rx * 0.35, ry * 0.3, 5),
            ],
        )
        parts.append(_paint(crown, col))
    return _join("bush", parts)


def grass():
    parts = []
    for i, (x, y, h) in enumerate(((-0.08, 0.02, 0.28), (0.06, -0.04, 0.34), (0.0, 0.08, 0.24), (0.1, 0.06, 0.22))):
        blade = loft(
            f"blade{i}",
            [
                ring(x, y, 0.0, 0.035, 0.02, 4),
                ring(x + 0.03, y, h, 0.012, 0.008, 4),
            ],
        )
        parts.append(_paint(blade, (0.28, 0.42, 0.20) if i % 2 == 0 else (0.34, 0.40, 0.18)))
    return _join("grass", parts)


def fence():
    parts = []
    for x in (-1.1, 0.0, 1.1):
        post = limb(f"post{x}", (x, 0, 0.0), (x, 0, 1.05), 0.06, 0.05, 5)
        parts.append(_paint(post, (0.34, 0.24, 0.16)))
    for z in (0.42, 0.82):
        rail = limb(f"rail{z}", (-1.2, 0, z), (1.2, 0, z), 0.04, 0.04, 5)
        parts.append(_paint(rail, (0.40, 0.30, 0.18)))
    return _join("fence", parts)


def main():
    os.makedirs(OUT, exist_ok=True)
    export_static("tent", tent)
    export_static("lean_to", lean_to)
    export_static("campfire", campfire)
    export_static("pine", pine)
    export_static("oak", oak)
    export_static("rock", rock)
    export_static("barrel", barrel)
    export_static("crate", crate)
    export_static("pillar", pillar)
    export_static("broken_pillar", broken_pillar)
    export_static("bridge", bridge)
    export_static("stump", stump)
    export_static("log", log)
    export_static("fence", fence)
    export_static("bush", bush)
    export_static("grass", grass)


if __name__ == "__main__":
    main()
