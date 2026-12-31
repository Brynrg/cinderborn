"""Shared Blender helpers for the Cinderborn asset pipeline.

Blender is Z-up. glTF export converts to Godot Y-up.
Art direction: chunky forms, flat colors, readable silhouettes.
"""
from __future__ import annotations

import math
import os

import bpy
import bmesh
from mathutils import Euler, Vector


def clear_scene() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.fps = 24
    scene.unit_settings.system = "METRIC"


def link(obj) -> None:
    bpy.context.collection.objects.link(obj)


def new_mesh(name: str, bm: bmesh.types.BMesh) -> bpy.types.Object:
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    link(obj)
    return obj


def shade_smooth(obj) -> None:
    mesh = obj.data
    for poly in mesh.polygons:
        poly.use_smooth = True
    if hasattr(mesh, "use_auto_smooth"):
        mesh.use_auto_smooth = True
        mesh.auto_smooth_angle = math.radians(50)


def shade_flat(obj) -> None:
    """Hard facets so chunky forms keep a readable silhouette."""
    mesh = obj.data
    for poly in mesh.polygons:
        poly.use_smooth = False
    if hasattr(mesh, "use_auto_smooth"):
        mesh.use_auto_smooth = False


def set_color_material(obj, name: str, color, roughness=0.72, metallic=0.0, emission=None, emission_strength=0.0):
    mat = bpy.data.materials.get(name)
    if mat is None:
        mat = bpy.data.materials.new(name)
        mat.use_nodes = True
        bsdf = mat.node_tree.nodes.get("Principled BSDF")
        bsdf.inputs["Base Color"].default_value = (*color, 1.0)
        bsdf.inputs["Roughness"].default_value = roughness
        bsdf.inputs["Metallic"].default_value = metallic
        if emission is not None:
            key = "Emission Color" if "Emission Color" in bsdf.inputs else "Emission"
            bsdf.inputs[key].default_value = (*emission, 1.0)
            if "Emission Strength" in bsdf.inputs:
                bsdf.inputs["Emission Strength"].default_value = emission_strength
    if obj.data.materials:
        obj.data.materials[0] = mat
    else:
        obj.data.materials.append(mat)
    return mat


def box(name, size, loc=(0, 0, 0), rot=(0, 0, 0)):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    sx, sy, sz = size
    for v in bm.verts:
        v.co.x *= sx
        v.co.y *= sy
        v.co.z *= sz
    obj = new_mesh(name, bm)
    obj.location = loc
    obj.rotation_euler = rot
    return obj


def sphere(name, radius, loc=(0, 0, 0), u=12, v=8, scale=(1, 1, 1)):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=u, v_segments=v, radius=radius)
    sx, sy, sz = scale
    for vert in bm.verts:
        vert.co.x *= sx
        vert.co.y *= sy
        vert.co.z *= sz
    obj = new_mesh(name, bm)
    obj.location = loc
    return obj


def cylinder(name, radius, depth, loc=(0, 0, 0), rot=(0, 0, 0), segs=10, radius2=None):
    bm = bmesh.new()
    r2 = radius if radius2 is None else radius2
    bmesh.ops.create_cone(
        bm,
        cap_ends=True,
        cap_tris=False,
        segments=segs,
        radius1=radius,
        radius2=r2,
        depth=depth,
    )
    obj = new_mesh(name, bm)
    obj.location = loc
    obj.rotation_euler = rot
    return obj


def cone(name, radius, depth, loc=(0, 0, 0), rot=(0, 0, 0), segs=8):
    return cylinder(name, radius, depth, loc, rot, segs, radius2=0.001)


def apply_transform(obj) -> None:
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    obj.select_set(False)


def join(name, objects):
    objects = [o for o in objects if o is not None]
    bpy.ops.object.select_all(action="DESELECT")
    for o in objects:
        apply_transform(o)
        o.select_set(True)
    bpy.context.view_layer.objects.active = objects[0]
    bpy.ops.object.join()
    obj = bpy.context.view_layer.objects.active
    obj.name = name
    shade_flat(obj)
    return obj


