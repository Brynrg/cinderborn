"""Build chunky, readable characters for the Cinderborn slice.

Silhouettes:
- Ash: hood + single cloak mass + short blade + ember hand
- Rook / Iona / Sable: same body, different cloak color and hood
- Ash wolf: low, wide, pointed ears
- Arbiter: huge armored mass, simple helm, one crimson cloak, greatsword
No filigree, spikes, or layered capes.
"""
from __future__ import annotations

import math
import os
import sys

import bpy

sys.path.insert(0, os.path.dirname(__file__))
from lib import (  # noqa: E402
    bind_nearest,
    box,
    clear_scene,
    ensure_action,
    export_glb,
    join,
    key_loc,
    key_rot,
    make_armature,
    push_nla,
    set_color_material,
    shade_flat,
)

OUT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", "godot", "assets", "models"))


def human_bones(scale=1.0):
    s = scale
    return [
        ("root", (0, 0, 0), (0, 0, 0.15 * s), None),
        ("hips", (0, 0, 0.85 * s), (0, 0, 1.02 * s), "root"),
        ("spine", (0, 0, 1.02 * s), (0, 0, 1.22 * s), "hips"),
        ("chest", (0, 0, 1.22 * s), (0, 0, 1.42 * s), "spine"),
        ("neck", (0, 0, 1.42 * s), (0, 0, 1.52 * s), "chest"),
        ("head", (0, 0, 1.52 * s), (0, 0, 1.78 * s), "neck"),
        ("shoulder.L", (0.10 * s, 0, 1.40 * s), (0.32 * s, 0, 1.40 * s), "chest"),
        ("upper_arm.L", (0.32 * s, 0, 1.40 * s), (0.34 * s, 0, 1.10 * s), "shoulder.L"),
        ("forearm.L", (0.34 * s, 0, 1.10 * s), (0.34 * s, 0, 0.86 * s), "upper_arm.L"),
        ("hand.L", (0.34 * s, 0, 0.86 * s), (0.34 * s, 0, 0.74 * s), "forearm.L"),
        ("shoulder.R", (-0.10 * s, 0, 1.40 * s), (-0.32 * s, 0, 1.40 * s), "chest"),
        ("upper_arm.R", (-0.32 * s, 0, 1.40 * s), (-0.34 * s, 0, 1.10 * s), "shoulder.R"),
        ("forearm.R", (-0.34 * s, 0, 1.10 * s), (-0.34 * s, 0, 0.86 * s), "upper_arm.R"),
        ("hand.R", (-0.34 * s, 0, 0.86 * s), (-0.34 * s, 0, 0.74 * s), "forearm.R"),
        ("thigh.L", (0.12 * s, 0, 0.85 * s), (0.12 * s, 0, 0.46 * s), "hips"),
        ("shin.L", (0.12 * s, 0, 0.46 * s), (0.12 * s, 0, 0.10 * s), "thigh.L"),
        ("foot.L", (0.12 * s, 0, 0.10 * s), (0.12 * s, -0.18 * s, 0.04 * s), "shin.L"),
        ("thigh.R", (-0.12 * s, 0, 0.85 * s), (-0.12 * s, 0, 0.46 * s), "hips"),
        ("shin.R", (-0.12 * s, 0, 0.46 * s), (-0.12 * s, 0, 0.10 * s), "thigh.R"),
        ("foot.R", (-0.12 * s, 0, 0.10 * s), (-0.12 * s, -0.18 * s, 0.04 * s), "shin.R"),
        ("cloak", (0, 0.06 * s, 1.38 * s), (0, 0.22 * s, 0.55 * s), "chest"),
    ]


