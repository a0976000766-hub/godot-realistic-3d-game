class_name Inventory
extends Node
## Backpack: 3 runes + 8 lore fragments (GDD §2.3, §7).
## Pickup is permanent; runes cannot be dropped or traded.

signal rune_collected(rune_id: String)
signal fragment_collected(fragment_id: String)

const RUNE_NAMES := {
	"tide": "潮汐符文",
	"light": "光之符文",
	"mechanism": "機關符文",
}

const RUNE_ORDER := ["tide", "light", "mechanism"]

# id, title, anchor location, 1-2 sentences of Traditional Chinese lore.
const FRAGMENTS := [
	{
		"id": "fragment_1", "title": "碎片 1：船難日誌", "place": "海灘船骸旁",
		"text": "船在霧裡撞上了礁石。醒來時，我躺在沙灘上，懷裡只剩這本泡水的日誌。島上一定有人來過——石頭上有刻痕。",
	},
	{
		"id": "fragment_2", "title": "碎片 2：潮汐石碑", "place": "海灘石碑",
		"text": "石碑上刻著：潮汐文明能以符文引導海水，符文即是潮汐的語言。讀懂海水的人，才能讀懂這座島。",
	},
	{
		"id": "fragment_3", "title": "碎片 3：獵人的警告", "place": "森林入口",
		"text": "森林會記住腳步。獵人在入口刻下警告：別在霧起時進林子，樹影會把你帶向你不該去的地方。",
	},
	{
		"id": "fragment_4", "title": "碎片 4：守殿人日記", "place": "森林祭壇",
		"text": "守殿人把光之符文藏進影子裡。他在日記寫道：光不在最亮的地方，而在願意等天黑的人手裡。",
	},
	{
		"id": "fragment_5", "title": "碎片 5：同源壁畫", "place": "遺跡入口",
		"text": "壁畫上三枚符文同源而生，潮汐、光、機關缺一不可。少了任何一枚，神殿的大門都不會開啟。",
	},
	{
		"id": "fragment_6", "title": "碎片 6：守殿人遺言", "place": "遺跡深處",
		"text": "機關只認順序，不認力量。守殿人留下遺言：按錯了不要緊，海浪會把一切沖回原點，再來一次就好。",
	},
	{
		"id": "fragment_7", "title": "碎片 7：最後的警告", "place": "神殿門前",
		"text": "神殿門前的最後一則警告：放回符文，勿帶走。帶走符文的人，霧會跟著他離開這座島。",
	},
	{
		"id": "fragment_8", "title": "碎片 8：文明的話", "place": "神殿中心",
		"text": "文明留給後來者的話：我們沒有消失，只是化作潮汐、光與機關，等一個願意記得的人。",
	},
]

var runes: Array[String] = []
var fragments: Array[String] = []


func has_rune(rune_id: String) -> bool:
	return runes.has(rune_id)


func has_fragment(fragment_id: String) -> bool:
	return fragments.has(fragment_id)


func rune_count() -> int:
	return runes.size()


func fragment_count() -> int:
	return fragments.size()


func all_runes_collected() -> bool:
	return runes.size() >= RUNE_ORDER.size()


func collect_rune(rune_id: String) -> bool:
	if not RUNE_NAMES.has(rune_id):
		return false
	if runes.has(rune_id):
		return false
	runes.append(rune_id)
	rune_collected.emit(rune_id)
	return true


func collect_fragment(fragment_id: String) -> bool:
	var known := false
	for f in FRAGMENTS:
		if f["id"] == fragment_id:
			known = true
			break
	if not known:
		return false
	if fragments.has(fragment_id):
		return false
	fragments.append(fragment_id)
	fragment_collected.emit(fragment_id)
	return true


func fragment_text(fragment_id: String) -> Dictionary:
	for f in FRAGMENTS:
		if f["id"] == fragment_id:
			return f
	return {}


func reset() -> void:
	runes.clear()
	fragments.clear()


func to_dict() -> Dictionary:
	return {"runes": runes.duplicate(), "fragments": fragments.duplicate()}


func from_dict(data: Dictionary) -> void:
	runes.clear()
	fragments.clear()
	for r in data.get("runes", []):
		if RUNE_NAMES.has(r):
			runes.append(r)
	for f in data.get("fragments", []):
		if has_fragment_def(f):
			fragments.append(f)


func has_fragment_def(fragment_id: String) -> bool:
	for f in FRAGMENTS:
		if f["id"] == fragment_id:
			return true
	return false
