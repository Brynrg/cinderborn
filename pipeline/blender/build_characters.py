"""Classic low-poly characters for the Cinderborn slice.

Faceted humanoids, roughly 300-800 triangles, flat vertex colors.
Gear stays in separate meshes: body, legs, helm, cape, weapon.
"""
from __future__ import annotations

import math
import os
import sys

import bpy

sys.path.insert(0, os.path.dirname(__file__))
from lib import (  # noqa: E402
    bind_rigid,
    box,
    clear_scene,
    ensure_action,
    export_glb,
    key_loc,
    key_rot,
    limb,
    loft,
    make_armature,
    paint_faces,
    push_nla,
    ring,
)

OUT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", "godot", "assets", "models"))


def human_bones(scale=1.0):
    s = scale
    return [
        ("root", (0, 0, 0), (0, 0, 0.12 * s), None),
        ("hips", (0, 0, 0.92 * s), (0, 0, 1.04 * s), "root"),
        ("spine", (0, 0, 1.04 * s), (0, 0, 1.22 * s), "hips"),
        ("chest", (0, 0, 1.22 * s), (0, 0, 1.44 * s), "spine"),
        ("neck", (0, 0, 1.44 * s), (0, 0, 1.56 * s), "chest"),
        ("head", (0, 0, 1.56 * s), (0, 0, 1.90 * s), "neck"),
        ("shoulder.L", (0.10 * s, 0, 1.42 * s), (0.32 * s, 0, 1.42 * s), "chest"),
        ("upper_arm.L", (0.32 * s, 0, 1.42 * s), (0.36 * s, -0.02 * s, 1.10 * s), "shoulder.L"),
        ("forearm.L", (0.36 * s, -0.02 * s, 1.10 * s), (0.34 * s, -0.04 * s, 0.84 * s), "upper_arm.L"),
        ("hand.L", (0.34 * s, -0.04 * s, 0.84 * s), (0.34 * s, -0.06 * s, 0.68 * s), "forearm.L"),
        ("shoulder.R", (-0.10 * s, 0, 1.42 * s), (-0.32 * s, 0, 1.42 * s), "chest"),
        ("upper_arm.R", (-0.32 * s, 0, 1.42 * s), (-0.36 * s, -0.02 * s, 1.10 * s), "shoulder.R"),
        ("forearm.R", (-0.36 * s, -0.02 * s, 1.10 * s), (-0.34 * s, -0.04 * s, 0.84 * s), "upper_arm.R"),
        ("hand.R", (-0.34 * s, -0.04 * s, 0.84 * s), (-0.34 * s, -0.06 * s, 0.68 * s), "forearm.R"),
        ("thigh.L", (0.12 * s, 0, 0.92 * s), (0.13 * s, 0, 0.50 * s), "hips"),
        ("shin.L", (0.13 * s, 0, 0.50 * s), (0.13 * s, 0, 0.12 * s), "thigh.L"),
        ("foot.L", (0.13 * s, 0, 0.12 * s), (0.13 * s, -0.20 * s, 0.04 * s), "shin.L"),
        ("thigh.R", (-0.12 * s, 0, 0.92 * s), (-0.13 * s, 0, 0.50 * s), "hips"),
        ("shin.R", (-0.13 * s, 0, 0.50 * s), (-0.13 * s, 0, 0.12 * s), "thigh.R"),
        ("foot.R", (-0.13 * s, 0, 0.12 * s), (-0.13 * s, -0.20 * s, 0.04 * s), "shin.R"),
        ("cloak", (0, 0.04 * s, 1.42 * s), (0, 0.18 * s, 0.58 * s), "chest"),
    ]


