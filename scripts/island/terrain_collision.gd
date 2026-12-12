extends StaticBody3D
## Builds a concave (trimesh) collision shape from the first
## MeshInstance3D found under this node at runtime, so the
## Blender-generated terrain GLB gets walkable collision without
## a hand-authored shape resource. The terrain mesh instance is
## placed at identity transform, so mesh-local == body space.

const TERRAIN_SHADER := preload("res://shaders/terrain_splat.gdshader")
const TEX_SAND := preload("res://assets/textures/coast_sand_01_diff_1k.jpg")
const TEX_GRASS := preload("res://assets/textures/brown_mud_leaves_01_diff_1k.jpg")
const TEX_ROCK := preload("res://assets/textures/aerial_rocks_02_diff_1k.jpg")

var _collision_built := false

# NOTE: _enter_tree (not _ready) is used on purpose: the shape is
# built synchronously when the node enters the tree, so headless
# tests that instantiate the scene in SceneTree._init() can see
# the collision immediately.
func _enter_tree() -> void:
	if _collision_built:
		return
	_collision_built = true
	var mesh_instance := _find_mesh(self)
	if mesh_instance == null:
		push_error("terrain_collision: no MeshInstance3D found under Terrain")
		return
	_apply_terrain_material(mesh_instance)
	var mesh := mesh_instance.mesh
	if mesh == null:
		push_error("terrain_collision: terrain MeshInstance3D has no mesh")
		return
	var faces := PackedVector3Array()
	for s in range(mesh.get_surface_count()):
		var arrays := mesh.surface_get_arrays(s)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		if idx.is_empty():
			faces.append_array(verts)
		else:
			for i in range(0, idx.size() - 2, 3):
				faces.append(verts[idx[i]])
				faces.append(verts[idx[i + 1]])
				faces.append(verts[idx[i + 2]])
	if faces.is_empty():
		push_error("terrain_collision: terrain mesh has no faces")
		return
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	var col := CollisionShape3D.new()
	col.name = "CollisionShape3D"
	col.shape = shape
	add_child(col)


func _apply_terrain_material(mesh_instance: MeshInstance3D) -> void:
	# The splat material is applied in code, not only in the scene:
	# surface_material_override set on a child of the instanced
	# terrain GLB works when running the project, but is LOST in the
	# exported web build (verified 2026-12-12 by probing the deployed
	# PCK: the override was null and the terrain rendered with flat
	# GLB material colours, no texture grain). Applying it here
	# guarantees it in every build.
	var mat := ShaderMaterial.new()
	mat.shader = TERRAIN_SHADER
	mat.set_shader_parameter("albedo_sand", TEX_SAND)
	mat.set_shader_parameter("albedo_grass", TEX_GRASS)
	mat.set_shader_parameter("albedo_rock", TEX_ROCK)
	for s in range(mesh_instance.mesh.get_surface_count()):
		mesh_instance.set_surface_override_material(s, mat)


func _find_mesh(node: Node) -> MeshInstance3D:
	if node is MeshInstance3D:
		return node
	for child in node.get_children():
		var found := _find_mesh(child)
		if found != null:
			return found
	return null