def build_humanoid(kind: str):
    palettes = {
        "ash": {
            "cloth": (0.16, 0.16, 0.18),
            "cloak": (0.10, 0.10, 0.12),
            "hood": (0.08, 0.08, 0.10),
            "skin": (0.62, 0.46, 0.36),
            "boot": (0.14, 0.12, 0.11),
            "blade": (0.72, 0.70, 0.64),
            "ember": True,
            "scale": 1.0,
            "has_hood": True,
        },
        "rook": {
            "cloth": (0.26, 0.36, 0.40),
            "cloak": (0.20, 0.30, 0.34),
            "hood": (0.16, 0.24, 0.28),
            "skin": (0.58, 0.44, 0.36),
            "boot": (0.16, 0.14, 0.12),
            "blade": None,
            "ember": False,
            "scale": 1.06,
            "has_hood": True,
        },
        "iona": {
            "cloth": (0.28, 0.42, 0.32),
            "cloak": (0.22, 0.36, 0.26),
            "hood": (0.18, 0.30, 0.22),
            "skin": (0.64, 0.50, 0.40),
            "boot": (0.18, 0.15, 0.12),
            "blade": None,
            "ember": False,
            "scale": 0.98,
            "has_hood": True,
        },
        "sable": {
            "cloth": (0.46, 0.32, 0.20),
            "cloak": (0.38, 0.26, 0.16),
            "hood": (0.30, 0.20, 0.12),
            "skin": (0.58, 0.44, 0.34),
            "boot": (0.18, 0.13, 0.10),
            "blade": (0.68, 0.64, 0.56),
            "ember": False,
            "scale": 1.0,
            "has_hood": True,
        },
        "reaver": {
            "cloth": (0.46, 0.22, 0.16),
            "cloak": (0.38, 0.18, 0.14),
            "hood": (0.30, 0.14, 0.12),
            "skin": (0.52, 0.38, 0.30),
            "boot": (0.14, 0.11, 0.10),
            "blade": (0.62, 0.56, 0.48),
            "ember": False,
            "scale": 1.04,
            "has_hood": True,
        },
        "jailer": {
            "cloth": (0.42, 0.44, 0.48),
            "cloak": (0.32, 0.34, 0.38),
            "hood": (0.28, 0.30, 0.34),
            "skin": (0.50, 0.40, 0.34),
            "boot": (0.16, 0.16, 0.18),
            "blade": (0.58, 0.60, 0.62),
            "ember": False,
            "scale": 1.10,
            "has_hood": False,
        },
    }
    p = palettes[kind]
    s = p["scale"]
    parts = []

    torso = box("torso", (0.46 * s, 0.30 * s, 0.52 * s), (0, 0, 1.18 * s))
    set_color_material(torso, f"{kind}_cloth", p["cloth"])
    parts.append(torso)

    hips = box("hips", (0.42 * s, 0.28 * s, 0.22 * s), (0, 0, 0.88 * s))
    set_color_material(hips, f"{kind}_cloth", p["cloth"])
    parts.append(hips)

    for side, x in (("L", 0.12 * s), ("R", -0.12 * s)):
        thigh = box(f"thigh{side}", (0.16 * s, 0.16 * s, 0.40 * s), (x, 0, 0.66 * s))
        shin = box(f"shin{side}", (0.14 * s, 0.14 * s, 0.34 * s), (x, 0, 0.30 * s))
        boot = box(f"boot{side}", (0.18 * s, 0.28 * s, 0.12 * s), (x, -0.06 * s, 0.06 * s))
        set_color_material(thigh, f"{kind}_cloth", p["cloth"])
        set_color_material(shin, f"{kind}_cloth", p["cloth"])
        set_color_material(boot, f"{kind}_boot", p["boot"], roughness=0.85)
        parts.extend([thigh, shin, boot])

    for side, x in (("L", 0.34 * s), ("R", -0.34 * s)):
        upper = box(f"upper{side}", (0.15 * s, 0.15 * s, 0.32 * s), (x, 0, 1.24 * s))
        fore = box(f"fore{side}", (0.13 * s, 0.13 * s, 0.26 * s), (x, -0.02 * s, 0.96 * s))
        hand = box(f"hand{side}", (0.13 * s, 0.12 * s, 0.12 * s), (x, -0.03 * s, 0.80 * s))
        set_color_material(upper, f"{kind}_cloth", p["cloth"])
        set_color_material(fore, f"{kind}_cloth", p["cloth"])
        set_color_material(hand, f"{kind}_skin", p["skin"], roughness=0.6)
        parts.extend([upper, fore, hand])

    # One cloak mass and a blunt hood. No layered cloth or pointed peak.
    cloak = box("cloak", (0.62 * s, 0.16 * s, 0.98 * s), (0, 0.16 * s, 0.92 * s))
    set_color_material(cloak, f"{kind}_cloak", p["cloak"], roughness=0.86)
    parts.append(cloak)
    shoulders = box("shoulders", (0.70 * s, 0.34 * s, 0.16 * s), (0, 0.02 * s, 1.40 * s))
    set_color_material(shoulders, f"{kind}_cloak", p["cloak"], roughness=0.86)
    parts.append(shoulders)

    if p["has_hood"]:
        hood = box("hood", (0.40 * s, 0.42 * s, 0.38 * s), (0, 0.02 * s, 1.68 * s))
        set_color_material(hood, f"{kind}_hood", p["hood"])
        parts.append(hood)
        face = box("face", (0.20 * s, 0.08 * s, 0.18 * s), (0, -0.20 * s, 1.60 * s))
        set_color_material(face, f"{kind}_face", p["skin"], roughness=0.7)
        parts.append(face)
    else:
        helm = box("helm", (0.30 * s, 0.32 * s, 0.30 * s), (0, 0, 1.68 * s))
        set_color_material(helm, f"{kind}_helm", (0.46, 0.47, 0.50), metallic=0.35, roughness=0.5)
        parts.append(helm)
        slit = box("slit", (0.18 * s, 0.04 * s, 0.05 * s), (0, -0.16 * s, 1.68 * s))
        set_color_material(slit, f"{kind}_slit", (0.08, 0.08, 0.09))
        parts.append(slit)

    if p["blade"]:
        blade = box("blade", (0.06 * s, 0.05 * s, 0.50 * s), (-0.34 * s, -0.04 * s, 0.58 * s))
        set_color_material(blade, f"{kind}_blade", p["blade"], metallic=0.4, roughness=0.4)
        parts.append(blade)
        grip = box("grip", (0.05 * s, 0.05 * s, 0.14 * s), (-0.34 * s, -0.04 * s, 0.86 * s))
        set_color_material(grip, f"{kind}_grip", (0.20, 0.14, 0.10))
        parts.append(grip)

    if p["ember"]:
        ember = box("ember", (0.14 * s, 0.14 * s, 0.14 * s), (0.34 * s, -0.04 * s, 0.80 * s))
        set_color_material(
            ember,
            "ember_hand",
            (0.95, 0.48, 0.14),
            roughness=0.35,
            emission=(1.0, 0.46, 0.12),
            emission_strength=3.5,
        )
        parts.append(ember)

    body = join(f"{kind}_body", parts)
    shade_flat(body)
    arm = make_armature(f"{kind}_rig", human_bones(s))
    bind_nearest(body, arm, max_influences=2)
    animate_human(arm, s)
    return arm