PALETTES = {
    "ash": {
        "skin": (0.78, 0.60, 0.46),
        "cloth": (0.30, 0.34, 0.40),
        "legs": (0.22, 0.24, 0.28),
        "helm": (0.26, 0.28, 0.34),
        "cape": (0.24, 0.26, 0.32),
        "hair": (0.10, 0.08, 0.07),
        "boot": (0.18, 0.13, 0.10),
        "weapon": (0.62, 0.62, 0.60),
        "hood": True,
        "helm_piece": False,
        "scale": 1.0,
        "ember": True,
    },
    "rook": {
        "skin": (0.72, 0.56, 0.44),
        "cloth": (0.34, 0.46, 0.52),
        "legs": (0.26, 0.32, 0.36),
        "helm": (0.22, 0.18, 0.14),
        "cape": (0.24, 0.32, 0.36),
        "hair": (0.18, 0.14, 0.12),
        "boot": (0.20, 0.15, 0.12),
        "weapon": None,
        "hood": False,
        "helm_piece": False,
        "scale": 1.04,
        "ember": False,
    },
    "iona": {
        "skin": (0.80, 0.64, 0.50),
        "cloth": (0.36, 0.52, 0.38),
        "legs": (0.26, 0.36, 0.28),
        "helm": (0.28, 0.20, 0.14),
        "cape": (0.26, 0.38, 0.28),
        "hair": (0.32, 0.20, 0.12),
        "boot": (0.22, 0.16, 0.12),
        "weapon": None,
        "hood": False,
        "helm_piece": False,
        "scale": 0.96,
        "ember": False,
    },
    "sable": {
        "skin": (0.70, 0.52, 0.40),
        "cloth": (0.54, 0.38, 0.24),
        "legs": (0.34, 0.26, 0.18),
        "helm": (0.20, 0.14, 0.10),
        "cape": (0.40, 0.28, 0.18),
        "hair": (0.16, 0.12, 0.10),
        "boot": (0.20, 0.14, 0.10),
        "weapon": (0.55, 0.52, 0.46),
        "hood": False,
        "helm_piece": False,
        "scale": 1.0,
        "ember": False,
    },
    "reaver": {
        "skin": (0.58, 0.42, 0.32),
        "cloth": (0.42, 0.20, 0.16),
        "legs": (0.24, 0.16, 0.14),
        "helm": (0.28, 0.16, 0.12),
        "cape": (0.34, 0.16, 0.12),
        "hair": (0.12, 0.10, 0.08),
        "boot": (0.16, 0.12, 0.10),
        "weapon": (0.52, 0.48, 0.42),
        "hood": True,
        "helm_piece": False,
        "scale": 1.02,
        "ember": False,
    },
    "jailer": {
        "skin": (0.56, 0.44, 0.36),
        "cloth": (0.40, 0.42, 0.46),
        "legs": (0.28, 0.30, 0.32),
        "helm": (0.48, 0.50, 0.52),
        "cape": (0.30, 0.32, 0.34),
        "hair": (0.14, 0.12, 0.10),
        "boot": (0.18, 0.18, 0.20),
        "weapon": (0.50, 0.52, 0.54),
        "hood": False,
        "helm_piece": True,
        "scale": 1.08,
        "ember": False,
    },
}


def _paint(obj, color):
    paint_faces(obj, color)
    return obj


