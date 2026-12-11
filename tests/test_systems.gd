extends SceneTree
## Phase 4a headless test: interaction range, rune/fragment
## pickup, quest steps, save/load roundtrip, and menu scenes.
## Run with: godot --headless --script res://tests/test_systems.gd

var _main: Node
var _player: CharacterBody3D
var _inventory: Inventory
var _quest: Quest
var _save_system: SaveSystem
var _interaction: Interaction
var _hud: Hud


func _fail(msg: String) -> void:
	printerr("FAIL: ", msg)
	quit(1)


func _check(cond: bool, msg: String) -> void:
	if not cond:
		_fail(msg)
	print("  OK: ", msg)


func _await_physics(n: int) -> void:
	for i in range(n):
		await physics_frame


func _teleport(pos: Vector3) -> void:
	_player.global_position = pos
	_player.velocity = Vector3.ZERO


func _init() -> void:
	var main_scene: PackedScene = load("res://scenes/main.tscn")
	if main_scene == null:
		_fail("could not load res://scenes/main.tscn")
		return
	_main = main_scene.instantiate()
	root.add_child(_main)
	for i in range(3):
		await process_frame
	_player = _main.get_node("Player")
	_inventory = _main.get_node("Systems/Inventory")
	_quest = _main.get_node("Systems/Quest")
	_save_system = _main.get_node("Systems/SaveSystem")
	_interaction = _main.get_node("Systems/Interaction")
	_hud = _main.get_node("HUD")
	if _player == null or _inventory == null or _quest == null or _save_system == null or _interaction == null or _hud == null:
		_fail("main scene is missing systems or HUD")
		return
	_check(InputMap.has_action("interact"), "interact action exists")
	_check(InputMap.has_action("inventory"), "inventory action exists")
	_check(_interaction.entry_count() == 12, "12 interactables registered (3 runes + 8 fragments + gate), got %d" % _interaction.entry_count())
	_check(_player.get_node_or_null("TouchControls").get("_interact_button") != null, "touch interact button exists")

	# Start a new game (unpauses the tree, hides the main menu).
	_main.new_game()
	await _await_physics(2)
	_check(_quest.step == 0, "quest starts at step 0")
	_check(_quest.zone_at(Vector3(-40, 0, 40)) == "beach", "spawn zone is beach")
	_check(_quest.zone_at(Vector3(-20, 0, -30)) == "forest", "altar zone is forest")
	_check(_quest.zone_at(Vector3(40, 0, -38)) == "ruins", "mechanism zone is ruins")
	_check(_quest.zone_at(Vector3(0, 0, 0)) == "temple", "centre zone is temple")
	_check(not _quest.direction_hint(Vector3(-40, 0, 40)).is_empty(), "direction hint is non-empty")

	# Interaction range: far away shows nothing.
	_check(_interaction.current.is_empty(), "no prompt at spawn")
	# Near the tide rune stone (-18, 28): prompt appears.
	_teleport(Vector3(-18, 4.0, 28))
	await _await_physics(3)
	_check(_interaction.current.get("id", "") == "tide", "nearest prompt is tide rune, got '%s'" % _interaction.current.get("id", ""))
	_check(_hud.get_node("PromptBox").visible, "HUD prompt box shows near rune")
	# Back to spawn: prompt clears.
	_teleport(Vector3(-40, 1.5, 40))
	await _await_physics(3)
	_check(_interaction.current.is_empty(), "prompt clears when walking away")

	# Pick up the tide rune.
	_teleport(Vector3(-18, 4.0, 28))
	await _await_physics(3)
	_check(_interaction.trigger_current(), "trigger_current picks up tide rune")
	_check(_inventory.has_rune("tide"), "tide rune in inventory")
	_check(_inventory.rune_count() == 1, "rune count is 1")
	_check(_quest.step == 2, "quest advanced to step 2 after tide rune, got %d" % _quest.step)
	_check(not (_main.get_node("Island/Beach/RuneStoneTide") as Node3D).visible, "tide rune stone hidden after pickup")
	_check(not _interaction.trigger("tide"), "tide rune cannot be picked up twice")

	# Pick up fragment 1 (orb next to the shipwreck).
	var frag_pos := Vector3.ZERO
	for e in _interaction._entries:
		if e["id"] == "fragment_1":
			frag_pos = e["position"]
	_teleport(Vector3(frag_pos.x, frag_pos.y, frag_pos.z))
	await _await_physics(3)
	_check(_interaction.current.get("id", "") == "fragment_1", "nearest prompt is fragment 1, got '%s'" % _interaction.current.get("id", ""))
	_check(_interaction.trigger_current(), "trigger_current picks up fragment 1")
	_check(_inventory.has_fragment("fragment_1"), "fragment 1 in inventory")
	_check(_inventory.fragment_count() == 1, "fragment count is 1")
	_check(not _inventory.fragment_text("fragment_1").is_empty(), "fragment 1 has lore text")

	# Quest steps follow the other runes (trigger by id for speed).
	_check(_interaction.trigger("light"), "trigger light rune")
	_check(_quest.step == 3, "quest advanced to step 3 after light rune")
	_check(_interaction.trigger("mechanism"), "trigger mechanism rune")
	_check(_quest.step == 4, "quest advanced to step 4 after mechanism rune")
	_check(_inventory.all_runes_collected(), "all 3 runes collected")
	_check(_interaction.trigger("temple_gate"), "temple gate info interactable")

	# Save / load roundtrip: position and items must match.
	_teleport(Vector3(-20, 5.5, -30))
	await _await_physics(2)
	var saved_pos := _player.global_position
	_check(_save_system.save_game(_inventory, _quest, saved_pos), "save_game writes user://save.json")
	_check(_save_system.has_save(), "save file exists")
	var data := _save_system.load_game()
	_check(not data.is_empty(), "load_game returns data")
	_inventory.reset()
	_quest.reset()
	_save_system.apply_to(_inventory, _quest, data)
	_interaction.apply_loaded_state()
	_check(_inventory.rune_count() == 3, "loaded runes == 3")
	_check(_inventory.has_fragment("fragment_1"), "loaded fragments contain fragment 1")
	_check(_quest.step == 4, "loaded quest step == 4")
	var loaded_pos := _save_system.load_player_position(data)
	_check(loaded_pos.distance_to(saved_pos) < 0.01, "loaded position matches saved position")
	_check(not (_main.get_node("Island/Beach/RuneStoneTide") as Node3D).visible, "loaded state keeps tide stone hidden")

	# Menu scenes load and wire up.
	for scene_path in ["res://scenes/ui/main_menu.tscn", "res://scenes/ui/pause_menu.tscn", "res://scenes/ui/inventory.tscn", "res://scenes/ui/ending.tscn", "res://scenes/ui/hud.tscn"]:
		var packed: PackedScene = load(scene_path)
		if packed == null:
			_fail("could not load " + scene_path)
			return
		var inst: Node = packed.instantiate()
		if inst == null:
			_fail("could not instantiate " + scene_path)
			return
		inst.queue_free()
	_check(true, "all 5 UI scenes load: main_menu, pause_menu, inventory, ending, hud")
	var menu: MainMenu = load("res://scenes/ui/main_menu.tscn").instantiate()
	root.add_child(menu)
	menu.set_continue_enabled(true)
	_check(not (menu.get_node("Center/VBox/ContinueButton") as Button).disabled, "main menu continue enabled with save")
	menu.set_continue_enabled(false)
	_check((menu.get_node("Center/VBox/ContinueButton") as Button).disabled, "main menu continue disabled without save")
	menu.queue_free()
	var inv_ui: InventoryUI = load("res://scenes/ui/inventory.tscn").instantiate()
	root.add_child(inv_ui)
	inv_ui.open(_inventory)
	_check(inv_ui.is_open(), "inventory UI opens")
	_check(inv_ui.get_node("Panel/VBox/MainRow/RightCol/FragScroll/FragList").get_child_count() == 8, "inventory lists 8 fragments")
	inv_ui.show_fragment("fragment_1")
	_check(inv_ui.get_node("ReadPopup").visible, "fragment reading popup opens")
	inv_ui.close()
	_check(not inv_ui.is_open(), "inventory UI closes")
	inv_ui.queue_free()

	_save_system.delete_save()
	print("PASS: systems (interaction, pickup, quest, save/load, menus)")
	quit(0)
