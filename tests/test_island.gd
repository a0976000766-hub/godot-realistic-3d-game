extends SceneTree
## Phase 3 headless test: island structure, GLB imports, terrain
## collision, and a real walk test (player runs from the beach
## toward the temple and must stay on the terrain).
## NOTE: all checks run from the first physics frame, not _init:
## nodes added in SceneTree._init() only enter the tree (and run
## _enter_tree/_ready) once the tree starts iterating.
## Run with: godot --headless --script res://tests/test_island.gd

var _player: CharacterBody3D
var _spawn := Vector3.ZERO
var _frames := 0
var _checked := false

func _fail(msg: String) -> void:
	printerr("FAIL: ", msg)
	quit(1)


func _collect_meshes(node: Node, out: Array) -> void:
	if node is MeshInstance3D:
		out.append(node)
	for child in node.get_children():
		_collect_meshes(child, out)


func _check_glb(path: String, label: String) -> bool:
	var packed: PackedScene = load(path)
	if packed == null:
		_fail("could not load " + path)
		return false
	var inst: Node = packed.instantiate()
	if inst == null:
		_fail("could not instantiate " + path)
		return false
	var meshes: Array = []
	_collect_meshes(inst, meshes)
	if meshes.is_empty():
		_fail(label + " has no MeshInstance3D: " + path)
		return false
	var tris := 0
	for mesh_inst in meshes:
		var mesh := (mesh_inst as MeshInstance3D).mesh
		if mesh == null:
			continue
		for s in range(mesh.get_surface_count()):
			var arrays := mesh.surface_get_arrays(s)
			var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			tris += idx.size() / 3 if not idx.is_empty() else arrays[Mesh.ARRAY_VERTEX].size() / 3
	if tris <= 0:
		_fail(label + " has no triangles: " + path)
		return false
	print("  GLB OK: %s meshes=%d tris=%d" % [label, meshes.size(), tris])
	inst.queue_free()
	return true


func _init() -> void:
	var main_scene: PackedScene = load("res://scenes/main.tscn")
	if main_scene == null:
		_fail("could not load res://scenes/main.tscn")
		return
	var main_inst: Node = main_scene.instantiate()
	if main_inst == null:
		_fail("could not instantiate main scene")
		return
	root.add_child(main_inst)
	physics_frame.connect(_on_physics_frame)


func _structure_checks() -> bool:
	var main_inst: Node = root.get_children()[root.get_child_count() - 1]
	var island: Node = main_inst.get_node_or_null("Island")
	if island == null:
		_fail("Island node missing in main scene")
		return false
	for path in ["Beach/Shipwreck", "Beach/SteleBeach", "Beach/RuneStoneTide",
			"Forest/AltarStone", "Forest/PalmTree1", "Forest/Fern1",
			"Ruins/Pillar1", "Ruins/StoneWall1", "Ruins/RuneStoneMechanism",
			"Temple/TempleGate", "Temple/RuneStoneTemple"]:
		if island.get_node_or_null(path) == null:
			_fail("island node missing: " + path)
			return false
	var terrain: Node = island.get_node_or_null("Terrain")
	if terrain == null:
		_fail("Terrain node missing")
		return false
	var col: CollisionShape3D = terrain.get_node_or_null("CollisionShape3D")
	if col == null or not (col.shape is ConcavePolygonShape3D):
		_fail("terrain has no ConcavePolygonShape3D collision")
		return false
	var faces := (col.shape as ConcavePolygonShape3D).get_faces()
	if faces.is_empty():
		_fail("terrain collision shape has no faces")
		return false
	print("  terrain collision faces=%d" % faces.size())
	if island.get_node_or_null("Ocean") == null:
		_fail("Ocean node missing")
		return false
	for path in ["res://assets/models/palm_tree.glb", "res://assets/models/rock.glb",
			"res://assets/models/pillar.glb", "res://assets/models/terrain.glb"]:
		if not _check_glb(path, path.get_file().get_basename()):
			return false
	_player = main_inst.get_node_or_null("Player") as CharacterBody3D
	if _player == null:
		_fail("Player node missing in main scene")
		return false
	_spawn = _player.global_position
	print("  walk test: spawn at ", _spawn, " heading for the temple")
	return true


func _on_physics_frame() -> void:
	_frames += 1
	if not _checked:
		_checked = true
		if not _structure_checks():
			return
	if _frames == 3:
		Input.action_press("move_forward")
		Input.action_press("run")
	if _frames < 303:
		return
	Input.action_release("move_forward")
	Input.action_release("run")
	var pos := _player.global_position
	var moved := Vector2(pos.x - _spawn.x, pos.z - _spawn.z).length()
	var dist_start := Vector2(_spawn.x, _spawn.z).length()
	var dist_end := Vector2(pos.x, pos.z).length()
	print("  walk test: after 300 physics frames player at ", pos, " moved %.1f m" % moved)
	if moved < 15.0:
		_fail("player only moved %.1f m in 5s, expected > 15 m" % moved)
		return
	if dist_end > dist_start - 10.0:
		_fail("player did not move toward the temple: dist %.1f -> %.1f" % [dist_start, dist_end])
		return
	if pos.y < -1.0 or pos.y > 15.0:
		_fail("player y=%.2f out of range, likely fell through terrain" % pos.y)
		return
	print("PASS: island structure, GLB imports, terrain collision, walk test")
	quit(0)
