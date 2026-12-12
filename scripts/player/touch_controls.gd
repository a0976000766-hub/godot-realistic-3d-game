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
signal interact_requested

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
	# Finger and control positions (canvas coordinates) at press time.
	# Dragging moves the control by the finger DELTA from this point,
	# so no viewport-size division is involved: on the phone web build
	# get_viewport_rect().size does not match the expanded canvas, and
	# dividing by it teleported the joystick to the top and the jump
	# button off-screen.
	var _press_finger_pos := Vector2.ZERO
	var _press_top_left := Vector2.ZERO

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
			# Repositioning: red base, bright yellow rings, red knob.
			draw_circle(center, 110.0, Color(0.9, 0.15, 0.1, 0.35))
			draw_arc(center, 110.0, 0, TAU, 48, Color(1, 0.85, 0.1, 0.95), 6.0)
			draw_arc(center, 96.0, 0, TAU, 48, Color(1, 0.85, 0.1, 0.6), 3.0)
			draw_circle(center + _knob_offset, 48.0, Color(0.9, 0.15, 0.1, 0.9))
		else:
			# Normal: yellow base/knob with a red ring, readable on pale ground.
			draw_circle(center, 110.0, Color(1, 0.8, 0.1, 0.22))
			draw_arc(center, 110.0, 0, TAU, 48, Color(0.9, 0.15, 0.1, 0.95), 6.0)
			draw_arc(center, 96.0, 0, TAU, 48, Color(0.9, 0.15, 0.1, 0.5), 3.0)
			draw_circle(center + _knob_offset, 48.0, Color(1, 0.8, 0.1, 0.9))
			draw_arc(center + _knob_offset, 48.0, 0, TAU, 48, Color(0.9, 0.15, 0.1, 0.95), 4.0)

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventScreenTouch:
			var touch := event as InputEventScreenTouch
			if touch.pressed:
				_drag_index = touch.index
				_pressed = true
				_press_time = Time.get_ticks_msec()
				_press_pos = get_global_rect().position + event.position
				_finger_pos = _press_pos
				_press_finger_pos = _press_pos
				_press_top_left = get_global_rect().position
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
		var top_left := _press_top_left + (finger - _press_finger_pos)
		top_left = _clamp_to_canvas(top_left)
		anchor_left = 0.0
		anchor_top = 0.0
		anchor_right = 0.0
		anchor_bottom = 0.0
		position = top_left

	func _clamp_to_canvas(top_left: Vector2) -> Vector2:
		var vp := get_viewport().get_visible_rect().size
		if vp.x > size.x and vp.y > size.y:
			top_left.x = clampf(top_left.x, 0.0, vp.x - size.x)
			top_left.y = clampf(top_left.y, 0.0, vp.y - size.y)
		return top_left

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

	var accent_color := Color(0.05, 0.45, 0.55, 0.78)
	var accent_pressed_color := Color(0.05, 0.6, 0.7, 0.9)
	var _pressed := false
	var _press_time := 0
	var _press_pos := Vector2.ZERO
	var _finger_pos := Vector2.ZERO
	var _move_mode := false
	# Same delta-based dragging as StickControl (see its comment):
	# never divide by get_viewport_rect().size, it is wrong on the
	# phone web build and used to teleport the button off-screen.
	var _press_finger_pos := Vector2.ZERO
	var _press_top_left := Vector2.ZERO
	var _sb_normal: StyleBoxFlat
	var _sb_move: StyleBoxFlat

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		set_process(true)
		_sb_normal = StyleBoxFlat.new()
		_sb_normal.bg_color = accent_color
		_sb_normal.set_corner_radius_all(85)
		_sb_move = StyleBoxFlat.new()
		_sb_move.bg_color = Color(0.85, 0.6, 0.05, 0.85)
		_sb_move.set_corner_radius_all(85)
		add_theme_stylebox_override("normal", _sb_normal)
		add_theme_stylebox_override("hover", _sb_normal)
		add_theme_stylebox_override("focus", _sb_normal)
		var sb_pressed := _sb_normal.duplicate() as StyleBoxFlat
		sb_pressed.bg_color = accent_pressed_color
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
				_press_finger_pos = _press_pos
				_press_top_left = get_global_rect().position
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
		var top_left := _press_top_left + (finger - _press_finger_pos)
		top_left = _clamp_to_canvas(top_left)
		anchor_left = 0.0
		anchor_top = 0.0
		anchor_right = 0.0
		anchor_bottom = 0.0
		position = top_left

	func _clamp_to_canvas(top_left: Vector2) -> Vector2:
		var vp := get_viewport().get_visible_rect().size
		if vp.x > size.x and vp.y > size.y:
			top_left.x = clampf(top_left.x, 0.0, vp.x - size.x)
			top_left.y = clampf(top_left.y, 0.0, vp.y - size.y)
		return top_left

	func _save_layout() -> void:
		var p := get_parent()
		if p and p.has_method("save_layout"):
			p.save_layout()