def build_humanoid(kind: str):
    p = PALETTES[kind]
    s = p["scale"]
    meshes = []
    skin_meshes = []

    torso = loft(
        "gear_body",
        [
            ring(0, 0, 1.04 * s, 0.15 * s, 0.11 * s, 8),
            ring(0, 0, 1.18 * s, 0.17 * s, 0.12 * s, 8),
            ring(0, 0, 1.34 * s, 0.26 * s, 0.15 * s, 8),
            ring(0, 0, 1.46 * s, 0.24 * s, 0.14 * s, 8),
        ],
    )
    meshes.append(_paint(torso, p["cloth"]))

    hips = loft(
        "hips_mesh",
        [
            ring(0, 0, 0.86 * s, 0.18 * s, 0.13 * s, 8),
            ring(0, 0, 1.04 * s, 0.16 * s, 0.12 * s, 8),
        ],
    )
    meshes.append(_paint(hips, p["cloth"]))

    neck = limb("neck_mesh", (0, 0, 1.46 * s), (0, -0.01 * s, 1.56 * s), 0.065 * s, 0.06 * s, 6)
    (skin_meshes if kind == "ash" else meshes).append(_paint(neck, p["skin"]))

    head = loft(
        "head_mesh",
        [
            ring(0, -0.02 * s, 1.54 * s, 0.11 * s, 0.11 * s, 8),
            ring(0, -0.03 * s, 1.66 * s, 0.19 * s, 0.17 * s, 8),
            ring(0, -0.02 * s, 1.80 * s, 0.17 * s, 0.15 * s, 8),
            ring(0, 0.0, 1.92 * s, 0.07 * s, 0.07 * s, 8),
        ],
    )
    (skin_meshes if kind == "ash" else meshes).append(_paint(head, p["skin"]))

    for side, x in (("L", 0.07 * s), ("R", -0.07 * s)):
        eye = box(f"eye{side}", (0.045 * s, 0.022 * s, 0.032 * s), (x, -0.185 * s, 1.70 * s))
        meshes.append(_paint(eye, (0.10, 0.08, 0.07)))
    mouth = box("mouth", (0.06 * s, 0.016 * s, 0.014 * s), (0, -0.175 * s, 1.60 * s))
    meshes.append(_paint(mouth, (0.46, 0.26, 0.22)))
    # Eyes stay on the body mesh so a skin tint cannot wash them out.

    for side, sign in (("L", 1.0), ("R", -1.0)):
        upper = limb(
            f"upper{side}",
            (0.30 * s * sign, 0, 1.42 * s),
            (0.36 * s * sign, -0.02 * s, 1.10 * s),
            0.075 * s,
            0.058 * s,
            6,
        )
        fore = limb(
            f"fore{side}",
            (0.36 * s * sign, -0.02 * s, 1.10 * s),
            (0.34 * s * sign, -0.04 * s, 0.84 * s),
            0.055 * s,
            0.046 * s,
            6,
        )
        hand = loft(
            f"hand{side}",
            [
                ring(0.34 * s * sign, -0.05 * s, 0.82 * s, 0.055 * s, 0.05 * s, 6),
                ring(0.34 * s * sign, -0.07 * s, 0.72 * s, 0.08 * s, 0.055 * s, 6),
                ring(0.34 * s * sign, -0.05 * s, 0.64 * s, 0.055 * s, 0.04 * s, 6),
            ],
        )
        meshes.append(_paint(upper, p["cloth"]))
        (skin_meshes if kind == "ash" else meshes).append(_paint(fore, p["skin"]))
        (skin_meshes if kind == "ash" else meshes).append(_paint(hand, p["skin"]))

    if p["ember"]:
        ember = loft(
            "ember",
            [
                ring(0.34 * s, -0.07 * s, 0.78 * s, 0.07 * s, 0.06 * s, 6),
                ring(0.34 * s, -0.08 * s, 0.68 * s, 0.08 * s, 0.065 * s, 6),
            ],
        )
        meshes.append(_paint(ember, (0.98, 0.52, 0.18)))

    # Join body pieces so the body gear slot is one mesh.
    # Ash keeps skin separate so character creation can recolor it.
    body = _join_keep("gear_body", meshes)
    skin = _join_keep("mesh_skin", skin_meshes) if skin_meshes else None

    leg_parts = []
    for side, sign in (("L", 1.0), ("R", -1.0)):
        thigh = limb(
            f"thigh{side}",
            (0.12 * s * sign, 0, 0.92 * s),
            (0.13 * s * sign, 0, 0.50 * s),
            0.08 * s,
            0.062 * s,
            6,
        )
        shin = limb(
            f"shin{side}",
            (0.13 * s * sign, 0, 0.50 * s),
            (0.13 * s * sign, 0.0, 0.14 * s),
            0.058 * s,
            0.048 * s,
            6,
        )
        foot = loft(
            f"foot{side}",
            [
                ring(0.13 * s * sign, 0.03 * s, 0.11 * s, 0.06 * s, 0.07 * s, 6),
                ring(0.13 * s * sign, -0.10 * s, 0.05 * s, 0.07 * s, 0.13 * s, 6),
                ring(0.13 * s * sign, -0.18 * s, 0.035 * s, 0.055 * s, 0.07 * s, 6),
            ],
        )
        leg_parts.append(_paint(thigh, p["legs"]))
        leg_parts.append(_paint(shin, p["legs"]))
        leg_parts.append(_paint(foot, p["boot"]))
    legs = _join_keep("gear_legs", leg_parts)

    if p["hood"]:
        # Hood sits back so the face stays readable from the camera.
        helm = loft(
            "gear_helm",
            [
                ring(0, 0.06 * s, 1.56 * s, 0.18 * s, 0.16 * s, 8),
                ring(0, 0.08 * s, 1.74 * s, 0.20 * s, 0.18 * s, 8),
                ring(0, 0.10 * s, 1.96 * s, 0.08 * s, 0.08 * s, 8),
            ],
        )
        _paint(helm, p["helm"])
    elif p["helm_piece"]:
        helm = loft(
            "gear_helm",
            [
                ring(0, 0, 1.58 * s, 0.18 * s, 0.17 * s, 8),
                ring(0, 0, 1.76 * s, 0.20 * s, 0.19 * s, 8),
                ring(0, 0, 1.96 * s, 0.08 * s, 0.08 * s, 8),
            ],
        )
        _paint(helm, p["helm"])
    else:
        helm = loft(
            "gear_helm",
            [
                ring(0, 0.02 * s, 1.74 * s, 0.19 * s, 0.17 * s, 8),
                ring(0, 0.03 * s, 1.86 * s, 0.17 * s, 0.15 * s, 8),
                ring(0, 0.02 * s, 1.98 * s, 0.06 * s, 0.06 * s, 8),
            ],
        )
        _paint(helm, p["hair"])

    cape = loft(
        "gear_cape",
        [
            ring(0, 0.12 * s, 1.44 * s, 0.24 * s, 0.045 * s, 6),
            ring(0, 0.16 * s, 1.05 * s, 0.28 * s, 0.05 * s, 6),
            ring(0, 0.18 * s, 0.58 * s, 0.32 * s, 0.05 * s, 6),
        ],
    )
    _paint(cape, p["cape"])

    weapon = None
    if p["weapon"]:
        blade = box("blade", (0.04 * s, 0.022 * s, 0.50 * s), (-0.34 * s, -0.08 * s, 0.50 * s))
        grip = limb("grip", (-0.34 * s, -0.08 * s, 0.78 * s), (-0.34 * s, -0.08 * s, 0.92 * s), 0.02 * s, 0.02 * s, 5)
        guard = box("guard", (0.14 * s, 0.03 * s, 0.028 * s), (-0.34 * s, -0.08 * s, 0.76 * s))
        _paint(blade, p["weapon"])
        _paint(grip, (0.22, 0.14, 0.10))
        _paint(guard, (0.40, 0.34, 0.22))
        weapon = _join_keep("gear_weapon", [blade, grip, guard])

    arm = make_armature(f"{kind}_rig", human_bones(s))
    hair = None
    if kind == "ash":
        hair = loft(
            "gear_hair",
            [
                ring(0, 0.02 * s, 1.74 * s, 0.19 * s, 0.17 * s, 8),
                ring(0, 0.03 * s, 1.86 * s, 0.17 * s, 0.15 * s, 8),
                ring(0, 0.02 * s, 1.98 * s, 0.06 * s, 0.06 * s, 8),
            ],
        )
        _paint(hair, p["hair"])

    for mesh in (body, skin, legs, helm, hair, cape, weapon):
        if mesh:
            bind_rigid(mesh, arm)
    animate_human(arm, s)
    tris = _tri_count([body, skin, legs, helm, hair, cape, weapon])
    print(kind, "tris", tris)
    return arm


