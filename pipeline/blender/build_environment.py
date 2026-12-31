"""Chunky environment props for Emberrest, Mistwood Road, and the Arbiter arena."""
from __future__ import annotations

import math
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
from lib import (  # noqa: E402
    box,
    clear_scene,
    cone,
    cylinder,
    export_glb,
    join,
    set_color_material,
    shade_flat,
    sphere,
)

OUT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", "godot", "assets", "models"))


def export_static(name, builder):
    clear_scene()
    obj = builder()
    if obj:
        shade_flat(obj)
    export_glb(os.path.join(OUT, f"{name}.glb"), animated=False)


def _canvas_panel(name, x_sign):
    import bmesh
    from lib import new_mesh
    bm = bmesh.new()
    # Ridge along Y, eave out on X. Two faces for thickness.
    y0, y1 = -1.15, 1.15
    ridge_z, eave_z = 1.72, 0.12
    eave_x = 1.15 * x_sign
    thick = 0.06 * x_sign
    verts = [
        (0.0, y0, ridge_z),
        (0.0, y1, ridge_z),
        (eave_x, y1, eave_z),
        (eave_x, y0, eave_z),
        (thick, y0, ridge_z),
        (thick, y1, ridge_z),
        (eave_x + thick, y1, eave_z),
        (eave_x + thick, y0, eave_z),
    ]
    vs = [bm.verts.new(v) for v in verts]
    bm.faces.new([vs[0], vs[1], vs[2], vs[3]])
    bm.faces.new([vs[4], vs[7], vs[6], vs[5]])
    bm.faces.new([vs[0], vs[3], vs[7], vs[4]])
    bm.faces.new([vs[1], vs[5], vs[6], vs[2]])
    bm.normal_update()
    obj = new_mesh(name, bm)
    set_color_material(obj, "tent_canvas", (0.50, 0.40, 0.30), roughness=0.9)
    return obj


def tent():
    parts = [_canvas_panel("left", -1.0), _canvas_panel("right", 1.0)]
    ridge = cylinder("ridge", 0.045, 2.4, (0, 0, 1.72), rot=(math.radians(90), 0, 0), segs=6)
    set_color_material(ridge, "tent_pole", (0.16, 0.12, 0.09))
    parts.append(ridge)
    for y in (-1.15, 1.15):
        pole = cylinder(f"pole{y}", 0.04, 1.72, (0, y, 0.86), segs=6)
        set_color_material(pole, "tent_pole", (0.16, 0.12, 0.09))
        parts.append(pole)
    back = box("back", (1.9, 0.06, 1.4), (0, 1.12, 0.75))
    set_color_material(back, "tent_back", (0.36, 0.28, 0.22))
    parts.append(back)
    return join("tent", parts)


def lean_to():
    parts = []
    roof = box("roof", (2.2, 1.6, 0.10), (0, 0, 1.5), rot=(math.radians(-18), 0, 0))
    set_color_material(roof, "lean_roof", (0.34, 0.26, 0.18))
    parts.append(roof)
    for x in (-0.95, 0.95):
        post = cylinder(f"post{x}", 0.07, 1.6, (x, 0.6, 0.8), segs=6)
        set_color_material(post, "lean_post", (0.26, 0.18, 0.12))
        parts.append(post)
    crate = box("crate", (0.5, 0.5, 0.4), (0.4, 0.1, 0.2))
    set_color_material(crate, "crate", (0.38, 0.28, 0.18))
    parts.append(crate)
    return join("lean_to", parts)


def campfire():
    parts = []
    for i in range(6):
        a = i / 6 * math.tau
        stone = sphere(f"stone{i}", 0.16, (math.cos(a) * 0.55, math.sin(a) * 0.55, 0.08), u=7, v=5, scale=(1.1, 0.9, 0.6))
        set_color_material(stone, "fire_stone", (0.28, 0.27, 0.26), roughness=0.9)
        parts.append(stone)
    for i, ang in enumerate((20, -25, 70)):
        log = cylinder(f"log{i}", 0.07, 0.7, (0, 0, 0.12), rot=(math.radians(80), 0, math.radians(ang)), segs=7)
        set_color_material(log, "fire_log", (0.22, 0.14, 0.10))
        parts.append(log)
    flame = cone("flame", 0.28, 0.9, (0, 0, 0.7), segs=7)
    set_color_material(flame, "flame", (0.95, 0.45, 0.12), emission=(1.0, 0.4, 0.08), emission_strength=5.0)
    parts.append(flame)
    core = cone("core", 0.14, 0.55, (0, 0, 0.62), segs=6)
    set_color_material(core, "flame_core", (1.0, 0.78, 0.35), emission=(1.0, 0.75, 0.3), emission_strength=6.0)
    parts.append(core)
    return join("campfire", parts)