def animate_human(arm, s=1.0):
    # IDLE
    ensure_action(arm, "idle")
    for f, breath in ((1, 0.0), (24, 0.03), (48, 0.0)):
        key_loc(arm, "chest", f, (0, 0, breath * s))
        key_rot(arm, "upper_arm.L", f, (0.08, 0, 0.12))
        key_rot(arm, "upper_arm.R", f, (0.08, 0, -0.12))
        key_rot(arm, "cloak", f, (0.06 + breath, 0, 0))
        key_rot(arm, "head", f, (0.02, 0, 0.04 if f == 24 else 0))
    push_nla(arm, "idle")

    # RUN
    ensure_action(arm, "run")
    frames = [1, 7, 13, 19, 25]
    for i, f in enumerate(frames):
        swing = math.sin(i / 4 * math.pi * 2)
        key_rot(arm, "thigh.L", f, (swing * 0.7, 0, 0))
        key_rot(arm, "thigh.R", f, (-swing * 0.7, 0, 0))
        key_rot(arm, "shin.L", f, (max(0, -swing) * 0.6, 0, 0))
        key_rot(arm, "shin.R", f, (max(0, swing) * 0.6, 0, 0))
        key_rot(arm, "upper_arm.L", f, (-swing * 0.55, 0, 0.1))
        key_rot(arm, "upper_arm.R", f, (swing * 0.55, 0, -0.1))
        key_rot(arm, "chest", f, (0.12, 0, swing * 0.06))
        key_loc(arm, "hips", f, (0, 0, abs(swing) * 0.03 * s))
        key_rot(arm, "cloak", f, (0.18, 0, -swing * 0.08))
    push_nla(arm, "run")

    # ATTACK WINDUP
    ensure_action(arm, "attack_windup")
    key_rot(arm, "upper_arm.R", 1, (0.08, 0, -0.12))
    key_rot(arm, "forearm.R", 1, (0, 0, 0))
    key_rot(arm, "chest", 1, (0, 0, 0))
    key_rot(arm, "upper_arm.R", 10, (-1.3, 0.2, -0.4))
    key_rot(arm, "forearm.R", 10, (-0.4, 0, 0))
    key_rot(arm, "chest", 10, (-0.1, 0, 0.35))
    key_rot(arm, "cloak", 10, (0.1, 0, 0.1))
    push_nla(arm, "attack_windup")

    # ATTACK STRIKE
    ensure_action(arm, "attack_strike")
    key_rot(arm, "upper_arm.R", 1, (-1.3, 0.2, -0.4))
    key_rot(arm, "chest", 1, (-0.1, 0, 0.35))
    key_rot(arm, "upper_arm.R", 6, (0.9, -0.2, 0.5))
    key_rot(arm, "forearm.R", 6, (0.2, 0, 0))
    key_rot(arm, "chest", 6, (0.15, 0, -0.4))
    key_rot(arm, "upper_arm.R", 12, (0.08, 0, -0.12))
    key_rot(arm, "chest", 12, (0, 0, 0))
    push_nla(arm, "attack_strike")

    # CAST
    ensure_action(arm, "cast")
    key_rot(arm, "upper_arm.L", 1, (0.08, 0, 0.12))
    key_rot(arm, "upper_arm.L", 8, (-1.4, 0, 0.3))
    key_rot(arm, "forearm.L", 8, (-0.3, 0, 0))
    key_rot(arm, "chest", 8, (-0.08, 0, -0.15))
    key_rot(arm, "upper_arm.L", 16, (-1.1, 0, 0.2))
    key_rot(arm, "upper_arm.L", 22, (0.08, 0, 0.12))
    key_rot(arm, "chest", 22, (0, 0, 0))
    push_nla(arm, "cast")

    # DODGE
    ensure_action(arm, "dodge")
    key_rot(arm, "chest", 1, (0, 0, 0))
    key_loc(arm, "hips", 1, (0, 0, 0))
    key_rot(arm, "chest", 5, (0.45, 0, 0))
    key_loc(arm, "hips", 5, (0, -0.08 * s, -0.06 * s))
    key_rot(arm, "thigh.L", 5, (0.5, 0, 0))
    key_rot(arm, "thigh.R", 5, (0.5, 0, 0))
    key_rot(arm, "chest", 12, (0, 0, 0))
    key_loc(arm, "hips", 12, (0, 0, 0))
    key_rot(arm, "thigh.L", 12, (0, 0, 0))
    key_rot(arm, "thigh.R", 12, (0, 0, 0))
    push_nla(arm, "dodge")

    # HIT
    ensure_action(arm, "hit")
    key_rot(arm, "chest", 1, (0, 0, 0))
    key_rot(arm, "chest", 4, (-0.35, 0, 0.15))
    key_rot(arm, "head", 4, (-0.2, 0, 0))
    key_rot(arm, "chest", 12, (0, 0, 0))
    key_rot(arm, "head", 12, (0, 0, 0))
    push_nla(arm, "hit")

    # DEATH
    ensure_action(arm, "death")
    key_rot(arm, "root", 1, (0, 0, 0))
    key_loc(arm, "root", 1, (0, 0, 0))
    key_rot(arm, "root", 16, (1.4, 0, 0.2))
    key_loc(arm, "root", 16, (0, 0.2 * s, -0.1 * s))
    key_rot(arm, "chest", 16, (0.3, 0, 0))
    key_rot(arm, "root", 24, (1.55, 0, 0.2))
    push_nla(arm, "death")


