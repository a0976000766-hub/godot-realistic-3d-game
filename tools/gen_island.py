# gen_island.py — Phase 3: generate scenes/island.tscn from the shared
# terrain height function and a placement list. Run with python3.
# NOTE: terrain_height() must stay identical to build_assets.py.
import math

import os

PROJ = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))

def clamp(t, a, b):
    return max(a, min(b, t))

def sstep(a, b, t):
    x = clamp((t - a) / (b - a), 0.0, 1.0)
    return x * x * (3.0 - 2.0 * x)

def terrain_height(x, z):
    h = 0.5
    h += 3.0 * sstep(10.0, -40.0, z)
    h += 3.0 * sstep(0.0, 40.0, x) * sstep(0.0, -40.0, z)
    r = math.hypot(x, z)
    h += 6.0 * (1.0 - sstep(15.0, 45.0, r))
    h += 0.3 * math.sin(x * 0.15) * math.cos(z * 0.13)
    h += 0.2 * math.sin(x * 0.05 + 1.7) * math.sin(z * 0.07)
    return h

# (name, asset, x, z, rot_y, scale, collision)
# collision: None | ("box", sx, sy, sz, oy) | ("sphere", r, oy) | ("cyl", r, h, oy)
BEACH = [
    ("Shipwreck", "shipwreck_planks", -48, 48, 0.6, 1.2, ("box", 3.5, 1.0, 2.0, 0.5)),
    ("SteleBeach", "stele", -30, 52, -0.3, 1.0, ("box", 1.2, 2.4, 0.8, 1.2)),
    ("RuneStoneTide", "rune_stone", -18, 28, 0.0, 1.0, ("sphere", 0.7, 0.8)),
    ("Rock1", "rock", -62, 58, 0.4, 1.4, ("sphere", 1.2, 0.6)),
    ("Rock2", "rock", -55, 30, 1.2, 1.0, ("sphere", 0.9, 0.5)),
    ("Rock3", "rock", -25, 62, 2.0, 1.8, ("sphere", 1.5, 0.7)),
    ("Rock4", "rock", -12, 45, 0.8, 0.9, ("sphere", 0.8, 0.5)),
    ("PalmBeach1", "palm_tree", -55, 42, 0.5, 1.0, ("cyl", 0.35, 3.0, 1.5)),
    ("PalmBeach2", "palm_tree", -22, 58, 2.2, 1.1, ("cyl", 0.35, 3.0, 1.5)),
]

FOREST = [
    ("AltarStone", "altar_stone", -20, -30, 0.0, 1.0, ("box", 2.4, 1.2, 1.4, 0.6)),
    ("PillarAltarL", "pillar", -23, -32, 0.2, 1.0, ("cyl", 0.5, 3.2, 1.6)),
    ("PillarAltarR", "pillar", -17, -32, -0.2, 1.0, ("cyl", 0.5, 3.2, 1.6)),
    ("SteleForest", "stele", -35, -15, 0.4, 1.0, ("box", 1.2, 2.4, 0.8, 1.2)),
    ("RuneStoneLight", "rune_stone", -20, -30, 0.0, 1.0, ("sphere", 0.7, 0.8)),
]
PALMS = [(-45, -15), (-30, -25), (-50, -40), (-15, -35), (-5, -20), (-40, -50),
         (0, -45), (-55, -25), (-25, -55), (-10, -50), (5, -30), (-35, -35),
         (-48, -58), (-18, -58)]
for i, (x, z) in enumerate(PALMS, 1):
    FOREST.append(("PalmTree%d" % i, "palm_tree", x, z, (i * 0.7) % 6.28,
                   0.9 + (i % 4) * 0.1, ("cyl", 0.35, 3.0, 1.5)))
FERNS = [(-42, -20), (-28, -30), (-48, -35), (-12, -28), (-38, -48), (-8, -38),
         (-52, -50), (-22, -45), (-15, -55), (-33, -55), (-45, -55), (2, -38),
         (-58, -35), (-25, -18), (-40, -12), (-18, -45), (-5, -55), (-55, -58)]
