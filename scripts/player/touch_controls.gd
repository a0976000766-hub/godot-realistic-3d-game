extends CanvasLayer
## Touch controls for mobile: a virtual joystick (bottom left)
## and a jump button (bottom right). Hidden on non-touch
## devices. The joystick applies a radial deadzone (0.2) and
## rescales past it, per the input-systems skill.

signal jump_requested

const DEADZONE := 0.2
const STICK_RADIUS := 110.0


class StickControl extends Control:
	var move_vector := Vector2.ZERO
	var _drag_index := -1
	var _knob_offset := Vector2.ZERO

	func _ready() -> void:
		custom_minimum_size = Vector2(260, 260)
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _draw() -> void:
		var center := size * 0.5
		draw_circle(center, 110.0, Color(1, 1, 1, 0.12))
		draw_arc(center, 110.0, 0, TAU, 48, Color(1, 1, 1, 0.35), 3.0)
		draw_circle(center + _knob_offset, 48.0, Color(1, 1, 1, 0.30))

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventScreenTouch:
			var touch := event as InputEventScreenTouch
			if touch.pressed:
				_drag_index = touch.index
				_update_knob(touch.position)
			elif touch.index == _drag_index:
				_drag_index = -1
				_knob_offset = Vector2.ZERO
				move_vector = Vector2.ZERO
				queue_redraw()
		elif event is InputEventScreenDrag:
			var drag := event as InputEventScreenDrag
			if drag.index == _drag_index:
				_update_knob(drag.position)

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


var _joystick: StickControl
var _jump_button: Button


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
	_jump_button = Button.new()
	_jump_button.text = "跳"
	_jump_button.anchor_left = 1.0
	_jump_button.anchor_top = 0.60
	_jump_button.anchor_right = 1.0
	_jump_button.anchor_bottom = 0.60
	_jump_button.position = Vector2(-194, 0)
	_jump_button.size = Vector2(170, 170)
	# The default theme renders as a tiny dark square with unreadable
	# text on phones: give it a big font, white text, and a round
	# semi-transparent teal face so it reads as a button at a glance.
	_jump_button.add_theme_font_size_override("font_size", 64)
	_jump_button.add_theme_color_override("font_color", Color(1, 1, 1))
	_jump_button.add_theme_color_override("font_pressed_color", Color(1, 1, 1))
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.45, 0.55, 0.78)
	sb.set_corner_radius_all(85)
	sb.content_margin_left = 8.0
	sb.content_margin_right = 8.0
	sb.content_margin_top = 8.0
	sb.content_margin_bottom = 8.0
	_jump_button.add_theme_stylebox_override("normal", sb)
	_jump_button.add_theme_stylebox_override("hover", sb)
	_jump_button.add_theme_stylebox_override("focus", sb)
	var sb_pressed := sb.duplicate() as StyleBoxFlat
	sb_pressed.bg_color = Color(0.05, 0.6, 0.7, 0.9)
	_jump_button.add_theme_stylebox_override("pressed", sb_pressed)
	_jump_button.pressed.connect(func() -> void: jump_requested.emit())
	add_child(_jump_button)


func get_move_vector() -> Vector2:
	if _joystick:
		return _joystick.move_vector
	return Vector2.ZERO