def bevel(obj, width=0.02, segments=1):
    mod = obj.modifiers.new("Bevel", "BEVEL")
    mod.width = width
    mod.segments = segments
    mod.limit_method = "ANGLE"
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.modifier_apply(modifier=mod.name)


def make_armature(name, bones):
    """bones: list of (name, head, tail, parent_name or None)."""
    arm = bpy.data.armatures.new(name)
    arm_obj = bpy.data.objects.new(name, arm)
    link(arm_obj)
    bpy.context.view_layer.objects.active = arm_obj
    bpy.ops.object.mode_set(mode="EDIT")
    created = {}
    for bname, head, tail, parent in bones:
        eb = arm.edit_bones.new(bname)
        eb.head = Vector(head)
        eb.tail = Vector(tail)
        created[bname] = eb
        if parent:
            eb.parent = created[parent]
    bpy.ops.object.mode_set(mode="OBJECT")
    return arm_obj


def bind_nearest(mesh_obj, arm_obj, max_influences=2):
    """Assign each vertex to the nearest bones by distance to bone segments."""
    mesh_obj.parent = arm_obj
    mod = mesh_obj.modifiers.new("Armature", "ARMATURE")
    mod.object = arm_obj
    groups = {}
    for bone in arm_obj.data.bones:
        groups[bone.name] = mesh_obj.vertex_groups.new(name=bone.name)

    def dist_to_bone(p, bone):
        a = bone.head_local
        b = bone.tail_local
        ab = b - a
        denom = ab.length_squared
        t = 0.0 if denom < 1e-8 else max(0.0, min(1.0, (p - a).dot(ab) / denom))
        return (p - (a + ab * t)).length

    bones = list(arm_obj.data.bones)
    for i, v in enumerate(mesh_obj.data.vertices):
        p = mesh_obj.matrix_world @ v.co
        ranked = sorted(((dist_to_bone(p, b), b.name) for b in bones), key=lambda x: x[0])
        chosen = ranked[:max_influences]
        # Soft weights from inverse distance.
        weights = []
        for d, name in chosen:
            weights.append((name, 1.0 / max(d, 0.02)))
        total = sum(w for _, w in weights) or 1.0
        for name, w in weights:
            groups[name].add([i], w / total, "REPLACE")


def ensure_action(arm_obj, name):
    if arm_obj.animation_data is None:
        arm_obj.animation_data_create()
    act = bpy.data.actions.new(name)
    arm_obj.animation_data.action = act
    return act


def key_rot(arm_obj, bone, frame, euler):
    pb = arm_obj.pose.bones[bone]
    pb.rotation_mode = "XYZ"
    pb.rotation_euler = Euler(euler)
    pb.keyframe_insert("rotation_euler", frame=frame)


def key_loc(arm_obj, bone, frame, loc):
    pb = arm_obj.pose.bones[bone]
    pb.location = loc
    pb.keyframe_insert("location", frame=frame)


def push_nla(arm_obj, action_name):
    """Stash the current action onto NLA so glTF exports every clip."""
    ad = arm_obj.animation_data
    track = ad.nla_tracks.new()
    track.name = action_name
    act = ad.action
    start = int(act.frame_range[0])
    track.strips.new(action_name, start, act)
    ad.action = None


def paint_faces(obj, color, variation=0.07) -> None:
    """Flat per-face vertex colors. No texture maps."""
    mesh = obj.data
    shade_flat(obj)
    attr = mesh.color_attributes.get("Col")
    if attr is None:
        attr = mesh.color_attributes.new(name="Col", type="BYTE_COLOR", domain="CORNER")
    mesh.color_attributes.active_color = attr
    base = tuple(color)
    for poly in mesh.polygons:
        lift = 1.0 + variation * (poly.normal.z * 0.65 + poly.normal.y * 0.2)
        # A small stable offset so neighboring faces do not read as one plastic slab.
        wobble = ((poly.index * 17) % 5) * 0.012
        rgb = tuple(max(0.0, min(1.0, c * lift + wobble - 0.02)) for c in base)
        for li in poly.loop_indices:
            attr.data[li].color = (*rgb, 1.0)
    set_color_material(obj, obj.name + "_vcol", (1.0, 1.0, 1.0), roughness=0.86)
    mat = obj.data.materials[0]
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    links = mat.node_tree.links
    bsdf = nodes.get("Principled BSDF")
    vcol = nodes.get("VertexColor")
    if vcol is None:
        vcol = nodes.new("ShaderNodeVertexColor")
        vcol.name = "VertexColor"
        vcol.layer_name = "Col"
    links.new(vcol.outputs["Color"], bsdf.inputs["Base Color"])