def wolf_bones():
    return [
        ("root", (0, 0, 0), (0, 0, 0.1), None),
        ("hips", (0, 0.28, 0.42), (0, 0.18, 0.42), "root"),
        ("spine", (0, 0.18, 0.42), (0, -0.05, 0.46), "hips"),
        ("chest", (0, -0.05, 0.46), (0, -0.28, 0.48), "spine"),
        ("neck", (0, -0.28, 0.48), (0, -0.42, 0.56), "chest"),
        ("head", (0, -0.42, 0.56), (0, -0.62, 0.52), "neck"),
        ("jaw", (0, -0.52, 0.48), (0, -0.66, 0.44), "head"),
        ("tail", (0, 0.32, 0.46), (0, 0.62, 0.40), "hips"),
        ("thigh.L", (0.14, 0.26, 0.42), (0.14, 0.26, 0.18), "hips"),
        ("shin.L", (0.14, 0.26, 0.18), (0.14, 0.22, 0.04), "thigh.L"),
        ("thigh.R", (-0.14, 0.26, 0.42), (-0.14, 0.26, 0.18), "hips"),
        ("shin.R", (-0.14, 0.26, 0.18), (-0.14, 0.22, 0.04), "thigh.R"),
        ("upper.L", (0.14, -0.24, 0.44), (0.14, -0.24, 0.18), "chest"),
        ("lower.L", (0.14, -0.24, 0.18), (0.14, -0.28, 0.04), "upper.L"),
        ("upper.R", (-0.14, -0.24, 0.44), (-0.14, -0.24, 0.18), "chest"),
        ("lower.R", (-0.14, -0.24, 0.18), (-0.14, -0.28, 0.04), "upper.R"),
    ]