for i, (x, z) in enumerate(FERNS, 1):
    FOREST.append(("Fern%d" % i, "fern", x, z, (i * 1.1) % 6.28,
                   0.8 + (i % 3) * 0.15, None))  # ferns: no collision (soft plants)

RUINS = [
    ("StoneWall1", "stone_wall", 26, -20, 0.5, 1.0, ("box", 4.0, 2.8, 0.8, 1.4)),
    ("StoneWall2", "stone_wall", 52, -48, -0.4, 1.0, ("box", 4.0, 2.8, 0.8, 1.4)),
    ("RuneStoneMechanism", "rune_stone", 40, -38, 0.0, 1.0, ("sphere", 0.7, 0.8)),
    ("Rock5", "rock", 20, -55, 0.9, 1.3, ("sphere", 1.1, 0.6)),
    ("Rock6", "rock", 55, -25, 1.7, 1.0, ("sphere", 0.9, 0.5)),
    ("Rock7", "rock", 60, -40, 0.3, 1.5, ("sphere", 1.3, 0.6)),
]
for i, (x, z) in enumerate([(28, -28), (36, -32), (44, -36), (30, -44), (38, -48), (46, -40)], 1):
    RUINS.append(("Pillar%d" % i, "pillar", x, z, (i * 0.5) % 6.28, 1.0,
                  ("cyl", 0.5, 3.2, 1.6)))

TEMPLE = [
    ("TempleGate", "temple_gate", 0, 14, 0.0, 1.0, ("box", 7.4, 4.6, 1.1, 2.3)),
    ("AltarTemple", "altar_stone", 0, 0, 0.0, 1.2, ("box", 2.9, 1.2, 1.7, 0.6)),
    ("RuneStoneTemple", "rune_stone", 0, 0, 0.0, 1.2, ("sphere", 0.8, 0.9)),
    ("PillarTempleL", "pillar", -6, 2, 0.3, 1.0, ("cyl", 0.5, 3.2, 1.6)),
    ("PillarTempleR", "pillar", 6, 2, -0.3, 1.0, ("cyl", 0.5, 3.2, 1.6)),
    ("SteleTemple", "stele", 4, 16, 0.2, 1.0, ("box", 1.2, 2.4, 0.8, 1.2)),
]

ASSETS = ["terrain", "palm_tree", "fern", "rock", "pillar", "stone_wall",
          "temple_gate", "rune_stone", "shipwreck_planks", "stele", "altar_stone"]

def t3(x, y, z):
    return "Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, %s, %s, %s)" % (
        _f(x), _f(y), _f(z))

def t3_rot_y(x, y, z, rot_y, scale):
    c, s = math.cos(rot_y), math.sin(rot_y)
    # rotation about Y, then uniform scale
    return ("Transform3D(%s, 0, %s, 0, %s, 0, %s, 0, %s, %s, %s, %s)" % (
        _f(c * scale), _f(-s * scale), _f(scale), _f(s * scale), _f(c * scale),
        _f(x), _f(y), _f(z)))

def _f(v):
    return "%.3f" % v


