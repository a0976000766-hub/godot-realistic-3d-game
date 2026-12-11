extends SceneTree
## Minimal headless smoke test: load the main scene and check
## the expected nodes exist. Run with:
## godot --headless --script res://tests/test_main.gd

func _init() -> void:
	var scene: PackedScene = load("res://scenes/main.tscn")
	if scene == null:
		printerr("FAIL: could not load res://scenes/main.tscn")
		quit(1)
		return
	var instance: Node = scene.instantiate()
	if instance == null:
		printerr("FAIL: could not instantiate main scene")
		quit(1)
		return
	var cube: Node = instance.get_node_or_null("Cube")
	var camera: Node = instance.get_node_or_null("Camera3D")
	if cube == null or camera == null:
		printerr("FAIL: Cube or Camera3D missing")
		quit(1)
		return
	print("PASS: main scene loads, Cube and Camera3D present")
	quit(0)
