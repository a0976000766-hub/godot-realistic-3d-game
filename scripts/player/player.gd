extends CharacterBody3D
## Player controller for 失落島嶼：遺忘的文明 (Phase 2).
## First-person CharacterBody3D: WASD + mouse on PC, virtual
## joystick + touch drag on mobile. All gameplay input goes
## through named InputMap actions (see project.godot), never
## raw key reads, per the input-systems skill.

const WALK_SPEED := 4.0
const RUN_SPEED := 7.0
const JUMP_VELOCITY := 5.0
const MOUSE_SENSITIVITY := 0.0022
const TOUCH_SENSITIVITY := 0.0035
const PITCH_LIMIT := deg_to_rad(89.0)
const JUMP_BUFFER_WINDOW := 0.15

var pitch := 0.0
var _jump_buffered_at := -1.0
var _time := 0.0

@onready var camera: Camera3D = $Camera3D
@onready var touch_controls = $TouchControls


func _ready() -> void:
	if touch_controls and DisplayServer.is_touchscreen_available():
		touch_controls.visible = true
		touch_controls.jump_requested.connect(_on_jump_requested)
	else:
		if touch_controls:
			touch_controls.visible = false
	print("player ready: walk=", WALK_SPEED, " run=", RUN_SPEED)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventMouseMotion:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			var mm := event as InputEventMouseMotion
			rotate_y(-mm.relative.x * MOUSE_SENSITIVITY)
			pitch = clampf(pitch - mm.relative.y * MOUSE_SENSITIVITY,
					-PITCH_LIMIT, PITCH_LIMIT)
			camera.rotation.x = pitch
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		# Right half of the screen is the look area; the left half
		# belongs to the virtual joystick, which consumes its own drags.
		if drag.position.x > get_viewport().get_visible_rect().size.x * 0.5:
			rotate_y(-drag.relative.x * TOUCH_SENSITIVITY)
			pitch = clampf(pitch - drag.relative.y * TOUCH_SENSITIVITY,
					-PITCH_LIMIT, PITCH_LIMIT)
			camera.rotation.x = pitch
	elif event is InputEventKey:
		var k := event as InputEventKey
		if k.keycode == KEY_ESCAPE and k.pressed:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _physics_process(delta: float) -> void:
	_time += delta
	if not is_on_floor():
		velocity.y -= ProjectSettings.get_setting(
				"physics/3d/default_gravity") as float * delta

	if Input.is_action_just_pressed("jump"):
		_jump_buffered_at = _time
	if _jump_buffered_at >= 0.0 and _time - _jump_buffered_at <= JUMP_BUFFER_WINDOW:
		if is_on_floor():
			velocity.y = JUMP_VELOCITY
			_jump_buffered_at = -1.0

	var input_dir := Input.get_vector("move_left", "move_right",
			"move_forward", "move_back")
	if touch_controls and touch_controls.visible:
		var stick: Vector2 = touch_controls.get_move_vector()
		if stick.length() > input_dir.length():
			input_dir = stick
	var running := Input.is_action_pressed("run") or input_dir.length() > 0.95
	var speed := RUN_SPEED if running else WALK_SPEED
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y))
	direction.y = 0.0
	direction = direction.normalized() if direction.length() > 0.0 else direction
	if direction.length() > 0.0:
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
	else:
		velocity.x = move_toward(velocity.x, 0.0, speed)
		velocity.z = move_toward(velocity.z, 0.0, speed)
	move_and_slide()


func _on_jump_requested() -> void:
	_jump_buffered_at = _time