def cloud_instances():
    # Chunky stylised clouds (reference: low-poly island games):
    # each cloud is a cluster of flattened sphere puffs, drawn as one
    # MultiMesh (single draw call). Deterministic placement.
    import random
    rng = random.Random(20261212)
    puffs = []
    for i in range(11):
        ang = (i / 11.0) * math.tau + rng.uniform(-0.2, 0.2)
        radius = rng.uniform(58.0, 112.0)
        cx, cz = math.cos(ang) * radius, math.sin(ang) * radius
        cy = rng.uniform(40.0, 62.0)
        yaw = rng.uniform(0.0, math.tau)
        width = rng.uniform(19.0, 34.0)
        n = rng.randint(5, 7)
        for j in range(n):
            t = (j / max(1, n - 1)) - 0.5  # -0.5 .. 0.5 along cloud
            taper = 1.0 - abs(t) * 1.1
            sx = width * 0.30 * taper * rng.uniform(0.85, 1.15)
            sy = sx * rng.uniform(0.34, 0.45)
            sz = sx * rng.uniform(0.62, 0.8)
            ox = cx + math.cos(yaw) * t * width + rng.uniform(-1.5, 1.5)
            oz = cz - math.sin(yaw) * t * width + rng.uniform(-1.5, 1.5)
            oy = cy + rng.uniform(-1.2, 1.2) + taper * 1.6
            puffs.append((ox, oy, oz, yaw, sx, sy, sz))
    # Distant layer: bigger, flatter, higher clouds for sky depth.
    for i in range(7):
        ang = (i / 7.0) * math.tau + rng.uniform(-0.25, 0.25)
        radius = rng.uniform(128.0, 168.0)
        cx, cz = math.cos(ang) * radius, math.sin(ang) * radius
        cy = rng.uniform(56.0, 82.0)
        yaw = rng.uniform(0.0, math.tau)
        width = rng.uniform(42.0, 62.0)
        n = rng.randint(5, 7)
        for j in range(n):
            t = (j / max(1, n - 1)) - 0.5
            taper = 1.0 - abs(t) * 1.1
            sx = width * 0.30 * taper * rng.uniform(0.85, 1.15)
            sy = sx * rng.uniform(0.26, 0.36)
            sz = sx * rng.uniform(0.6, 0.8)
            ox = cx + math.cos(yaw) * t * width + rng.uniform(-2.0, 2.0)
            oz = cz - math.sin(yaw) * t * width + rng.uniform(-2.0, 2.0)
            oy = cy + rng.uniform(-1.5, 1.5) + taper * 2.2
            puffs.append((ox, oy, oz, yaw, sx, sy, sz))
    return puffs


def bush_instances():
    # Stylised blob bushes scattered on the grass zone: clusters of
    # flattened spheres, one MultiMesh draw call. Deterministic.
    import random
    rng = random.Random(20261213)
    puffs = []
    placed = 0
    tries = 0
    while placed < 42 and tries < 600:
        tries += 1
        x = rng.uniform(-62.0, 62.0)
        z = rng.uniform(-62.0, 62.0)
        h = terrain_height(x, z)
        if h < 2.0 or h > 6.2:
            continue
        if abs(terrain_height(x + 1.5, z) - h) > 1.1:
            continue
        if math.hypot(x + 40.0, z - 40.0) < 5.0:
            continue  # keep the spawn clearing open
        placed += 1
        for _ in range(rng.randint(3, 5)):
            ox = x + rng.uniform(-1.1, 1.1)
            oz = z + rng.uniform(-1.1, 1.1)
            sx = rng.uniform(0.55, 1.35)
            sy = sx * rng.uniform(0.42, 0.58)
            sz = sx * rng.uniform(0.7, 0.95)
            oy = terrain_height(ox, oz) + sy * 0.5
            puffs.append((ox, oy, oz, rng.uniform(0.0, math.tau), sx, sy, sz))
    return puffs

def cloud_buffer(puffs):
    # MultiMesh TRANSFORM_3D buffer: 12 floats per instance,
    # basis rows interleaved with origin components.
    vals = []
    for (x, y, z, yaw, sx, sy, sz) in puffs:
        c, s = math.cos(yaw), math.sin(yaw)
        vals += [c * sx, 0.0, -s * sz, x,
                 0.0, sy, 0.0, y,
                 s * sx, 0.0, c * sz, z]
    return ", ".join("%.3f" % v for v in vals)