def build_wolf():
    fur = (0.74, 0.70, 0.62)
    dark = (0.28, 0.26, 0.24)
    parts = []
    body = box("body", (0.42, 1.05, 0.36), (0, 0.04, 0.48))
    set_color_material(body, "wolf_fur", fur)
    parts.append(body)
    chest = box("chest", (0.40, 0.34, 0.34), (0, -0.36, 0.50))
    set_color_material(chest, "wolf_fur", fur)
    parts.append(chest)
    neck = box("neck", (0.22, 0.20, 0.20), (0, -0.52, 0.56))
    set_color_material(neck, "wolf_fur", fur)
    parts.append(neck)
    head = box("head", (0.26, 0.28, 0.22), (0, -0.68, 0.58))
    set_color_material(head, "wolf_fur", fur)
    parts.append(head)
    snout = box("snout", (0.14, 0.26, 0.12), (0, -0.90, 0.50))
    set_color_material(snout, "wolf_dark", dark)
    parts.append(snout)
    for side, x in (("L", 0.08), ("R", -0.08)):
        ear = box(f"ear{side}", (0.07, 0.07, 0.20), (x, -0.64, 0.78))
        set_color_material(ear, "wolf_dark", dark)
        parts.append(ear)
        eye = box(f"eye{side}", (0.05, 0.04, 0.05), (x * 0.7, -0.70, 0.58))
        set_color_material(eye, "wolf_eye", (0.95, 0.48, 0.14), emission=(1.0, 0.42, 0.1), emission_strength=2.2)
        parts.append(eye)
    mane = box("mane", (0.50, 0.28, 0.16), (0, -0.16, 0.62))
    set_color_material(mane, "wolf_dark", dark)
    parts.append(mane)
    tail = box("tail", (0.12, 0.42, 0.12), (0, 0.58, 0.42))
    set_color_material(tail, "wolf_fur", fur)
    parts.append(tail)
    for name, x, y in (
        ("fl", 0.14, -0.24),
        ("fr", -0.14, -0.24),
        ("bl", 0.14, 0.26),
        ("br", -0.14, 0.26),
    ):
        upper = box(f"u{name}", (0.13, 0.13, 0.24), (x, y, 0.30))
        lower = box(f"l{name}", (0.11, 0.11, 0.20), (x, y, 0.12))
        paw = box(f"p{name}", (0.14, 0.16, 0.07), (x, y - 0.03, 0.04))
        set_color_material(upper, "wolf_fur", fur)
        set_color_material(lower, "wolf_dark", dark)
        set_color_material(paw, "wolf_dark", dark)
        parts.extend([upper, lower, paw])
    body = join("wolf_body", parts)
    shade_flat(body)
    arm = make_armature("wolf_rig", wolf_bones())
    bind_nearest(body, arm)
    animate_wolf(arm)
    return arm


