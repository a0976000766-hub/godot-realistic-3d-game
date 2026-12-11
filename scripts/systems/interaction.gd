class_name Interaction
extends Node
## Interaction detection (GDD §7): only the nearest interactable
## within 2.5 m shows a prompt. E on PC or the touch interact
## button triggers it. Rune stones are the existing island nodes;
## lore fragments are small golden orbs anchored next to existing
## props (no new models in 4a).

signal current_changed(entry: Dictionary)
signal rune_picked(rune_id: String)
signal fragment_picked(fragment_id: String)
signal info_shown(text: String)

const INTERACT_RANGE := 2.5

const RUNE_NODES := {
	"tide": "Beach/RuneStoneTide",
	"light": "Forest/RuneStoneLight",
	"mechanism": "Ruins/RuneStoneMechanism",
}

# fragment id -> [island anchor node path, local offset from anchor]
const FRAGMENT_ANCHORS := {
	"fragment_1": ["Beach/Shipwreck", Vector3(3.0, 1.1, -2.0)],
	"fragment_2": ["Beach/SteleBeach", Vector3(2.0, 1.1, -1.5)],
	"fragment_3": ["Forest/SteleForest", Vector3(2.0, 1.1, 1.5)],
	"fragment_4": ["Forest/AltarStone", Vector3(2.5, 1.1, 1.5)],
	"fragment_5": ["Ruins/StoneWall1", Vector3(-3.0, 1.1, 2.0)],
	"fragment_6": ["Ruins/Pillar5", Vector3(2.0, 1.1, 0.0)],
	"fragment_7": ["Temple/SteleTemple", Vector3(-2.5, 1.1, -1.5)],
	"fragment_8": ["Temple/AltarTemple", Vector3(-2.5, 1.1, 1.5)],
}

const GATE_NODE := "Temple/RuneStoneTemple"

var _player: CharacterBody3D
var _inventory: Inventory
var _quest: Quest
var _island_root: Node
var _entries: Array[Dictionary] = []
var current: Dictionary = {}
var _time := 0.0


func setup(island_root: Node, player: CharacterBody3D, inventory: Inventory, quest: Quest) -> void:
	_island_root = island_root
	_player = player
	_inventory = inventory
	_quest = quest
	_entries.clear()
	for rune_id in Inventory.RUNE_ORDER:
		var stone: Node3D = island_root.get_node_or_null(RUNE_NODES[rune_id])
		if stone == null:
			push_error("Interaction: missing rune stone node " + RUNE_NODES[rune_id])
			continue
		_entries.append({
			"id": rune_id, "kind": "rune", "node": stone,
			"position": stone.global_position + Vector3(0, 1.0, 0),
			"prompt": "拾取%s" % Inventory.RUNE_NAMES[rune_id],
			"taken": false, "orb": null,
		})
	for frag in Inventory.FRAGMENTS:
		var anchor_path: String = FRAGMENT_ANCHORS[frag["id"]][0]
		var offset: Vector3 = FRAGMENT_ANCHORS[frag["id"]][1]
		var anchor: Node3D = island_root.get_node_or_null(anchor_path)
		if anchor == null:
			push_error("Interaction: missing fragment anchor " + anchor_path)
			continue
		var orb := _make_orb(anchor.global_position + offset)
		add_child(orb)
		_entries.append({
			"id": frag["id"], "kind": "fragment", "node": null,
			"position": orb.position, "base_y": orb.position.y,
			"prompt": "閱讀%s" % frag["title"],
			"taken": false, "orb": orb,
		})
	var gate: Node3D = island_root.get_node_or_null(GATE_NODE)
	if gate != null:
		_entries.append({
			"id": "temple_gate", "kind": "info", "node": gate,
			"position": gate.global_position + Vector3(0, 1.5, 0),
			"prompt": "神殿大門", "taken": false, "orb": null,
		})


func _make_orb(pos: Vector3) -> MeshInstance3D:
	var orb := MeshInstance3D.new()
	orb.name = "FragmentOrb"
	var mesh := SphereMesh.new()
	mesh.radius = 0.28
	mesh.height = 0.56
	mesh.radial_segments = 12
	mesh.rings = 8
	orb.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.85, 0.68, 0.25)
	mat.emission_enabled = true
	mat.emission = Color(0.6, 0.45, 0.1)
	mat.emission_energy_multiplier = 1.5
	orb.material_override = mat
	orb.position = pos
	return orb


