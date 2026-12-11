extends CanvasLayer
## Touch controls for mobile: a virtual joystick (bottom left)
## and a jump button (bottom right). Hidden on non-touch
## devices. The joystick applies a radial deadzone (0.2) and
## rescales past it, per the input-systems skill.
##
## Layout is user-movable: long-press (0.5 s) on the joystick
## or the jump button without moving your finger, then drag
## it to a new spot and release. The position is saved to
## user://touch_layout.cfg so it survives reloads.

signal jump_requested

const DEADZONE := 0.2
const STICK_RADIUS := 110.0
const LONG_PRESS_MS := 500
const MOVE_SLOP := 25.0
const LAYOUT_PATH := "user://touch_layout.cfg"


class StickControl extends Control:
	var move_vector := Vector2.ZERO
	var _drag_index := -1
	var _knob_offset := Vector2.ZERO
	var _pressed := false
	var _press_time := 0
	var _press_pos := Vector2.ZERO
	var _finger_pos := Vector2.ZERO
	var _move_mode := false
	var _grab_offset := Vector2.ZERO

	func _ready() -> void:
		custom_minimum_size = Vector2(260, 260)
		mouse_filter = Control.MOUSE_FILTER_STOP
		set_process(true)

	func _process(_delta: float) -> void:
		if _pressed and not _move_mode and _drag_index >= 0:
			if Time.get_ticks_msec() - _press_time >= LONG_PRESS_MS:
				if _finger_pos.distance_to(_press_pos) <= MOVE_SLOP:
					_move_mode = true
					_knob_offset = Vector2.ZERO
					move_vector = Vector2.ZERO
					queue_redraw()

	func _draw() -> void:
		var center := size * 0.5
		if _move_mode:
			draw_circle(center, 110.0, Color(1, 0.85, 0.2, 0.25))
			draw_arc(center, 110.0, 0, TAU, 48, Color(1, 0.85, 0.2, 0.9), 5.0)
			draw_arc(center, 96.0, 0, TAU, 48, Color(1, 0.85, 0.2, 0.5), 2.0)
		else:
			draw_circle(center, 110.0, Color(1, 1, 1, 0.12))
			draw_arc(center, 110.0, 0, TAU, 48, Color(1, 1, 1, 0.35), 3.0)
		draw_circle(center + _knob_offset, 48.0, Color(1, 1, 1, 0.30))

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventScreenTouch:
			var touch := event as InputEventScreenTouch
			if touch.pressed:
				_drag_index = touch.index
				_pressed = true
				_press_time = Time.get_ticks_msec()
				_press_pos = get_global_rect().position + event.position
				_finger_pos = _press_pos
				_grab_offset = _press_pos - get_global_rect().position
				_update_knob(touch.position)
			elif touch.index == _drag_index:
				if _move_mode:
					_move_mode = false
					_save_layout()
				_drag_index = -1
				_pressed = false
				_knob_offset = Vector2.ZERO
				move_vector = Vector2.ZERO
				queue_redraw()
		elif event is InputEventScreenDrag:
			var drag := event as InputEventScreenDrag
			if drag.index == _drag_index:
				_finger_pos = get_global_rect().position + drag.position
				if _move_mode:
					_drag_to(_finger_pos)
				else:
					_update_knob(drag.position)

	func _drag_to(finger: Vector2) -> void:
		var top_left := finger - _grab_offset
		var vp := get_viewport_rect().size
		var at := clampf(top_left.y / vp.y, 0.08, 0.85)
		anchor_top = at
		anchor_bottom = at
		position = Vector2(top_left.x - anchor_left * vp.x, 0)

	func _save_layout() -> void:
		var p := get_parent()
		if p and p.has_method("save_layout"):
			p.save_layout()

	func _update_knob(local_pos: Vector2) -> void:
		var center := size * 0.5
		var offset := local_pos - center
		if offset.length() > STICK_RADIUS:
			offset = offset.normalized() * STICK_RADIUS
		_knob_offset = offset
		var raw := offset / STICK_RADIUS
		var mag := raw.length()
		if mag <= DEADZONE:
			move_vector = Vector2.ZERO
		else:
			var scaled := minf((mag - DEADZONE) / (1.0 - DEADZONE), 1.0)
			move_vector = raw / mag * scaled
		queue_redraw()


