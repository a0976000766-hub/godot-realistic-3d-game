# build_assets.py — Phase 3: procedurally generate all island assets
# with Blender Python (bpy). No external models/textures.
# Run: blender --background --python build_assets.py
# Outputs GLB files to ../assets/models/ and prints triangle counts.
import bpy
import math
import os
import random
import json

random.seed(42)
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "models")
OUT = os.path.normpath(OUT)
os.makedirs(OUT, exist_ok=True)

# ---------------------------------------------------------------- heightfield
def clamp(t, a, b):
    return max(a, min(b, t))

def sstep(a, b, t):
    x = clamp((t - a) / (b - a), 0.0, 1.0)
    return x * x * (3.0 - 2.0 * x)

def terrain_height(x, z):
    """Shared height function (must match gen_island.py)."""
    h = 0.5
    h += 3.0 * sstep(10.0, -40.0, z)                    # forest rise to north
    h += 3.0 * sstep(0.0, 40.0, x) * sstep(0.0, -40.0, z)  # NE highland
    r = math.hypot(x, z)
    h += 6.0 * (1.0 - sstep(15.0, 45.0, r))             # temple plateau
    h += 0.3 * math.sin(x * 0.15) * math.cos(z * 0.13)
    h += 0.2 * math.sin(x * 0.05 + 1.7) * math.sin(z * 0.07)
    return h

# ---------------------------------------------------------------- materials
def make_material(name, color, roughness=0.9, emission=None, emission_strength=0.0):
    mat = bpy.data.materials.get(name)
    if mat is None:
        mat = bpy.data.materials.new(name)
        mat.use_nodes = True
        bsdf = mat.node_tree.nodes["Principled BSDF"]
        bsdf.inputs["Base Color"].default_value = (*color, 1.0)
        bsdf.inputs["Roughness"].default_value = roughness
        if emission is not None:
            bsdf.inputs["Emission Color"].default_value = (*emission, 1.0)
            bsdf.inputs["Emission Strength"].default_value = emission_strength
    return mat

MAT = {
    "sand":  make_material("Sand",  (0.78, 0.64, 0.40), 0.95),
    "grass": make_material("Grass", (0.12, 0.40, 0.10), 0.95),
    "rock":  make_material("Rock",  (0.38, 0.36, 0.34), 0.95),
    "stone": make_material("Stone", (0.46, 0.43, 0.38), 0.85),
    "wood":  make_material("Wood",  (0.38, 0.24, 0.12), 0.9),
    "trunk": make_material("Trunk", (0.36, 0.22, 0.11), 0.95),
    "leaf":  make_material("Leaf",  (0.07, 0.46, 0.09), 0.9,
                            emission=(0.02, 0.20, 0.02), emission_strength=0.7),
    "fern":  make_material("Fern",  (0.06, 0.44, 0.10), 0.9),
    "rune":  make_material("Rune",  (0.10, 0.55, 0.65), 0.4,
                            emission=(0.10, 0.80, 0.90), emission_strength=2.0),
    "gold":  make_material("Gold",  (0.75, 0.60, 0.25), 0.35),
}

def clear_scene():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    for coll in list(bpy.data.collections):
        if coll.name != "Collection":
            bpy.data.collections.remove(coll)

def box(name, size, loc, rot=(0, 0, 0), mat=None):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc, rotation=rot)
    o = bpy.context.active_object
    o.name = name
    o.scale = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if mat:
        o.data.materials.append(mat)
    return o

def cyl(name, r1, r2, depth, loc, rot=(0, 0, 0), verts=10, mat=None):
    bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r1, radius2=r2,
                                    depth=depth, location=loc, rotation=rot)
    o = bpy.context.active_object
    o.name = name
    if mat:
        o.data.materials.append(mat)
    return o

def tri_count(objs):
    return sum(len(o.data.polygons) for o in objs if o.type == "MESH")

def export_asset(name, objs):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    # Join into a single mesh: one draw call per material slot instead
    # of one per part (palm: 13 -> 3, fern: 9 -> 1). Keeps the scene
    # inside the GDD draw-call budget (<=150 PC / <=100 mobile).
    mesh_objs = [o for o in objs if o.type == "MESH"]
    if len(mesh_objs) > 1:
        bpy.ops.object.join()
        objs = [bpy.context.active_object]
    path = os.path.join(OUT, name + ".glb")
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB",
                              use_selection=True, export_apply=True)
    print("GLB %s tris=%d bytes=%d" % (name, tri_count(objs), os.path.getsize(path)))
    return tri_count(objs), objs

