extends SceneTree
## Phase 2 headless test: player scene structure, GDD numbers,
## InputMap actions, and gravity in one physics step. Run with:
## godot --headless --script res://tests/test_player.gd

func _fail(msg: String) -> void:
	printerr("FAIL: ", msg)
	quit(1)


func _init() -> void:
	var scene: PackedScene = load("res://scenes/player.tscn")
	if scene == null:
		_fail("could not load res://scenes/player.tscn")
		return
	var player: CharacterBody3D = scene.instantiate()
	if player == null:
		_fail("could not instantiate player scene")
		return
	root.add_child(player)

	var camera: Camera3D = player.get_node_or_null("Camera3D")
	if camera == null:
		_fail("Player Camera3D missing")
		return
	if not is_equal_approx(camera.position.y, 1.65):
		_fail("camera height is %s, expected 1.65" % camera.position.y)
		return
	var shape_node: CollisionShape3D = player.get_node_or_null("CollisionShape3D")
	if shape_node == null or not (shape_node.shape is CapsuleShape3D):
		_fail("player collision is not a capsule")
		return
	var capsule := shape_node.shape as CapsuleShape3D
	if not is_equal_approx(capsule.radius, 0.4) or not is_equal_approx(capsule.height, 1.8):
		_fail("capsule is %sx%s, expected 0.4x1.8" % [capsule.radius, capsule.height])
		return
	if player.get_node_or_null("TouchControls") == null:
		_fail("TouchControls missing")
		return

	if not is_equal_approx(player.WALK_SPEED, 4.0):
		_fail("WALK_SPEED is %s, expected 4.0" % player.WALK_SPEED)
		return
	if not is_equal_approx(player.RUN_SPEED, 7.0):
		_fail("RUN_SPEED is %s, expected 7.0" % player.RUN_SPEED)
		return
	if not is_equal_approx(player.JUMP_VELOCITY, 5.0):
		_fail("JUMP_VELOCITY is %s, expected 5.0" % player.JUMP_VELOCITY)
		return

	for action in ["move_forward", "move_back", "move_left", "move_right", "jump", "run"]:
		if not InputMap.has_action(action):
			_fail("InputMap action missing: %s" % action)
			return
		if InputMap.action_get_events(action).is_empty():
			_fail("InputMap action has no events: %s" % action)
			return

	var before_y := player.velocity.y
	player._physics_process(0.016)
	if not player.velocity.y < before_y:
		_fail("gravity did not reduce vertical velocity in one physics step")
		return

	print("PASS: player scene, GDD numbers, InputMap actions, gravity")
	quit(0)