def animate_wolf(arm):
    ensure_action(arm, "idle")
    for f, b in ((1, 0.0), (20, 0.02), (40, 0.0)):
        key_loc(arm, "chest", f, (0, 0, b))
        key_rot(arm, "tail", f, (0.1, 0, 0.15 if f == 20 else -0.1))
        key_rot(arm, "head", f, (0.05, 0, 0))
    push_nla(arm, "idle")

    ensure_action(arm, "run")
    frames = [1, 6, 11, 16, 21]
    for i, f in enumerate(frames):
        sw = math.sin(i / 4 * math.pi * 2)
        key_rot(arm, "thigh.L", f, (sw * 0.6, 0, 0))
        key_rot(arm, "thigh.R", f, (-sw * 0.6, 0, 0))
        key_rot(arm, "upper.L", f, (-sw * 0.6, 0, 0))
        key_rot(arm, "upper.R", f, (sw * 0.6, 0, 0))
        key_loc(arm, "hips", f, (0, 0, abs(sw) * 0.03))
        key_rot(arm, "spine", f, (0.08, 0, 0))
    push_nla(arm, "run")

    ensure_action(arm, "attack_windup")
    key_rot(arm, "chest", 1, (0, 0, 0))
    key_rot(arm, "chest", 8, (-0.25, 0, 0))
    key_loc(arm, "hips", 8, (0, 0.06, -0.04))
    key_rot(arm, "head", 8, (-0.2, 0, 0))
    push_nla(arm, "attack_windup")

    ensure_action(arm, "attack_strike")
    key_rot(arm, "chest", 1, (-0.25, 0, 0))
    key_rot(arm, "chest", 5, (0.35, 0, 0))
    key_loc(arm, "root", 5, (0, -0.12, 0))
    key_rot(arm, "jaw", 5, (0.4, 0, 0))
    key_rot(arm, "chest", 12, (0, 0, 0))
    key_loc(arm, "root", 12, (0, 0, 0))
    key_rot(arm, "jaw", 12, (0, 0, 0))
    push_nla(arm, "attack_strike")

    ensure_action(arm, "cast")
    key_rot(arm, "head", 1, (0, 0, 0))
    key_rot(arm, "head", 10, (-0.4, 0, 0))
    key_rot(arm, "head", 18, (0, 0, 0))
    push_nla(arm, "cast")

    ensure_action(arm, "dodge")
    key_loc(arm, "root", 1, (0, 0, 0))
    key_loc(arm, "root", 6, (0.15, 0, 0))
    key_loc(arm, "root", 12, (0, 0, 0))
    push_nla(arm, "dodge")

    ensure_action(arm, "hit")
    key_rot(arm, "spine", 1, (0, 0, 0))
    key_rot(arm, "spine", 4, (0.3, 0, 0.2))
    key_rot(arm, "spine", 10, (0, 0, 0))
    push_nla(arm, "hit")

    ensure_action(arm, "death")
    key_rot(arm, "root", 1, (0, 0, 0))
    key_rot(arm, "root", 16, (0, 1.4, 0))
    key_loc(arm, "root", 16, (0, 0, -0.05))
    push_nla(arm, "death")


def arbiter_bones():
    s = 1.95
    bones = human_bones(s)
    # Broader shoulders for the armored mass.
    out = []
    for b in bones:
        name, head, tail, parent = b
        if "shoulder" in name or "upper_arm" in name or "forearm" in name or "hand" in name:
            hx, hy, hz = head
            tx, ty, tz = tail
            sign = 1 if hx >= 0 else -1
            head = (hx + 0.18 * sign, hy, hz)
            tail = (tx + 0.18 * sign, ty, tz)
        out.append((name, head, tail, parent))
    return out