def _join_keep(name, objects):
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


def _tri_count(objects):
    total = 0
    for obj in objects:
        if obj is None:
            continue
        obj.data.calc_loop_triangles()
        total += len(obj.data.loop_triangles)
    return total


def animate_human(arm, s=1.0):
    ensure_action(arm, "idle")
    for f, breath in ((1, 0.0), (20, 0.025), (40, 0.0)):
        key_loc(arm, "chest", f, (0, 0, breath * s))
        key_rot(arm, "upper_arm.L", f, (0.12, 0, 0.18))
        key_rot(arm, "upper_arm.R", f, (0.12, 0, -0.18))
        key_rot(arm, "cloak", f, (0.08 + breath, 0, 0))
        key_rot(arm, "head", f, (0.03, 0, 0.05 if f == 20 else 0))
    push_nla(arm, "idle")

    ensure_action(arm, "run")
    frames = [1, 6, 11, 16, 21]
    for i, f in enumerate(frames):
        swing = math.sin(i / 4 * math.pi * 2)
        key_rot(arm, "thigh.L", f, (swing * 0.75, 0, 0))
        key_rot(arm, "thigh.R", f, (-swing * 0.75, 0, 0))
        key_rot(arm, "shin.L", f, (max(0.0, -swing) * 0.7, 0, 0))
        key_rot(arm, "shin.R", f, (max(0.0, swing) * 0.7, 0, 0))
        key_rot(arm, "upper_arm.L", f, (-swing * 0.6, 0, 0.12))
        key_rot(arm, "upper_arm.R", f, (swing * 0.6, 0, -0.12))
        key_rot(arm, "chest", f, (0.10, 0, swing * 0.08))
        key_loc(arm, "hips", f, (0, 0, abs(swing) * 0.035 * s))
        key_rot(arm, "cloak", f, (0.22, 0, -swing * 0.1))
    push_nla(arm, "run")

    # Readable overhead swing: raise, cut across, recover.
    ensure_action(arm, "attack_windup")
    key_rot(arm, "upper_arm.R", 1, (0.12, 0, -0.18))
    key_rot(arm, "forearm.R", 1, (0, 0, 0))
    key_rot(arm, "chest", 1, (0, 0, 0))
    key_rot(arm, "upper_arm.R", 8, (-2.1, 0.15, -0.2))
    key_rot(arm, "forearm.R", 8, (-0.5, 0, 0))
    key_rot(arm, "chest", 8, (-0.15, 0, 0.45))
    key_rot(arm, "cloak", 8, (0.12, 0, 0.15))
    push_nla(arm, "attack_windup")

    ensure_action(arm, "attack_strike")
    key_rot(arm, "upper_arm.R", 1, (-2.1, 0.15, -0.2))
    key_rot(arm, "chest", 1, (-0.15, 0, 0.45))
    key_rot(arm, "upper_arm.R", 5, (0.7, -0.3, 0.8))
    key_rot(arm, "forearm.R", 5, (0.3, 0, 0))
    key_rot(arm, "chest", 5, (0.2, 0, -0.55))
    key_rot(arm, "upper_arm.R", 12, (0.12, 0, -0.18))
    key_rot(arm, "chest", 12, (0, 0, 0))
    push_nla(arm, "attack_strike")

    ensure_action(arm, "cast")
    key_rot(arm, "upper_arm.L", 1, (0.12, 0, 0.18))
    key_rot(arm, "upper_arm.L", 8, (-1.6, 0, 0.25))
    key_rot(arm, "forearm.L", 8, (-0.35, 0, 0))
    key_rot(arm, "chest", 8, (-0.1, 0, -0.2))
    key_rot(arm, "upper_arm.L", 16, (-1.2, 0, 0.15))
    key_rot(arm, "upper_arm.L", 22, (0.12, 0, 0.18))
    key_rot(arm, "chest", 22, (0, 0, 0))
    push_nla(arm, "cast")

    ensure_action(arm, "dodge")
    key_rot(arm, "chest", 1, (0, 0, 0))
    key_loc(arm, "hips", 1, (0, 0, 0))
    key_rot(arm, "chest", 5, (0.5, 0, 0))
    key_loc(arm, "hips", 5, (0, -0.1 * s, -0.05 * s))
    key_rot(arm, "thigh.L", 5, (0.55, 0, 0))
    key_rot(arm, "thigh.R", 5, (0.55, 0, 0))
    key_rot(arm, "chest", 12, (0, 0, 0))
    key_loc(arm, "hips", 12, (0, 0, 0))
    key_rot(arm, "thigh.L", 12, (0, 0, 0))
    key_rot(arm, "thigh.R", 12, (0, 0, 0))
    push_nla(arm, "dodge")

    ensure_action(arm, "hit")
    key_rot(arm, "chest", 1, (0, 0, 0))
    key_rot(arm, "chest", 4, (-0.4, 0, 0.2))
    key_rot(arm, "head", 4, (-0.25, 0, 0))
    key_rot(arm, "upper_arm.L", 4, (0.4, 0, 0.4))
    key_rot(arm, "chest", 12, (0, 0, 0))
    key_rot(arm, "head", 12, (0, 0, 0))
    key_rot(arm, "upper_arm.L", 12, (0.12, 0, 0.18))
    push_nla(arm, "hit")

    ensure_action(arm, "death")
    key_rot(arm, "root", 1, (0, 0, 0))
    key_loc(arm, "root", 1, (0, 0, 0))
    key_rot(arm, "root", 16, (1.45, 0, 0.15))
    key_loc(arm, "root", 16, (0, 0.15 * s, -0.05 * s))
    key_rot(arm, "root", 24, (1.55, 0, 0.15))
    push_nla(arm, "death")


