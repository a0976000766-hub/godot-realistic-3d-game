extends Node3D
## Entry point for godot-realistic-3d-game (Lost Island), Phase 4a.
## Owns the game flow: main menu -> play -> pause / inventory /
## ending, plus input routing (E interact, Tab/B inventory, Esc
## pause), zone-change autosave, and HUD wiring.

const SPAWN_POS := Vector3(-40, 1.5, 40)

var _menu_open := "main"
var _current_zone := "beach"
var _zone_timer := 0.0
var _spawn_transform: Transform3D
var _is_touch := false

@onready var _player: CharacterBody3D = $Player
@onready var _island: Node = $Island
@onready var _inventory: Inventory = $Systems/Inventory
@onready var _quest: Quest = $Systems/Quest
@onready var _save_system: SaveSystem = $Systems/SaveSystem
@onready var _interaction: Interaction = $Systems/Interaction
@onready var _hud: Hud = $HUD
@onready var _inventory_ui: InventoryUI = $InventoryUI
@onready var _main_menu: MainMenu = $MainMenu
@onready var _pause_menu: PauseMenu = $PauseMenu
@onready var _ending: EndingScreen = $Ending
@onready var _touch_controls = $Player/TouchControls


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_is_touch = DisplayServer.is_touchscreen_available()
	_spawn_transform = _player.transform
	_interaction.setup(_island, _player, _inventory, _quest)
	_hud.bind(_inventory, _quest)
	_hud.refresh_runes()
	_hud.refresh_quest(_player.global_position)
	_hud.inventory_button_pressed.connect(open_inventory)
	_hud.pause_button_pressed.connect(open_pause)
	_interaction.current_changed.connect(_on_interaction_changed)
	_interaction.rune_picked.connect(_on_rune_picked)
	_interaction.fragment_picked.connect(_on_fragment_picked)
	_interaction.info_shown.connect(func(t: String) -> void: _hud.show_toast(t, 3.0))
	_inventory_ui.closed.connect(close_inventory)
	_main_menu.continue_pressed.connect(continue_game)
	_main_menu.new_game_pressed.connect(new_game)
	_pause_menu.resume_pressed.connect(resume_game)
	_pause_menu.save_pressed.connect(_on_pause_save)
	_pause_menu.load_pressed.connect(_on_pause_load)
	_pause_menu.quit_to_menu_pressed.connect(quit_to_menu)
	_ending.back_to_menu_pressed.connect(quit_to_menu)
	if _touch_controls:
		_touch_controls.interact_requested.connect(func() -> void:
			if _menu_open == "":
				_interaction.trigger_current())
	_current_zone = _quest.zone_at(_player.global_position)
	_main_menu.set_continue_enabled(_save_system.has_save())
	_main_menu.show_menu()
	get_tree().paused = true
	print("hello from godot-realistic-3d-game")


func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var k := event as InputEventKey
	if not k.pressed or k.echo:
		return
	if k.keycode == KEY_ESCAPE:
		if _menu_open == "pause":
			resume_game()
		elif _menu_open == "inventory":
			close_inventory()
		elif _menu_open == "main" or _menu_open == "ending":
			pass
		elif Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			pass  # player.gd releases the mouse capture on this press
		else:
			open_pause()
		return
	if event.is_action_pressed("interact"):
		if _menu_open == "":
			_interaction.trigger_current()
	elif event.is_action_pressed("inventory"):
		if _menu_open == "":
			open_inventory()
		elif _menu_open == "inventory":
			close_inventory()


func _physics_process(delta: float) -> void:
	if _menu_open != "":
		return
	_quest.on_moved_away_from_spawn(_player.global_position)
	_zone_timer += delta
	if _zone_timer >= 0.5:
		_zone_timer = 0.0
		_hud.refresh_direction(_player.global_position)
		var zone := _quest.zone_at(_player.global_position)
		if zone != _current_zone:
			_current_zone = zone
			_autosave("進入%s，已自動存檔" % _quest.zone_display_name(zone))


# ------------------------------------------------------------------ menus

func open_inventory() -> void:
	if _menu_open != "":
		return
	_menu_open = "inventory"
	get_tree().paused = true
	_set_mouse_captured(false)
	get_viewport().gui_release_focus()
	_inventory_ui.open(_inventory)