def build_arbiter():
    s = 1.95
    plate = (0.38, 0.38, 0.42)
    plate2 = (0.50, 0.50, 0.54)
    cloth = (0.62, 0.12, 0.12)
    parts = []

    torso = box("torso", (0.78 * s, 0.46 * s, 0.78 * s), (0, 0, 1.24 * s))
    set_color_material(torso, "arb_plate", plate, metallic=0.28, roughness=0.55)
    parts.append(torso)
    belly = box("belly", (0.62 * s, 0.38 * s, 0.30 * s), (0, 0, 0.90 * s))
    set_color_material(belly, "arb_plate2", plate2, metallic=0.24, roughness=0.58)
    parts.append(belly)

    for side, x in (("L", 0.18 * s), ("R", -0.18 * s)):
        thigh = box(f"thigh{side}", (0.24 * s, 0.24 * s, 0.46 * s), (x, 0, 0.62 * s))
        shin = box(f"shin{side}", (0.22 * s, 0.22 * s, 0.40 * s), (x, 0, 0.26 * s))
        boot = box(f"boot{side}", (0.28 * s, 0.36 * s, 0.14 * s), (x, -0.05 * s, 0.07 * s))
        set_color_material(thigh, "arb_plate", plate, metallic=0.28, roughness=0.55)
        set_color_material(shin, "arb_plate2", plate2, metallic=0.24, roughness=0.58)
        set_color_material(boot, "arb_boot", (0.16, 0.16, 0.18), metallic=0.2, roughness=0.6)
        parts.extend([thigh, shin, boot])

    for side, x in (("L", 0.52 * s), ("R", -0.52 * s)):
        pauldron = box(f"pauldron{side}", (0.36 * s, 0.34 * s, 0.28 * s), (x, 0, 1.52 * s))
        upper = box(f"upper{side}", (0.22 * s, 0.22 * s, 0.38 * s), (x, 0, 1.22 * s))
        fore = box(f"fore{side}", (0.20 * s, 0.20 * s, 0.32 * s), (x, 0, 0.92 * s))
        hand = box(f"hand{side}", (0.18 * s, 0.16 * s, 0.16 * s), (x, 0, 0.74 * s))
        set_color_material(pauldron, "arb_plate2", plate2, metallic=0.28, roughness=0.52)
        set_color_material(upper, "arb_plate", plate, metallic=0.28, roughness=0.55)
        set_color_material(fore, "arb_plate2", plate2, metallic=0.24, roughness=0.58)
        set_color_material(hand, "arb_plate", plate, metallic=0.22, roughness=0.55)
        parts.extend([pauldron, upper, fore, hand])

    helm = box("helm", (0.40 * s, 0.42 * s, 0.40 * s), (0, 0, 1.78 * s))
    set_color_material(helm, "arb_plate", plate, metallic=0.3, roughness=0.5)
    parts.append(helm)
    slit = box("slit", (0.24 * s, 0.05 * s, 0.06 * s), (0, -0.21 * s, 1.76 * s))
    set_color_material(slit, "arb_slit", (0.95, 0.46, 0.12), emission=(1.0, 0.42, 0.1), emission_strength=2.6)
    parts.append(slit)

    cloak = box("cloak", (0.92 * s, 0.18 * s, 1.45 * s), (0, 0.28 * s, 1.05 * s))
    set_color_material(cloak, "arb_cloak", cloth, roughness=0.8)
    parts.append(cloak)

    # Greatsword: thick, readable, no engraving or trim.
    blade = box("greatblade", (0.14 * s, 0.06 * s, 1.55 * s), (-0.52 * s, -0.06 * s, 0.48 * s))
    set_color_material(blade, "arb_blade", (0.78, 0.76, 0.70), metallic=0.25, roughness=0.45)
    parts.append(blade)
    guard = box("guard", (0.36 * s, 0.08 * s, 0.08 * s), (-0.52 * s, -0.06 * s, 1.22 * s))
    set_color_material(guard, "arb_guard", plate2, metallic=0.25, roughness=0.5)
    parts.append(guard)
    grip = box("ggrip", (0.08 * s, 0.08 * s, 0.26 * s), (-0.52 * s, -0.06 * s, 1.38 * s))
    set_color_material(grip, "arb_grip", (0.18, 0.12, 0.10))
    parts.append(grip)

    body = join("arbiter_body", parts)
    shade_flat(body)
    arm = make_armature("arbiter_rig", arbiter_bones())
    bind_nearest(body, arm)
    animate_human(arm, s)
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