def pine():
    parts = []
    trunk = box("trunk", (0.36, 0.36, 1.8), (0, 0, 0.9))
    set_color_material(trunk, "pine_bark", (0.28, 0.20, 0.14), roughness=0.92)
    parts.append(trunk)
    # Two blunt masses. Low segment count keeps the crown chunky, not spiky.
    layers = [(2.15, 1.45, 1.7, (0.16, 0.30, 0.24)), (3.45, 0.95, 1.45, (0.20, 0.36, 0.28))]
    for i, (z, r, h, col) in enumerate(layers):
        crown = cone(f"crown{i}", r, h, (0, 0, z), segs=6)
        set_color_material(crown, f"pine_needles{i}", col, roughness=0.9)
        parts.append(crown)
    return join("pine", parts)


def rock():
    r = box("rock", (0.9, 0.7, 0.42), (0, 0, 0.21))
    set_color_material(r, "rock", (0.42, 0.42, 0.44), roughness=0.92)
    return r


def barrel():
    b = cylinder("barrel", 0.28, 0.7, (0, 0, 0.35), segs=10)
    set_color_material(b, "barrel", (0.34, 0.24, 0.16), roughness=0.8)
    return b


def crate():
    c = box("crate", (0.5, 0.5, 0.45), (0, 0, 0.22))
    set_color_material(c, "crate", (0.40, 0.30, 0.20), roughness=0.85)
    return c


def pillar():
    parts = []
    base = box("base", (1.1, 1.1, 0.28), (0, 0, 0.14))
    shaft = box("shaft", (0.7, 0.7, 3.4), (0, 0, 1.9))
    cap = box("cap", (0.95, 0.95, 0.22), (0, 0, 3.7))
    for o in (base, shaft, cap):
        set_color_material(o, "pillar", (0.52, 0.52, 0.54), roughness=0.9)
        parts.append(o)
    return join("pillar", parts)


def broken_pillar():
    parts = []
    base = box("base", (1.1, 1.1, 0.28), (0, 0, 0.14))
    shaft = box("shaft", (0.7, 0.7, 1.6), (0, 0, 1.05))
    chunk = box("chunk", (0.6, 0.5, 0.4), (0.5, 0.3, 0.25), rot=(0.3, 0.2, 0.4))
    for o in (base, shaft, chunk):
        set_color_material(o, "pillar", (0.48, 0.48, 0.50), roughness=0.9)
        parts.append(o)
    return join("broken_pillar", parts)


def bridge():
    parts = []
    deck = box("deck", (8.0, 3.2, 0.22), (0, 0, 0.2))
    set_color_material(deck, "bridge_stone", (0.50, 0.48, 0.44), roughness=0.88)
    parts.append(deck)
    for x in (-3.6, 3.6):
        for y in (-1.5, 1.5):
            post = box(f"post{x}{y}", (0.22, 0.22, 1.1), (x, y, 0.7))
            set_color_material(post, "bridge_post", (0.30, 0.28, 0.26))
            parts.append(post)
    for y in (-1.5, 1.5):
        rail = box(f"rail{y}", (7.6, 0.12, 0.12), (0, y, 1.2))
        set_color_material(rail, "bridge_rail", (0.32, 0.30, 0.28))
        parts.append(rail)
    return join("bridge", parts)


def stump():
    s = cylinder("stump", 0.28, 0.4, (0, 0, 0.2), segs=8)
    set_color_material(s, "stump", (0.26, 0.18, 0.12))
    return s


def log():
    l = cylinder("log", 0.16, 1.4, (0, 0, 0.16), rot=(0, math.radians(90), 0.3), segs=8)
    set_color_material(l, "log", (0.24, 0.16, 0.12))
    return l


def main():
    os.makedirs(OUT, exist_ok=True)
    export_static("tent", tent)
    export_static("lean_to", lean_to)
    export_static("campfire", campfire)
    export_static("pine", pine)
    export_static("rock", rock)
    export_static("barrel", barrel)
    export_static("crate", crate)
    export_static("pillar", pillar)
    export_static("broken_pillar", broken_pillar)
    export_static("bridge", bridge)
    export_static("stump", stump)
    export_static("log", log)


if __name__ == "__main__":
    main()