# ---------------------------------------------------------------- terrain
def build_terrain():
    bpy.ops.mesh.primitive_grid_add(x_subdivisions=70, y_subdivisions=70,
                                    size=140.0, location=(0, 0, 0))
    grid = bpy.context.active_object
    grid.name = "Terrain"
    # Grid already lies in Blender's local XY plane with +Z as height
    # (Blender is Z-up). The glTF exporter converts Z-up to Y-up itself,
    # so do NOT rotate the object: a -90deg X rotation here gets written
    # into the GLB node on top of the already-converted mesh data, which
    # made Godot render the terrain as a vertical wall (2026-12-11 bug:
    # blue ocean in front, white fogged wall behind, player walking on
    # invisible-but-correct collision). Displace local Z by height.
    for v in grid.data.vertices:
        v.co.z = terrain_height(v.co.x, -v.co.y)
    for p in grid.data.polygons:
        p.use_smooth = True
    grid.data.materials.append(MAT["sand"])
    grid.data.materials.append(MAT["grass"])
    grid.data.materials.append(MAT["rock"])
    for p in grid.data.polygons:
        h = p.center.z
        p.material_index = 0 if h < 1.0 else (1 if h < 5.5 else 2)
    return [grid]

# ---------------------------------------------------------------- props
def build_palm_tree():
    objs = []
    # Single tapered trunk: the old 3-segment trunk (offsets 0.15/0.35)
    # read as disjointed zigzag steps on the phone. One smooth trunk.
    objs.append(cyl("Trunk", 0.26, 0.13, 5.0, (0, 0, 2.5), verts=10, mat=MAT["trunk"]))
    # Green crown shaft where the fronds attach, hides the trunk/frond joint.
    objs.append(cyl("Crown", 0.15, 0.11, 0.8, (0, 0, 5.0), verts=8, mat=MAT["leaf"]))
    # 9 fronds, each in two segments so the blade curves down instead of
    # sticking out as one flat plank (the old flat boxes looked like a
    # windmill). Inner segment lifts out, outer segment droops down.
    import math as _math
    for i in range(9):
        yaw = i * (2 * _math.pi / 9) + 0.2
        length = 2.7 + 0.35 * ((i * 37) % 3) / 2.0
        cx, sy = _math.cos(yaw), _math.sin(yaw)
        inner = box("FrondIn%d" % i, (length * 0.55, 0.85, 0.07),
                    (cx * length * 0.28, sy * length * 0.28, 5.25),
                    rot=(0, 0, yaw), mat=MAT["leaf"])
        inner.rotation_euler = (-0.25 * sy, 0.25 * cx, yaw)
        objs.append(inner)
        outer = box("FrondOut%d" % i, (length * 0.6, 0.7, 0.06),
                    (cx * length * 0.78, sy * length * 0.78, 4.95),
                    rot=(0, 0, yaw), mat=MAT["leaf"])
        outer.rotation_euler = (0.55 * sy, -0.55 * cx, yaw)
        objs.append(outer)
    # coconuts, slightly bigger and lower so they read under the crown
    for dx, dy in [(0.3, 0.25), (0.55, -0.15), (0.2, -0.35)]:
        bpy.ops.mesh.primitive_uv_sphere_add(segments=8, ring_count=6, radius=0.18,
                                             location=(0.35 + dx, dy, 4.85))
        c = bpy.context.active_object
        c.name = "Coconut"
        c.data.materials.append(MAT["wood"])
        objs.append(c)
    return objs

def build_fern():
    objs = []
    for i in range(8):
        yaw = i * (2 * math.pi / 8)
        blade = box("Blade%d" % i, (1.3, 0.28, 0.04),
                    (0.45 * math.cos(yaw), 0.45 * math.sin(yaw), 0.35),
                    rot=(0, 0, yaw), mat=MAT["fern"])
        blade.rotation_euler = (-0.7 * math.sin(yaw), 0.7 * math.cos(yaw), yaw)
        objs.append(blade)
    objs.append(cyl("FernCore", 0.05, 0.22, 0.5, (0, 0, 0.25), verts=6, mat=MAT["fern"]))
    return objs

def build_rock():
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=1.0, location=(0, 0, 0.7))
    rock = bpy.context.active_object
    rock.name = "Rock"
    for v in rock.data.vertices:
        f = 1.0 + random.uniform(-0.25, 0.25)
        v.co.x *= f
        v.co.y *= f
        v.co.z = v.co.z * f + 0.7 * (1 - f) * 0.0
    rock.scale = (1.2, 0.9, 0.8)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    for p in rock.data.polygons:
        p.use_smooth = False
    rock.data.materials.append(MAT["rock"])
    return [rock]

def build_pillar():
    objs = []
    objs.append(box("PillarBase", (1.1, 1.1, 0.35), (0, 0, 0.18), mat=MAT["stone"]))
    objs.append(cyl("PillarShaft", 0.42, 0.38, 2.6, (0, 0, 1.65), verts=10, mat=MAT["stone"]))
    objs.append(box("PillarCap", (1.0, 1.0, 0.3), (0, 0, 3.05), mat=MAT["stone"]))
    return objs