def ring_xz(cx, cy, cz, rx, rz, n=7):
    """Vertical cross-section. Wolf rings stack along Y, so height lives in Z."""
    pts = []
    for i in range(n):
        a = (i / n) * math.tau
        pts.append((cx + math.cos(a) * rx, cy, cz + math.sin(a) * rz))
    return pts


def wolf_bones():
    return [
        ("root", (0, 0, 0), (0, 0, 0.08), None),
        ("hips", (0, 0.20, 0.50), (0, 0.08, 0.52), "root"),
        ("spine", (0, 0.08, 0.52), (0, -0.06, 0.54), "hips"),
        ("chest", (0, -0.06, 0.54), (0, -0.22, 0.52), "spine"),
        ("neck", (0, -0.22, 0.52), (0, -0.34, 0.44), "chest"),
        ("head", (0, -0.34, 0.44), (0, -0.50, 0.38), "neck"),
        ("jaw", (0, -0.44, 0.34), (0, -0.58, 0.30), "head"),
        ("tail", (0, 0.24, 0.52), (0, 0.50, 0.50), "hips"),
        ("thigh.L", (0.16, 0.16, 0.48), (0.18, 0.18, 0.26), "hips"),
        ("shin.L", (0.18, 0.18, 0.26), (0.16, 0.14, 0.05), "thigh.L"),
        ("thigh.R", (-0.16, 0.16, 0.48), (-0.18, 0.18, 0.26), "hips"),
        ("shin.R", (-0.18, 0.18, 0.26), (-0.16, 0.14, 0.05), "thigh.R"),
        ("upper.L", (0.16, -0.16, 0.48), (0.18, -0.14, 0.26), "chest"),
        ("lower.L", (0.18, -0.14, 0.26), (0.16, -0.18, 0.05), "upper.L"),
        ("upper.R", (-0.16, -0.16, 0.48), (-0.18, -0.14, 0.26), "chest"),
        ("lower.R", (-0.18, -0.14, 0.26), (-0.16, -0.18, 0.05), "upper.R"),
    ]


