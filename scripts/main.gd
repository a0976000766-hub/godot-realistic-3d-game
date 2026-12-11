extends Node3D
## Minimal entry point for godot-realistic-3d-game.
## Prints a startup message and rotates the test cube so the
## headless run can prove the scene actually loads and runs.

@onready var cube: MeshInstance3D = $Cube

func _ready() -> void:
	print("hello from godot-realistic-3d-game")

func _process(delta: float) -> void:
	if cube:
		cube.rotate_y(delta * 0.5)
