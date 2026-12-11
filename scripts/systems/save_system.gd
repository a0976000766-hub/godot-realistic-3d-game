class_name SaveSystem
extends Node
## Save / load as JSON at user://save.json (GDD §7).
## 4a stores runes, fragments, quest step and player position;
## puzzle states are kept as an (empty for now) dictionary so
## 4b can fill it in without changing the file format.

const SAVE_PATH := "user://save.json"
const SAVE_VERSION := 1


func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func delete_save() -> bool:
	if not has_save():
		return false
	var err := DirAccess.remove_absolute(SAVE_PATH)
	return err == OK


func save_game(inventory: Inventory, quest: Quest, player_pos: Vector3, puzzles: Dictionary = {}) -> bool:
	var data := {
		"version": SAVE_VERSION,
		"runes": inventory.runes.duplicate(),
		"fragments": inventory.fragments.duplicate(),
		"quest_step": quest.step,
		"player_position": [player_pos.x, player_pos.y, player_pos.z],
		"puzzles": puzzles.duplicate(),
	}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_error("SaveSystem: could not open %s for writing" % SAVE_PATH)
		return false
	file.store_string(JSON.stringify(data))
	file.close()
	return true


func load_game() -> Dictionary:
	if not has_save():
		return {}
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		push_error("SaveSystem: could not open %s for reading" % SAVE_PATH)
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if parsed is Dictionary:
		return parsed
	push_error("SaveSystem: save file is not a JSON object")
	return {}


func load_player_position(data: Dictionary) -> Vector3:
	var arr: Array = data.get("player_position", [])
	if arr.size() >= 3:
		return Vector3(float(arr[0]), float(arr[1]), float(arr[2]))
	return Vector3.ZERO


func apply_to(inventory: Inventory, quest: Quest, data: Dictionary) -> void:
	inventory.from_dict(data)
	quest.from_dict(data)