def build_wolf():
    fur = (0.34, 0.31, 0.28)
    belly = (0.48, 0.44, 0.38)
    dark = (0.16, 0.14, 0.13)
    parts = []
    # Stocky barrel: shorter than the old deer wolf, tall enough to read in the road camera.
    body = loft(
        "body",
        [
            ring_xz(0, 0.26, 0.50, 0.20, 0.16, 7),
            ring_xz(0, 0.08, 0.52, 0.25, 0.19, 7),
            ring_xz(0, -0.10, 0.54, 0.24, 0.18, 7),
            ring_xz(0, -0.24, 0.50, 0.18, 0.15, 7),
        ],
    )
    parts.append(_paint(body, fur))
    chest = loft(
        "chest",
        [
            ring_xz(0, -0.04, 0.40, 0.16, 0.10, 6),
            ring_xz(0, -0.20, 0.40, 0.15, 0.09, 6),
        ],
    )
    parts.append(_paint(chest, belly))
    neck = limb("neck", (0, -0.22, 0.50), (0, -0.34, 0.42), 0.13, 0.11, 6)
    parts.append(_paint(neck, fur))
    head = loft(
        "head",
        [
            ring_xz(0, -0.34, 0.42, 0.13, 0.12, 6),
            ring_xz(0, -0.44, 0.40, 0.14, 0.12, 6),
            ring_xz(0, -0.54, 0.36, 0.08, 0.07, 6),
        ],
    )
    parts.append(_paint(head, fur))
    snout = limb("snout", (0, -0.52, 0.35), (0, -0.68, 0.31), 0.065, 0.035, 6)
    parts.append(_paint(snout, dark))
    nose = box("nose", (0.05, 0.035, 0.035), (0, -0.70, 0.31))
    parts.append(_paint(nose, (0.08, 0.07, 0.06)))
    for side, x in (("L", 0.08), ("R", -0.08)):
        ear = loft(
            f"ear{side}",
            [
                ring_xz(x, -0.38, 0.52, 0.045, 0.03, 4),
                ring_xz(x * 1.12, -0.36, 0.66, 0.016, 0.012, 4),
            ],
        )
        parts.append(_paint(ear, dark))
        eye = box(f"eye{side}", (0.036, 0.022, 0.028), (x * 0.75, -0.48, 0.44))
        parts.append(_paint(eye, (0.90, 0.48, 0.14)))
    tail = loft(
        "tail",
        [
            ring_xz(0, 0.24, 0.52, 0.09, 0.08, 6),
            ring_xz(0, 0.38, 0.56, 0.16, 0.14, 6),
            ring_xz(0, 0.52, 0.50, 0.12, 0.11, 6),
        ],
    )
    parts.append(_paint(tail, fur))
    for name, x, y0, y1 in (
        ("fl", 0.16, -0.16, -0.18),
        ("fr", -0.16, -0.16, -0.18),
        ("bl", 0.16, 0.16, 0.18),
        ("br", -0.16, 0.16, 0.18),
    ):
        upper = limb(f"u{name}", (x, y0, 0.46), (x * 1.06, y1, 0.26), 0.095, 0.08, 5)
        lower = limb(f"l{name}", (x * 1.06, y1, 0.26), (x, y0 - 0.02, 0.06), 0.075, 0.062, 5)
        paw = loft(
            f"p{name}",
            [
                ring(x, y0 - 0.02, 0.05, 0.07, 0.08, 5),
                ring(x, y0 - 0.08, 0.025, 0.075, 0.09, 5),
            ],
        )
        parts.append(_paint(upper, fur))
        parts.append(_paint(lower, dark))
        parts.append(_paint(paw, dark))
    mesh = _join_keep("wolf_body", parts)
    arm = make_armature("wolf_rig", wolf_bones())
    bind_rigid(mesh, arm)
    animate_wolf(arm)
    mesh.data.calc_loop_triangles()
    print("wolf tris", len(mesh.data.loop_triangles))
    return arm