def ring(cx, cy, cz, rx, ry, n=8, rot=0.0):
    pts = []
    for i in range(n):
        a = rot + (i / n) * math.tau
        pts.append((cx + math.cos(a) * rx, cy + math.sin(a) * ry, cz))
    return pts


def loft(name, rings, cap=True):
    bm = bmesh.new()
    vrings = [[bm.verts.new(p) for p in ring_pts] for ring_pts in rings]
    for i in range(len(vrings) - 1):
        a = vrings[i]
        b = vrings[i + 1]
        n = len(a)
        for k in range(n):
            bm.faces.new((a[k], a[(k + 1) % n], b[(k + 1) % n], b[k]))
    if cap and len(vrings[0]) >= 3:
        bm.faces.new(list(reversed(vrings[0])))
        bm.faces.new(vrings[-1])
    bm.normal_update()
    return new_mesh(name, bm)


def limb(name, start, end, r0, r1, n=6):
    sx, sy, sz = start
    ex, ey, ez = end
    axis = Vector((ex - sx, ey - sy, ez - sz))
    length = axis.length
    if length < 1e-5:
        length = 0.01
        axis = Vector((0, 0, 1))
    direction = axis.normalized()
    up = Vector((0, 0, 1)) if abs(direction.z) < 0.9 else Vector((0, 1, 0))
    side = direction.cross(up).normalized()
    up2 = side.cross(direction).normalized()
    rings = []
    for t, radius in ((0.0, r0), (1.0, r1)):
        center = Vector(start).lerp(Vector(end), t)
        pts = []
        for i in range(n):
            a = (i / n) * math.tau
            offset = side * math.cos(a) * radius + up2 * math.sin(a) * radius
            p = center + offset
            pts.append((p.x, p.y, p.z))
        rings.append(pts)
    return loft(name, rings, cap=True)


def bind_rigid(mesh_obj, arm_obj):
    """One bone per vertex. Classic low-poly parts stay solid while they swing."""
    mesh_obj.parent = arm_obj
    mod = mesh_obj.modifiers.new("Armature", "ARMATURE")
    mod.object = arm_obj
    groups = {bone.name: mesh_obj.vertex_groups.new(name=bone.name) for bone in arm_obj.data.bones}

    def dist_to_bone(p, bone):
        a = bone.head_local
        b = bone.tail_local
        ab = b - a
        denom = ab.length_squared
        t = 0.0 if denom < 1e-8 else max(0.0, min(1.0, (p - a).dot(ab) / denom))
        return (p - (a + ab * t)).length

    bones = list(arm_obj.data.bones)
    for i, v in enumerate(mesh_obj.data.vertices):
        p = mesh_obj.matrix_world @ v.co
        nearest = min(bones, key=lambda b: dist_to_bone(p, b))
        groups[nearest.name].add([i], 1.0, "REPLACE")


def export_glb(path: str, animated=False) -> None:
    os.makedirs(os.path.dirname(path), exist_ok=True)
    bpy.ops.object.select_all(action="SELECT")
    kwargs = dict(
        filepath=path,
        export_format="GLB",
        export_animations=animated,
        export_skins=animated,
        export_apply=False,
        export_yup=True,
    )
    # Blender 4+/5 glTF exporter extras; ignore if missing.
    try:
        bpy.ops.export_scene.gltf(
            **kwargs,
            export_nla_strips=animated,
            export_force_sampling=animated,
            export_vertex_color="ACTIVE",
        )
    except TypeError:
        bpy.ops.export_scene.gltf(**kwargs)
    print("exported", path, os.path.getsize(path))