def emit_prop(lines, zone, item, ext_id, shape_ids):
    name, asset, x, z, rot_y, scale, col = item
    y = terrain_height(x, z)
    if col is None:
        lines.append('[node name="%s" parent="%s" instance=ExtResource("%s")]' % (name, zone, ext_id[asset]))
        lines.append("transform = " + t3_rot_y(x, y, z, rot_y, scale))
        lines.append("")
    else:
        lines.append('[node name="%s" type="StaticBody3D" parent="%s"]' % (name, zone))
        lines.append("transform = " + t3_rot_y(x, y, z, rot_y, scale))
        lines.append("")
        lines.append('[node name="Mesh" parent="%s/%s" instance=ExtResource("%s")]' % (zone, name, ext_id[asset]))
        lines.append("")
        kind = col[0]
        if kind == "box":
            _, sx, sy, sz, oy = col
            shape_ids.append(("BoxShape3D", (sx, sy, sz)))
            sid = "BoxShape3D_%d" % (len(shape_ids) - 1)
            lines.append('[node name="Collision" type="CollisionShape3D" parent="%s/%s"]' % (zone, name))
            lines.append("transform = " + t3(0, oy, 0))
            lines.append("shape = SubResource(\"%s\")" % sid)
        elif kind == "sphere":
            _, r, oy = col
            shape_ids.append(("SphereShape3D", (r,)))
            sid = "SphereShape3D_%d" % (len(shape_ids) - 1)
            lines.append('[node name="Collision" type="CollisionShape3D" parent="%s/%s"]' % (zone, name))
            lines.append("transform = " + t3(0, oy, 0))
            lines.append("shape = SubResource(\"%s\")" % sid)
        elif kind == "cyl":
            _, r, h, oy = col
            shape_ids.append(("CylinderShape3D", (r, h)))
            sid = "CylinderShape3D_%d" % (len(shape_ids) - 1)
            lines.append('[node name="Collision" type="CollisionShape3D" parent="%s/%s"]' % (zone, name))
            lines.append("transform = " + t3(0, oy, 0))
            lines.append("shape = SubResource(\"%s\")" % sid)
        lines.append("")