def animate_wolf(arm):
    ensure_action(arm, "idle")
    for f, b in ((1, 0.0), (18, 0.02), (36, 0.0)):
        key_loc(arm, "chest", f, (0, 0, b))
        key_rot(arm, "tail", f, (0.15, 0, 0.2 if f == 18 else -0.15))
        key_rot(arm, "head", f, (0.04, 0, 0))
    push_nla(arm, "idle")

    ensure_action(arm, "run")
    frames = [1, 5, 9, 13, 17]
    for i, f in enumerate(frames):
        sw = math.sin(i / 4 * math.pi * 2)
        key_rot(arm, "thigh.L", f, (sw * 0.65, 0, 0))
        key_rot(arm, "thigh.R", f, (-sw * 0.65, 0, 0))
        key_rot(arm, "upper.L", f, (-sw * 0.65, 0, 0))
        key_rot(arm, "upper.R", f, (sw * 0.65, 0, 0))
        key_loc(arm, "hips", f, (0, 0, abs(sw) * 0.03))
        key_rot(arm, "spine", f, (0.06, 0, 0))
    push_nla(arm, "run")

    ensure_action(arm, "attack_windup")
    key_rot(arm, "chest", 1, (0, 0, 0))
    key_rot(arm, "chest", 8, (-0.3, 0, 0))
    key_loc(arm, "hips", 8, (0, 0.08, -0.03))
    key_rot(arm, "head", 8, (-0.25, 0, 0))
    push_nla(arm, "attack_windup")

    ensure_action(arm, "attack_strike")
    key_rot(arm, "chest", 1, (-0.3, 0, 0))
    key_rot(arm, "chest", 5, (0.4, 0, 0))
    key_loc(arm, "root", 5, (0, -0.14, 0))
    key_rot(arm, "jaw", 5, (0.45, 0, 0))
    key_rot(arm, "chest", 12, (0, 0, 0))
    key_loc(arm, "root", 12, (0, 0, 0))
    key_rot(arm, "jaw", 12, (0, 0, 0))
    push_nla(arm, "attack_strike")

    ensure_action(arm, "cast")
    key_rot(arm, "head", 1, (0, 0, 0))
    key_rot(arm, "head", 10, (-0.35, 0, 0))
    key_rot(arm, "head", 18, (0, 0, 0))
    push_nla(arm, "cast")

    ensure_action(arm, "dodge")
    key_loc(arm, "root", 1, (0, 0, 0))
    key_loc(arm, "root", 6, (0.16, 0, 0))
    key_loc(arm, "root", 12, (0, 0, 0))
    push_nla(arm, "dodge")

    ensure_action(arm, "hit")
    key_rot(arm, "spine", 1, (0, 0, 0))
    key_rot(arm, "spine", 4, (0.28, 0, 0.22))
    key_rot(arm, "spine", 10, (0, 0, 0))
    push_nla(arm, "hit")

    ensure_action(arm, "death")
    key_rot(arm, "root", 1, (0, 0, 0))
    key_rot(arm, "root", 16, (0, 1.35, 0))
    key_loc(arm, "root", 16, (0, 0, -0.04))
    push_nla(arm, "death")