func close_inventory() -> void:
	if _menu_open != "inventory":
		return
	_menu_open = ""
	_inventory_ui.close()
	get_tree().paused = false
	_set_mouse_captured(true)


func open_pause() -> void:
	if _menu_open != "":
		return
	_menu_open = "pause"
	get_tree().paused = true
	_set_mouse_captured(false)
	_pause_menu.show_menu()


func resume_game() -> void:
	if _menu_open != "pause":
		return
	_pause_menu.hide_menu()
	_menu_open = ""
	get_tree().paused = false
	_set_mouse_captured(true)


func quit_to_menu() -> void:
	_pause_menu.hide_menu()
	_ending.hide_ending()
	_inventory_ui.close()
	_menu_open = "main"
	get_tree().paused = true
	_set_mouse_captured(false)
	_main_menu.set_continue_enabled(_save_system.has_save())
	_main_menu.show_menu()


func new_game() -> void:
	_save_system.delete_save()
	_inventory.reset()
	_quest.reset()
	_interaction.reset_all()
	_player.transform = _spawn_transform
	_current_zone = _quest.zone_at(_player.global_position)
	_main_menu.hide_menu()
	_menu_open = ""
	get_tree().paused = false
	_set_mouse_captured(true)
	_hud.refresh_runes()
	_hud.refresh_quest(_player.global_position)
	_hud.show_toast("新的旅程開始了")


func continue_game() -> void:
	var data := _save_system.load_game()
	if data.is_empty():
		_hud.show_toast("沒有可繼續的存檔")
		return
	_save_system.apply_to(_inventory, _quest, data)
	_interaction.apply_loaded_state()
	_player.global_position = _save_system.load_player_position(data)
	_current_zone = _quest.zone_at(_player.global_position)
	_main_menu.hide_menu()
	_menu_open = ""
	get_tree().paused = false
	_set_mouse_captured(true)
	_hud.refresh_runes()
	_hud.refresh_quest(_player.global_position)
	_hud.show_toast("已讀取存檔")


func show_ending() -> void:
	_menu_open = "ending"
	get_tree().paused = true
	_set_mouse_captured(false)
	_ending.show_ending(_inventory.fragment_count())


# ------------------------------------------------------------------ events

func _on_interaction_changed(entry: Dictionary) -> void:
	_hud.show_prompt(entry.get("prompt", ""))
	if _touch_controls:
		_touch_controls.set_interact_visible(not entry.is_empty())


func _on_rune_picked(rune_id: String) -> void:
	_hud.show_toast("獲得%s！（%d/3）已自動存檔" % [Inventory.RUNE_NAMES[rune_id], _inventory.rune_count()])
	_autosave("")


func _on_fragment_picked(fragment_id: String) -> void:
	var frag := _inventory.fragment_text(fragment_id)
	_autosave("")
	_inventory_ui.open(_inventory)
	_menu_open = "inventory"
	get_tree().paused = true
	_set_mouse_captured(false)
	_inventory_ui.show_fragment(fragment_id)
	_hud.show_toast("獲得%s" % frag.get("title", "碎片"))


func _on_pause_save() -> void:
	if _save_game():
		_hud.show_toast("已存檔")


func _on_pause_load() -> void:
	var data := _save_system.load_game()
	if data.is_empty():
		_hud.show_toast("沒有可讀取的存檔")
		return
	_save_system.apply_to(_inventory, _quest, data)
	_interaction.apply_loaded_state()
	_player.global_position = _save_system.load_player_position(data)
	_current_zone = _quest.zone_at(_player.global_position)
	_pause_menu.hide_menu()
	_menu_open = ""
	get_tree().paused = false
	_set_mouse_captured(true)
	_hud.refresh_runes()
	_hud.refresh_quest(_player.global_position)
	_hud.show_toast("已讀取存檔")


# ------------------------------------------------------------------ helpers

func _save_game() -> bool:
	return _save_system.save_game(_inventory, _quest, _player.global_position)


func _autosave(toast: String) -> void:
	if _save_game() and not toast.is_empty():
		_hud.show_toast(toast)


func _set_mouse_captured(captured: bool) -> void:
	if _is_touch:
		return
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if captured else Input.MOUSE_MODE_VISIBLE