def build_stone_wall():
    objs = []
    objs.append(box("WallBase", (4.0, 0.7, 1.0), (0, 0, 0.5), mat=MAT["stone"]))
    objs.append(box("WallMid", (3.8, 0.65, 0.9), (0.1, 0, 1.4), mat=MAT["stone"]))
    objs.append(box("WallTop", (3.6, 0.6, 0.7), (-0.1, 0, 2.2), mat=MAT["stone"]))
    for i, x in enumerate([-1.5, 0.0, 1.5]):
        objs.append(box("WallBlock%d" % i, (0.7, 0.6, 0.4), (x, 0, 2.75), mat=MAT["stone"]))
    return objs

def build_temple_gate():
    objs = []
    objs.append(box("GatePillarL", (0.9, 0.9, 4.2), (-3.0, 0, 2.1), mat=MAT["stone"]))
    objs.append(box("GatePillarR", (0.9, 0.9, 4.2), (3.0, 0, 2.1), mat=MAT["stone"]))
    objs.append(box("GateLintel", (7.4, 1.1, 0.9), (0, 0, 4.6), mat=MAT["stone"]))
    for i, z in enumerate([-1.2, 0.0, 1.2]):
        objs.append(box("GateStep%d" % i, (7.0, 2.6, 0.25), (0, z, 0.12), mat=MAT["stone"]))
    objs.append(box("GateGold", (0.5, 0.5, 0.5), (0, 0, 5.35), mat=MAT["gold"]))
    return objs

def build_rune_stone():
    objs = []
    objs.append(cyl("RunePedestal", 0.45, 0.55, 0.5, (0, 0, 0.25), verts=8, mat=MAT["stone"]))
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=0.5, location=(0, 0, 1.1))
    crystal = bpy.context.active_object
    crystal.name = "RuneCrystal"
    crystal.scale = (1.0, 1.0, 1.7)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    crystal.data.materials.append(MAT["rune"])
    objs.append(crystal)
    return objs

def build_shipwreck():
    objs = []
    for i, (x, y, yaw, tilt) in enumerate([
            (0, 0, 0.2, 0.08), (1.2, 0.5, 0.9, -0.12), (-1.0, 0.7, -0.5, 0.15),
            (0.4, -0.8, 1.4, 0.05), (-0.6, -0.4, 2.2, -0.1)]):
        objs.append(box("Plank%d" % i, (3.2, 0.55, 0.14), (x, y, 0.15 + i * 0.16),
                        rot=(tilt, 0, yaw), mat=MAT["wood"]))
    objs.append(cyl("Mast", 0.09, 0.13, 3.4, (0.8, 0.3, 1.7), rot=(0, 0.7, 0), verts=8, mat=MAT["wood"]))
    return objs

def build_stele():
    objs = []
    objs.append(box("SteleBase", (1.2, 0.8, 0.3), (0, 0, 0.15), mat=MAT["stone"]))
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0, 0, 1.3))
    slab = bpy.context.active_object
    slab.name = "SteleSlab"
    slab.scale = (1.0, 0.32, 2.2)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    # taper the top: scale upper verts inward
    for v in slab.data.vertices:
        if v.co.z > 0:
            v.co.x *= 0.82
    slab.data.materials.append(MAT["stone"])
    objs.append(slab)
    return objs

def build_altar():
    objs = []
    objs.append(box("AltarSlab", (2.4, 1.4, 0.3), (0, 0, 1.05), mat=MAT["stone"]))
    objs.append(box("AltarSupportL", (0.4, 1.2, 0.9), (-0.8, 0, 0.45), mat=MAT["stone"]))
    objs.append(box("AltarSupportR", (0.4, 1.2, 0.9), (0.8, 0, 0.45), mat=MAT["stone"]))
    objs.append(box("AltarGold", (0.3, 0.3, 0.15), (0, 0, 1.28), mat=MAT["gold"]))
    return objs

BUILDERS = [
    ("terrain", build_terrain),
    ("palm_tree", build_palm_tree),
    ("fern", build_fern),
    ("rock", build_rock),
    ("pillar", build_pillar),
    ("stone_wall", build_stone_wall),
    ("temple_gate", build_temple_gate),
    ("rune_stone", build_rune_stone),
    ("shipwreck_planks", build_shipwreck),
    ("stele", build_stele),
    ("altar_stone", build_altar),
]

def main():
    clear_scene()
    summary = {}
    total = 0
    for name, fn in BUILDERS:
        objs = fn()
        tris, objs = export_asset(name, objs)
        summary[name] = tris
        total += tris
        # remove built objects before next asset
        bpy.ops.object.select_all(action="DESELECT")
        for o in objs:
            o.select_set(True)
        bpy.ops.object.delete(use_global=False)
    print("TOTAL_TRIS=%d" % total)
    with open("/tmp/asset_summary.json", "w") as f:
        json.dump(summary, f, indent=1)

main()