def build_arbiter():
    s = 1.85
    plate = (0.58, 0.59, 0.62)
    plate_dark = (0.36, 0.37, 0.40)
    cloth = (0.62, 0.12, 0.12)
    meshes = []

    torso = loft(
        "gear_body",
        [
            ring(0, 0, 0.98 * s, 0.24 * s, 0.16 * s, 8),
            ring(0, 0, 1.16 * s, 0.28 * s, 0.18 * s, 8),
            ring(0, 0, 1.34 * s, 0.32 * s, 0.20 * s, 8),
            ring(0, 0, 1.46 * s, 0.26 * s, 0.17 * s, 8),
        ],
    )
    meshes.append(_paint(torso, plate))
    hips = loft("hips_mesh", [ring(0, 0, 0.84 * s, 0.22 * s, 0.15 * s, 8), ring(0, 0, 1.00 * s, 0.24 * s, 0.16 * s, 8)])
    meshes.append(_paint(hips, plate_dark))

    for side, sign in (("L", 1.0), ("R", -1.0)):
        pauldron = loft(
            f"pauldron{side}",
            [
                ring(0.34 * s * sign, 0, 1.40 * s, 0.12 * s, 0.12 * s, 6),
                ring(0.40 * s * sign, 0, 1.50 * s, 0.16 * s, 0.14 * s, 6),
                ring(0.36 * s * sign, 0, 1.58 * s, 0.10 * s, 0.10 * s, 6),
            ],
        )
        upper = limb(f"upper{side}", (0.36 * s * sign, 0, 1.38 * s), (0.42 * s * sign, 0, 1.08 * s), 0.09 * s, 0.075 * s, 6)
        fore = limb(f"fore{side}", (0.42 * s * sign, 0, 1.08 * s), (0.42 * s * sign, -0.02 * s, 0.82 * s), 0.07 * s, 0.06 * s, 6)
        hand = loft(
            f"hand{side}",
            [
                ring(0.42 * s * sign, -0.02 * s, 0.80 * s, 0.06 * s, 0.05 * s, 6),
                ring(0.42 * s * sign, -0.04 * s, 0.68 * s, 0.07 * s, 0.05 * s, 6),
            ],
        )
        meshes.append(_paint(pauldron, plate))
        meshes.append(_paint(upper, plate_dark))
        meshes.append(_paint(fore, plate))
        meshes.append(_paint(hand, plate_dark))
    body = _join_keep("gear_body", meshes)

    leg_parts = []
    for side, sign in (("L", 1.0), ("R", -1.0)):
        thigh = limb(f"thigh{side}", (0.14 * s * sign, 0, 0.86 * s), (0.15 * s * sign, 0, 0.48 * s), 0.10 * s, 0.08 * s, 6)
        shin = limb(f"shin{side}", (0.15 * s * sign, 0, 0.48 * s), (0.15 * s * sign, 0, 0.14 * s), 0.075 * s, 0.065 * s, 6)
        boot = loft(
            f"boot{side}",
            [
                ring(0.15 * s * sign, 0.02 * s, 0.12 * s, 0.07 * s, 0.08 * s, 6),
                ring(0.15 * s * sign, -0.10 * s, 0.05 * s, 0.075 * s, 0.12 * s, 6),
            ],
        )
        leg_parts.append(_paint(thigh, plate_dark))
        leg_parts.append(_paint(shin, plate))
        leg_parts.append(_paint(boot, (0.16, 0.16, 0.18)))
    legs = _join_keep("gear_legs", leg_parts)

    helm = loft(
        "gear_helm",
        [
            ring(0, 0, 1.52 * s, 0.16 * s, 0.16 * s, 8),
            ring(0, -0.01 * s, 1.68 * s, 0.18 * s, 0.18 * s, 8),
            ring(0, 0, 1.86 * s, 0.08 * s, 0.08 * s, 8),
        ],
    )
    _paint(helm, plate)
    slit = box("slit", (0.16 * s, 0.03 * s, 0.035 * s), (0, -0.18 * s, 1.68 * s))
    _paint(slit, (0.95, 0.46, 0.14))
    helm = _join_keep("gear_helm", [helm, slit])

    cape = loft(
        "gear_cape",
        [
            ring(0, 0.16 * s, 1.48 * s, 0.34 * s, 0.06 * s, 6),
            ring(0, 0.24 * s, 1.02 * s, 0.44 * s, 0.07 * s, 6),
            ring(0, 0.28 * s, 0.42 * s, 0.50 * s, 0.07 * s, 6),
        ],
    )
    _paint(cape, cloth)

    blade = box("greatblade", (0.07 * s, 0.025 * s, 1.15 * s), (-0.42 * s, -0.08 * s, 0.55 * s))
    guard = box("guard", (0.28 * s, 0.04 * s, 0.04 * s), (-0.42 * s, -0.08 * s, 1.14 * s))
    grip = limb("grip", (-0.42 * s, -0.08 * s, 1.16 * s), (-0.42 * s, -0.08 * s, 1.38 * s), 0.025 * s, 0.025 * s, 5)
    _paint(blade, (0.70, 0.70, 0.66))
    _paint(guard, plate)
    _paint(grip, (0.18, 0.12, 0.10))
    weapon = _join_keep("gear_weapon", [blade, guard, grip])

    # Wider stance than the human rig.
    bones = human_bones(s)
    widened = []
    for name, head, tail, parent in bones:
        if any(k in name for k in ("shoulder", "upper_arm", "forearm", "hand")):
            sign = 1 if head[0] >= 0 else -1
            head = (head[0] + 0.10 * sign * s, head[1], head[2])
            tail = (tail[0] + 0.10 * sign * s, tail[1], tail[2])
        widened.append((name, head, tail, parent))
    arm = make_armature("arbiter_rig", widened)
    for mesh in (body, legs, helm, cape, weapon):
        bind_rigid(mesh, arm)
    animate_human(arm, s)
    print("arbiter tris", _tri_count([body, legs, helm, cape, weapon]))
    return arm


def export_character(kind, builder):
    clear_scene()
    builder()
    export_glb(os.path.join(OUT, f"{kind}.glb"), animated=True)


def main():
    os.makedirs(OUT, exist_ok=True)
    for kind in ("ash", "rook", "iona", "sable", "reaver", "jailer"):
        export_character(kind, lambda k=kind: build_humanoid(k))
    export_character("wolf", build_wolf)
    export_character("arbiter", build_arbiter)


if __name__ == "__main__":
    main()
