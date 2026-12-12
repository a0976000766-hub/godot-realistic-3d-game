extends Node3D
## Applies textured triplanar materials to stone/rock/wood props at
## runtime, matched by the GLB material name (Stone, Rock, Trunk,
## Wood). Leaf/Fern/Rune/Gold keep their flat saturated colours.
##
## Why in code: surface_material_override on children of instanced
## GLB scenes is lost in the exported web build (verified 2026-12-12
## with the terrain). Applying overrides here guarantees them in
## every build. Triplanar projection needs no UVs.

const TRIPLANAR := preload("res://shaders/triplanar.gdshader")
const TEX_STONE := preload("res://assets/textures/sandstone_blocks_05_diff_1k.jpg")
const TEX_ROCK := preload("res://assets/textures/aerial_rocks_02_diff_1k.jpg")
const TEX_BARK := preload("res://assets/textures/bark_brown_02_diff_1k.jpg")

var _applied := false


func _enter_tree() -> void:
	if _applied:
		return
	_applied = true
	var mats := {
		"Stone": _make(TEX_STONE, 0.45, Color(1.02, 0.98, 0.9)),
		"Rock": _make(TEX_ROCK, 0.5, Color(0.95, 0.95, 1.0)),
		"Trunk": _make(TEX_BARK, 0.7, Color(1.0, 0.95, 0.88)),
		"Wood": _make(TEX_BARK, 0.7, Color(1.05, 0.98, 0.9)),
	}
	_walk(self, mats)


func _make(tex: Texture2D, scale: float, tint: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = TRIPLANAR
	m.set_shader_parameter("albedo_tex", tex)
	m.set_shader_parameter("tex_scale", scale)
	m.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b))
	return m


func _walk(node: Node, mats: Dictionary) -> void:
	for child in node.get_children():
		if child.name == "Terrain":
			continue # terrain splat is applied by terrain_collision.gd
		if child is MeshInstance3D and child.mesh != null:
			var mi := child as MeshInstance3D
			for s in range(mi.mesh.get_surface_count()):
				var orig: Material = mi.mesh.surface_get_material(s)
				if orig != null and mats.has(orig.resource_name):
					mi.set_surface_override_material(s, mats[orig.resource_name])
		_walk(child, mats)
