class_name Hud
extends CanvasLayer
## In-game HUD (GDD §8.1): quest card top-left, rune slots
## top-right, context prompt bottom-centre, toast messages,
## and touch-only inventory / pause buttons.

signal inventory_button_pressed
signal pause_button_pressed

var _inventory: Inventory
var _quest: Quest
var _is_touch := false
var _toast_timer := 0.0
var _rune_slots := {}
var _rune_styles := {}

@onready var _quest_title: Label = $QuestCard/VBox/QuestTitle
@onready var _quest_objective: Label = $QuestCard/VBox/QuestObjective
@onready var _quest_direction: Label = $QuestCard/VBox/QuestDirection
@onready var _prompt_box: PanelContainer = $PromptBox
@onready var _prompt_label: Label = $PromptBox/PromptLabel
@onready var _toast_label: Label = $ToastLabel
@onready var _inventory_button: Button = $InventoryButton
@onready var _pause_button: Button = $PauseButton


func _ready() -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	_is_touch = DisplayServer.is_touchscreen_available()
	for rune_id in Inventory.RUNE_ORDER:
		var slot: PanelContainer = get_node("RuneSlots/RuneSlot" + rune_id.capitalize())
		_rune_slots[rune_id] = slot
		var lit := UiTheme.button_style(Color(0.72, 0.55, 0.12, 0.95), UiTheme.GOLD)
		lit.set_corner_radius_all(8)
		var unlit := UiTheme.button_style(Color(0.10, 0.14, 0.20, 0.85), Color(0.35, 0.36, 0.34))
		unlit.set_corner_radius_all(8)
		_rune_styles[rune_id] = {"lit": lit, "unlit": unlit}
		var label: Label = slot.get_node("Label")
		UiTheme.style_label(label, 28, UiTheme.TEXT)
	UiTheme.style_label(_quest_title, 20, UiTheme.GOLD)
	UiTheme.style_label(_quest_objective, 18, UiTheme.TEXT)
	UiTheme.style_label(_quest_direction, 16, UiTheme.HINT)
	UiTheme.style_label(_prompt_label, 20, UiTheme.HINT)
	UiTheme.style_label(_toast_label, 20, UiTheme.GOLD)
	UiTheme.style_button(_inventory_button)
	UiTheme.style_button(_pause_button)
	_inventory_button.visible = _is_touch
	_pause_button.visible = _is_touch
	_inventory_button.pressed.connect(func() -> void: inventory_button_pressed.emit())
	_pause_button.pressed.connect(func() -> void: pause_button_pressed.emit())


func bind(inventory: Inventory, quest: Quest) -> void:
	_inventory = inventory
	_quest = quest
	_inventory.rune_collected.connect(func(_id: String) -> void: refresh_runes())
	_quest.step_changed.connect(func(_s: int) -> void: refresh_quest(Vector3.ZERO, true))


func refresh_runes() -> void:
	if _inventory == null:
		return
	for rune_id in Inventory.RUNE_ORDER:
		var slot: PanelContainer = _rune_slots[rune_id]
		var lit := _inventory.has_rune(rune_id)
		# PanelContainer's theme item is "panel", not "normal".
		slot.add_theme_stylebox_override("panel", _rune_styles[rune_id]["lit" if lit else "unlit"])
		var label: Label = slot.get_node("Label")
		UiTheme.style_label(label, 28, UiTheme.TEXT if lit else UiTheme.DIM)


func refresh_quest(player_pos: Vector3, keep_pos: bool = false) -> void:
	if _quest == null:
		return
	var step_data := _quest.current()
	_quest_title.text = "任務：%s" % step_data["title"]
	_quest_objective.text = step_data["objective"]
	if _quest.is_done():
		_quest_direction.text = "任務完成"
	elif keep_pos:
		pass
	else:
		_quest_direction.text = _quest.direction_hint(player_pos)


func refresh_direction(player_pos: Vector3) -> void:
	if _quest == null or _quest.is_done():
		return
	_quest_direction.text = _quest.direction_hint(player_pos)


func show_prompt(text: String) -> void:
	if text.is_empty():
		_prompt_box.visible = false
		return
	_prompt_label.text = ("點互動鈕：" if _is_touch else "E — ") + text
	_prompt_box.visible = true


func show_toast(text: String, seconds: float = 2.5) -> void:
	_toast_label.text = text
	_toast_label.visible = true
	_toast_timer = seconds


func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			_toast_label.visible = false