class JumpButton extends Button:
	signal tapped

	var _pressed := false
	var _press_time := 0
	var _press_pos := Vector2.ZERO
	var _finger_pos := Vector2.ZERO
	var _move_mode := false
	var _grab_offset := Vector2.ZERO
	var _sb_normal: StyleBoxFlat
	var _sb_move: StyleBoxFlat

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		set_process(true)
		_sb_normal = StyleBoxFlat.new()
		_sb_normal.bg_color = Color(0.05, 0.45, 0.55, 0.78)
		_sb_normal.set_corner_radius_all(85)
		_sb_move = StyleBoxFlat.new()
		_sb_move.bg_color = Color(0.85, 0.6, 0.05, 0.85)
		_sb_move.set_corner_radius_all(85)
		add_theme_stylebox_override("normal", _sb_normal)
		add_theme_stylebox_override("hover", _sb_normal)
		add_theme_stylebox_override("focus", _sb_normal)
		var sb_pressed := _sb_normal.duplicate() as StyleBoxFlat
		sb_pressed.bg_color = Color(0.05, 0.6, 0.7, 0.9)
		add_theme_stylebox_override("pressed", sb_pressed)

	func _process(_delta: float) -> void:
		if _pressed and not _move_mode:
			if Time.get_ticks_msec() - _press_time >= LONG_PRESS_MS:
				if _finger_pos.distance_to(_press_pos) <= MOVE_SLOP:
					_move_mode = true
					add_theme_stylebox_override("normal", _sb_move)
					add_theme_stylebox_override("hover", _sb_move)

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventScreenTouch:
			var touch := event as InputEventScreenTouch
			if touch.pressed:
				_pressed = true
				_press_time = Time.get_ticks_msec()
				_press_pos = get_global_rect().position + event.position
				_finger_pos = _press_pos
				_grab_offset = _press_pos - get_global_rect().position
			else:
				if _pressed:
					if _move_mode:
						_move_mode = false
						add_theme_stylebox_override("normal", _sb_normal)
						add_theme_stylebox_override("hover", _sb_normal)
						_save_layout()
					else:
						tapped.emit()
					_pressed = false
		elif event is InputEventScreenDrag:
			var drag := event as InputEventScreenDrag
			_finger_pos = get_global_rect().position + drag.position
			if _move_mode:
				_drag_to(_finger_pos)

	func _drag_to(finger: Vector2) -> void:
		var top_left := finger - _grab_offset
		var vp := get_viewport_rect().size
		var at := clampf(top_left.y / vp.y, 0.08, 0.85)
		anchor_top = at
		anchor_bottom = at
		position = Vector2(top_left.x - anchor_left * vp.x, 0)

	func _save_layout() -> void:
		var p := get_parent()
		if p and p.has_method("save_layout"):
			p.save_layout()


var _joystick: StickControl
var _jump_button: JumpButton


func _ready() -> void:
	layer = 10
	visible = false
	_joystick = StickControl.new()
	_joystick.anchor_left = 0.0
	_joystick.anchor_top = 0.60
	_joystick.anchor_right = 0.0
	_joystick.anchor_bottom = 0.60
	_joystick.position = Vector2(24, 0)
	_joystick.size = Vector2(260, 260)
	add_child(_joystick)
	_jump_button = JumpButton.new()
	_jump_button.text = "跳"
	_jump_button.anchor_left = 1.0
	_jump_button.anchor_top = 0.60
	_jump_button.anchor_right = 1.0
	_jump_button.anchor_bottom = 0.60
	_jump_button.position = Vector2(-194, 0)
	_jump_button.size = Vector2(170, 170)
	_jump_button.add_theme_font_size_override("font_size", 64)
	_jump_button.add_theme_color_override("font_color", Color(1, 1, 1))
	_jump_button.add_theme_color_override("font_pressed_color", Color(1, 1, 1))
	_jump_button.tapped.connect(func() -> void: jump_requested.emit())
	add_child(_jump_button)
	_load_layout()


func get_move_vector() -> Vector2:
	if _joystick:
		return _joystick.move_vector
	return Vector2.ZERO


func save_layout() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("joystick", "anchor_top", _joystick.anchor_top)
	cfg.set_value("joystick", "position", _joystick.position)
	cfg.set_value("jump", "anchor_top", _jump_button.anchor_top)
	cfg.set_value("jump", "position", _jump_button.position)
	cfg.save(LAYOUT_PATH)


func _load_layout() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(LAYOUT_PATH) != OK:
		return
	_joystick.anchor_top = float(cfg.get_value("joystick", "anchor_top", 0.60))
	_joystick.anchor_bottom = _joystick.anchor_top
	_joystick.position = cfg.get_value("joystick", "position", Vector2(24, 0))
	_jump_button.anchor_top = float(cfg.get_value("jump", "anchor_top", 0.60))
	_jump_button.anchor_bottom = _jump_button.anchor_top
	_jump_button.position = cfg.get_value("jump", "position", Vector2(-194, 0))
