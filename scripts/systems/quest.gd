class_name Quest
extends Node
## Main quest, 5 steps (GDD §7): wake up -> tide rune -> light
## rune -> mechanism rune -> open the temple. Step 5 = done.
## Each step has a target position so the HUD can show a compass
## direction hint (text only, no 3D arrow).

signal step_changed(step: int)

# Zone boundaries (GDD §5 map, x east / z south, north is -z):
# temple = central highland r < 18; ruins = east highland;
# forest = north; everything else = beach.
const TEMPLE_RADIUS := 18.0
const RUINS_MIN_X := 15.0
const ZONE_LINE_Z := -5.0

const STEPS := [
	{"title": "醒來", "objective": "在海灘醒來，探索這座島嶼", "target": Vector3(-18, 0, 28)},
	{"title": "潮汐符文", "objective": "到潮汐池邊，拾取潮汐符文", "target": Vector3(-18, 0, 28)},
	{"title": "光之符文", "objective": "到森林祭壇，拾取光之符文", "target": Vector3(-20, 0, -30)},
	{"title": "機關符文", "objective": "到古代遺跡，拾取機關符文", "target": Vector3(40, 0, -38)},
	{"title": "開啟神殿", "objective": "帶著三個符文，回到神殿大門", "target": Vector3(0, 0, 14)},
	{"title": "完成", "objective": "文明沒有消失，只是等有人記得。", "target": Vector3.ZERO},
]

const SPAWN := Vector3(-40, 0, 40)

var step := 0


func current() -> Dictionary:
	return STEPS[clampi(step, 0, STEPS.size() - 1)]


func is_done() -> bool:
	return step >= STEPS.size() - 1


func advance_to(target_step: int) -> void:
	var clamped := clampi(target_step, 0, STEPS.size() - 1)
	if clamped > step:
		step = clamped
		step_changed.emit(step)


func on_rune_collected(rune_id: String) -> void:
	match rune_id:
		"tide":
			advance_to(2)
		"light":
			advance_to(3)
		"mechanism":
			advance_to(4)


func on_moved_away_from_spawn(player_pos: Vector3) -> void:
	if step == 0 and Vector2(player_pos.x - SPAWN.x, player_pos.z - SPAWN.z).length() > 10.0:
		advance_to(1)


func zone_at(pos: Vector3) -> String:
	if Vector2(pos.x, pos.z).length() < TEMPLE_RADIUS:
		return "temple"
	if pos.x >= RUINS_MIN_X and pos.z < ZONE_LINE_Z:
		return "ruins"
	if pos.z < ZONE_LINE_Z:
		return "forest"
	return "beach"


func zone_display_name(zone: String) -> String:
	match zone:
		"beach":
			return "海灘"
		"forest":
			return "森林"
		"ruins":
			return "遺跡"
		"temple":
			return "神殿"
	return zone


func direction_hint(player_pos: Vector3) -> String:
	if is_done():
		return "任務完成"
	var target: Vector3 = current()["target"]
	var d := Vector2(target.x - player_pos.x, target.z - player_pos.z)
	var dist := d.length()
	if dist < 3.0:
		return "就在附近"
	# North is -z, east is +x. 8 compass sectors.
	var angle := atan2(d.x, -d.y)
	var names := ["往北走", "往東北走", "往東走", "往東南走", "往南走", "往西南走", "往西走", "往西北走"]
	var idx := int(round(angle / (PI / 4.0))) % 8
	return "%s（約 %d 公尺）" % [names[idx], int(dist)]


func reset() -> void:
	step = 0


func to_dict() -> Dictionary:
	return {"quest_step": step}


func from_dict(data: Dictionary) -> void:
	step = clampi(int(data.get("quest_step", 0)), 0, STEPS.size() - 1)