func _process(delta: float) -> void:
	_time += delta
	for e in _entries:
		var orb: MeshInstance3D = e["orb"]
		if orb != null and not e["taken"]:
			orb.rotation.y += delta * 0.8
			orb.position.y = float(e["base_y"]) + sin(_time * 1.5) * 0.12


func _physics_process(_delta: float) -> void:
	if _player == null:
		return
	var best: Dictionary = {}
	var best_dist := INTERACT_RANGE
	for e in _entries:
		if e["taken"]:
			continue
		var d := _player.global_position.distance_to(e["position"])
		if d < best_dist:
			best_dist = d
			best = e
	if best.get("id", "") != current.get("id", ""):
		current = best
		current_changed.emit(current)


func current_prompt() -> String:
	return current.get("prompt", "")


func entry_count() -> int:
	return _entries.size()


func is_taken(entry_id: String) -> bool:
	for e in _entries:
		if e["id"] == entry_id:
			return e["taken"]
	return false


func trigger_current() -> bool:
	if current.is_empty():
		return false
	return trigger(current["id"])


func trigger(entry_id: String) -> bool:
	for e in _entries:
		if e["id"] != entry_id or e["taken"]:
			continue
		match e["kind"]:
			"rune":
				if _inventory.collect_rune(entry_id):
					_hide_stone(e["node"])
					e["taken"] = true
					_quest.on_rune_collected(entry_id)
					current = {}
					current_changed.emit(current)
					rune_picked.emit(entry_id)
					return true
				return false
			"fragment":
				if _inventory.collect_fragment(entry_id):
					e["taken"] = true
					if e["orb"] != null:
						(e["orb"] as Node).queue_free()
						e["orb"] = null
					current = {}
					current_changed.emit(current)
					fragment_picked.emit(entry_id)
					return true
				return false
			"info":
				info_shown.emit(_gate_text())
				return true
	return false


func _gate_text() -> String:
	var missing: Array[String] = []
	for r in Inventory.RUNE_ORDER:
		if not _inventory.has_rune(r):
			missing.append(Inventory.RUNE_NAMES[r])
	if missing.is_empty():
		return "三個符文都齊了。神殿大門將在下一階段開啟。"
	return "神殿大門還缺少：%s" % "、".join(missing)


func _hide_stone(stone: Node) -> void:
	if stone == null:
		return
	stone.visible = false
	var col := stone.get_node_or_null("Collision")
	if col is CollisionShape3D:
		(col as CollisionShape3D).set_deferred("disabled", true)


func apply_loaded_state() -> void:
	for e in _entries:
		var owned := false
		if e["kind"] == "rune":
			owned = _inventory.has_rune(e["id"])
		elif e["kind"] == "fragment":
			owned = _inventory.has_fragment(e["id"])
		if owned:
			e["taken"] = true
			if e["kind"] == "rune":
				_hide_stone(e["node"])
			elif e["orb"] != null:
				(e["orb"] as Node).queue_free()
				e["orb"] = null
	current = {}
	current_changed.emit(current)


func reset_all() -> void:
	for e in _entries:
		if e["kind"] == "rune":
			e["taken"] = false
			if e["node"] != null:
				(e["node"] as Node).visible = true
				var node: Node = e["node"]
				var col := node.get_node_or_null("Collision")
				if col is CollisionShape3D:
					(col as CollisionShape3D).set_deferred("disabled", false)
		elif e["kind"] == "fragment":
			if e["taken"] and e["orb"] == null:
				var anchor_path: String = FRAGMENT_ANCHORS[e["id"]][0]
				var offset: Vector3 = FRAGMENT_ANCHORS[e["id"]][1]
				var anchor: Node3D = _island_root.get_node_or_null(anchor_path) if _island_root else null
				if anchor != null:
					var orb := _make_orb(anchor.global_position + offset)
					add_child(orb)
					e["orb"] = orb
					e["base_y"] = orb.position.y
			e["taken"] = false
	current = {}
	current_changed.emit(current)