var _joystick: StickControl
var _jump_button: JumpButton
var _interact_button: JumpButton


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
	# Interact button (4a): left of the jump button, same movable
	# JumpButton behaviour (long-press 0.5 s to drag, layout saved).
	# Hidden until something is in range; main.gd toggles it.
	_interact_button = JumpButton.new()
	_interact_button.text = "互動"
	_interact_button.accent_color = Color(0.72, 0.55, 0.12, 0.85)
	_interact_button.accent_pressed_color = Color(0.85, 0.68, 0.25, 0.95)
	_interact_button.anchor_left = 1.0
	_interact_button.anchor_top = 0.60
	_interact_button.anchor_right = 1.0
	_interact_button.anchor_bottom = 0.60
	_interact_button.position = Vector2(-350, 0)
	_interact_button.size = Vector2(140, 140)
	_interact_button.add_theme_font_size_override("font_size", 40)
	_interact_button.add_theme_color_override("font_color", Color(1, 1, 1))
	_interact_button.add_theme_color_override("font_pressed_color", Color(1, 1, 1))
	_interact_button.tapped.connect(func() -> void: interact_requested.emit())
	_interact_button.visible = false
	add_child(_interact_button)
	_load_layout()


func set_interact_visible(v: bool) -> void:
	if _interact_button:
		_interact_button.visible = v


func get_move_vector() -> Vector2:
	if _joystick:
		return _joystick.move_vector
	return Vector2.ZERO


func save_layout() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("joystick", "anchor_left", _joystick.anchor_left)
	cfg.set_value("joystick", "anchor_top", _joystick.anchor_top)
	cfg.set_value("joystick", "position", _joystick.position)
	cfg.set_value("jump", "anchor_left", _jump_button.anchor_left)
	cfg.set_value("jump", "anchor_top", _jump_button.anchor_top)
	cfg.set_value("jump", "position", _jump_button.position)
	cfg.set_value("interact", "anchor_left", _interact_button.anchor_left)
	cfg.set_value("interact", "anchor_top", _interact_button.anchor_top)
	cfg.set_value("interact", "position", _interact_button.position)
	cfg.save(LAYOUT_PATH)


func _load_layout() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(LAYOUT_PATH) != OK:
		return
	# The first movable-controls build saved broken positions
	# (joystick at the top, jump button off-screen) into the
	# browser's storage. Loading them back re-applies the bug,
	# so any saved position whose centre is outside the visible
	# rect is discarded and that control falls back to default.
	var j_al := float(cfg.get_value("joystick", "anchor_left", 0.0))
	var j_at := float(cfg.get_value("joystick", "anchor_top", 0.60))
	var j_pos: Vector2 = cfg.get_value("joystick", "position", Vector2(24, 0))
	if _saved_rect_ok(j_al, j_at, j_pos, _joystick.size):
		_joystick.anchor_left = j_al
		_joystick.anchor_right = j_al
		_joystick.anchor_top = j_at
		_joystick.anchor_bottom = j_at
		_joystick.position = j_pos
		_joystick.position = _joystick._clamp_to_canvas(_joystick.position)
	var b_al := float(cfg.get_value("jump", "anchor_left", 1.0))
	var b_at := float(cfg.get_value("jump", "anchor_top", 0.60))
	var b_pos: Vector2 = cfg.get_value("jump", "position", Vector2(-194, 0))
	if _saved_rect_ok(b_al, b_at, b_pos, _jump_button.size):
		_jump_button.anchor_left = b_al
		_jump_button.anchor_right = b_al
		_jump_button.anchor_top = b_at
		_jump_button.anchor_bottom = b_at
		_jump_button.position = b_pos
		_jump_button.position = _jump_button._clamp_to_canvas(_jump_button.position)
	var i_al := float(cfg.get_value("interact", "anchor_left", 1.0))
	var i_at := float(cfg.get_value("interact", "anchor_top", 0.60))
	var i_pos: Vector2 = cfg.get_value("interact", "position", Vector2(-350, 0))
	if _saved_rect_ok(i_al, i_at, i_pos, _interact_button.size):
		_interact_button.anchor_left = i_al
		_interact_button.anchor_right = i_al
		_interact_button.anchor_top = i_at
		_interact_button.anchor_bottom = i_at
		_interact_button.position = i_pos
		_interact_button.position = _interact_button._clamp_to_canvas(_interact_button.position)


func _saved_rect_ok(anchor_left: float, anchor_top: float, pos: Vector2, sz: Vector2) -> bool:
	var vp := get_viewport().get_visible_rect().size
	if vp.x <= sz.x or vp.y <= sz.y:
		return true
	var cx := anchor_left * vp.x + pos.x + sz.x * 0.5
	var cy := anchor_top * vp.y + pos.y + sz.y * 0.5
	return cx >= 0.0 and cx <= vp.x and cy >= 0.0 and cy <= vp.y