def main():
    lines = []
    lines.append('[gd_scene load_steps=%d format=3 uid="uid://lostislandmap01"]' % 99)
    lines.append("")
    ext_id = {}
    for i, a in enumerate(ASSETS):
        ext_id[a] = "%d" % (i + 1)
        lines.append('[ext_resource type="PackedScene" path="res://assets/models/%s.glb" id="%s"]' % (a, ext_id[a]))
    lines.append('[ext_resource type="Script" path="res://scripts/island/terrain_collision.gd" id="terrain_col"]')
    lines.append('[ext_resource type="Script" path="res://scripts/island/island_materials.gd" id="island_mats"]')
    lines.append('[ext_resource type="Script" path="res://scripts/npc/npc_girl.gd" id="npc_girl"]')
    # Visual upgrade (Phase 5): terrain splat shader + animated water.
    # Textures are Poly Haven CC0, downloaded at build time by the
    # workflow (see assets/textures/PROVENANCE.md); they are NOT
    # committed to the repo because the GitHub App cannot push binaries.
    lines.append('[ext_resource type="Shader" path="res://shaders/terrain_splat.gdshader" id="shader_terrain"]')
    lines.append('[ext_resource type="Shader" path="res://shaders/water.gdshader" id="shader_water"]')
    for tex in ["coast_sand_01_diff_1k", "brown_mud_leaves_01_diff_1k", "aerial_rocks_02_diff_1k"]:
        lines.append('[ext_resource type="Texture2D" path="res://assets/textures/%s.jpg" id="tex_%s"]' % (tex, tex))
    lines.append("")
    # shape sub-resources (collected during emit; placeholder count fixed below)
    shape_ids = []
    body = []
    body.append('[node name="Island" type="Node3D"]')
    body.append("script = ExtResource(\"island_mats\")")
    body.append("")
    # Terrain with runtime concave collision
    body.append('[node name="Terrain" type="StaticBody3D" parent="."]')
    body.append("script = ExtResource(\"terrain_col\")")
    body.append("")
    body.append('[node name="TerrainMesh" parent="Terrain" instance=ExtResource("1")]')
    body.append("")
    # NOTE: the terrain GLB's root is a plain Node3D wrapper; the real
    # mesh is its child "Terrain" (MeshInstance3D, 3 surfaces). The
    # splat shader must be overridden on THAT child node — overrides
    # on the wrapper Node3D are silently ignored (found 2026-12-12
    # when the first splat render showed flat colours).
    body.append('[node name="Terrain" parent="Terrain/TerrainMesh"]')
    body.append("surface_material_override/0 = SubResource(\"ShaderMaterial_terrain\")")
    body.append("surface_material_override/1 = SubResource(\"ShaderMaterial_terrain\")")
    body.append("surface_material_override/2 = SubResource(\"ShaderMaterial_terrain\")")
    body.append("")
    # Ocean: animated water shader (plane subdivided so waves show)
    body.append('[node name="Ocean" type="MeshInstance3D" parent="."]')
    body.append("transform = " + t3(0, 0.15, 0))
    body.append("mesh = SubResource(\"PlaneMesh_ocean\")")
    body.append("surface_material_override/0 = SubResource(\"ShaderMaterial_water\")")
    body.append("")
    # Chunky stylised clouds: one MultiMesh, no collision, no shadows.
    body.append('[node name="Clouds" type="MultiMeshInstance3D" parent="."]')
    body.append("cast_shadow = 0")
    body.append("multimesh = SubResource(\"MultiMesh_clouds\")")
    body.append("")
    body.append('[node name="Bushes" type="MultiMeshInstance3D" parent="."]')
    body.append("multimesh = SubResource(\"MultiMesh_bushes\")")
    body.append("")
    # 小汐: wandering, talking NPC (model built in code).
    body.append('[node name="NpcGirl" type="Node3D" parent="."]')
    body.append("script = ExtResource(\"npc_girl\")")
    body.append("")
    # 秋颖: second wandering, talking NPC (same script, other style).
    body.append('[node name="NpcQiuying" type="Node3D" parent="."]')
    body.append("script = ExtResource(\"npc_girl\")")
    body.append('style = "qiuying"')
    body.append("")
    for zone, items in [("Beach", BEACH), ("Forest", FOREST), ("Ruins", RUINS), ("Temple", TEMPLE)]:
        body.append('[node name="%s" type="Node3D" parent="."]' % zone)
        body.append("")
        for item in items:
            emit_prop(body, zone, item, ext_id, shape_ids)
    # prepend shape sub-resources (count them first)
    sub = []
    sub.append('[sub_resource type="PlaneMesh" id="PlaneMesh_ocean"]')
    sub.append("size = Vector2(400, 400)")
    sub.append("subdivide_width = 48")
    sub.append("subdivide_depth = 48")
    sub.append("")
    sub.append('[sub_resource type="ShaderMaterial" id="ShaderMaterial_terrain"]')
    sub.append("shader = ExtResource(\"shader_terrain\")")
    sub.append("shader_parameter/albedo_sand = ExtResource(\"tex_coast_sand_01_diff_1k\")")
    sub.append("shader_parameter/albedo_grass = ExtResource(\"tex_brown_mud_leaves_01_diff_1k\")")
    sub.append("shader_parameter/albedo_rock = ExtResource(\"tex_aerial_rocks_02_diff_1k\")")
    sub.append("")
    sub.append('[sub_resource type="ShaderMaterial" id="ShaderMaterial_water"]')
    sub.append("shader = ExtResource(\"shader_water\")")
    sub.append("")
    puffs = cloud_instances()
    sub.append('[sub_resource type="StandardMaterial3D" id="StandardMaterial3D_cloud"]')
    sub.append("albedo_color = Color(0.96, 0.98, 1, 1)")
    sub.append("roughness = 1.0")
    sub.append("emission_enabled = true")
    sub.append("emission = Color(0.8, 0.87, 1, 1)")
    sub.append("emission_energy_multiplier = 0.5")
    sub.append("")
    sub.append('[sub_resource type="SphereMesh" id="SphereMesh_cloud"]')
    sub.append("material = SubResource(\"StandardMaterial3D_cloud\")")
    sub.append("radius = 1.0")
    sub.append("height = 2.0")
    sub.append("radial_segments = 10")
    sub.append("rings = 5")
    sub.append("")
    sub.append('[sub_resource type="MultiMesh" id="MultiMesh_clouds"]')
    sub.append("transform_format = 1")
    sub.append("instance_count = %d" % len(puffs))
    sub.append("mesh = SubResource(\"SphereMesh_cloud\")")
    sub.append("buffer = PackedFloat32Array(%s)" % cloud_buffer(puffs))
    sub.append("")
    bushes = bush_instances()
    sub.append('[sub_resource type="StandardMaterial3D" id="StandardMaterial3D_bush"]')
    sub.append("albedo_color = Color(0.08, 0.42, 0.1, 1)")
    sub.append("roughness = 0.95")
    sub.append("emission_enabled = true")
    sub.append("emission = Color(0.02, 0.16, 0.02, 1)")
    sub.append("emission_energy_multiplier = 0.6")
    sub.append("")
    sub.append('[sub_resource type="SphereMesh" id="SphereMesh_bush"]')
    sub.append("material = SubResource(\"StandardMaterial3D_bush\")")
    sub.append("radius = 1.0")
    sub.append("height = 2.0")
    sub.append("radial_segments = 9")
    sub.append("rings = 5")
    sub.append("")
    sub.append('[sub_resource type="MultiMesh" id="MultiMesh_bushes"]')
    sub.append("transform_format = 1")
    sub.append("instance_count = %d" % len(bushes))
    sub.append("mesh = SubResource(\"SphereMesh_bush\")")
    sub.append("buffer = PackedFloat32Array(%s)" % cloud_buffer(bushes))
    sub.append("")
    seen = {}
    for kind, dims in shape_ids:
        key = (kind, dims)
        if key in seen:
            continue
        seen[key] = "%s_%d" % (kind, len(seen))
    # rebuild shape ids consistently: second pass mapping
    # (emit used sequential ids; dedupe by rewriting: simplest is to keep
    # sequential ids as emitted and just emit one sub-resource per entry)
    for i, (kind, dims) in enumerate(shape_ids):
        sid = "%s_%d" % (kind, i)
        sub.append('[sub_resource type="%s" id="%s"]' % (kind, sid))
        if kind == "BoxShape3D":
            sub.append("size = Vector3(%s, %s, %s)" % tuple(_f(d) for d in dims))
        elif kind == "SphereShape3D":
            sub.append("radius = %s" % _f(dims[0]))
        elif kind == "CylinderShape3D":
            sub.append("radius = %s" % _f(dims[0]))
            sub.append("height = %s" % _f(dims[1]))
        sub.append("")
    total_load = 2 + len(ASSETS) + 1 + len(sub)  # not exact; fix header below
    text = "\n".join(lines + sub + body)
    # fix load_steps: count ext_resource + sub_resource blocks
    n_ext = text.count("[ext_resource")
    n_sub = text.count("[sub_resource")
    text = text.replace('[gd_scene load_steps=99', '[gd_scene load_steps=%d' % (n_ext + n_sub + 1), 1)
    with open(PROJ + "/scenes/island.tscn", "w") as f:
        f.write(text)
    n_props = len(BEACH) + len(FOREST) + len(RUINS) + len(TEMPLE)
    print("island.tscn written: %d props, %d collision shapes, %d bytes" % (
        n_props, len(shape_ids), len(text)))
    print("spawn height at (-40,40) = %.2f, temple (0,0) = %.2f, ruins (40,-38) = %.2f" % (
        terrain_height(-40, 40), terrain_height(0, 0), terrain_height(40, -38)))

main()
