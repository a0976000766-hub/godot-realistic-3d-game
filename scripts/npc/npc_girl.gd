extends Node3D
## 國家級美食鑒定家 — national-level food appraiser NPC who wanders the island and talks.
## The model is built in code from primitives (stylised low-poly:
## long black hair, white blouse, navy pleated skirt, white socks,
## black loafers, shoulder bag with a plush charm), so no extra GLB
## is needed and the web export cannot lose it. She strolls between
## waypoints, pauses to look around, waves when the player comes
## near, chats in daily lines that fit the island, and gives hints.

@export var style := "gourmet" # "gourmet" | "qiuying"

const WALK_SPEED := 1.55
const TURN_SPEED := 2.6
const GREET_RANGE := 4.2
const CHAT_RANGE := 4.6
const AMBIENT_RANGE := 18.0

const WAYPOINTS: Array[Vector2] = [
	Vector2(-37, 43), Vector2(-24, 54), Vector2(-18, 31),
	Vector2(-6, 15), Vector2(1, 15), Vector2(9, 2),
	Vector2(19, -13), Vector2(33, -29), Vector2(-27, 9),
	Vector2(-43, 29), Vector2(-12, 47), Vector2(14, 22),
]

const GREETINGS: Array[String] = [
	"你好呀！我是國家級美食鑒定家。",
	"嗨～聞到香味了嗎？這座島不簡單喔。",
	"看到你真好！今天想鑑定什麼好吃的？",
	"你好！吃過早餐了嗎？營養要均衡喔。",
]

const DAILY: Array[String] = [
	"鑑定完畢！這顆椰子甜度清爽，我給 92 分。",
	"海灘的烤魚香氣……火候剛好，95 分！",
	"森林裡的野果酸甜平衡，值得一嚐，88 分。",
	"海水這麼清，貝類一定鮮甜，鑑定中……",
	"棕櫚樹下的陰涼，最適合野餐了。",
	"肚子有點餓，好想吃椰子喔。",
	"這座島的食材等級，是國家級的喔。",
	"鑑定家的鼻子告訴我，附近有好吃的。",
	"新鮮就是最好的調味，這是我的信條。",
	"夕陽配海鮮，浪漫又美味，100 分！",
	"蕨類嫩芽川燙一下，是山珍等級。",
	"我的包包吊飾是幸運符，陪我吃遍各地。",
	"不知道今天海邊會沖上什麼好食材呢。",
	"走路的時候想菜單，靈感源源不絕。",
	"鑑定報告：這片沙灘適合辦海鮮燒烤派對。",
	"鹽分、鮮味、香氣，三者平衡才是王道。",
]

const HINTS: Array[String] = [
	"聽說島上有三顆符文，分別在海灘、森林和遺跡。",
	"神殿的門好像需要三顆符文才能打開。",
	"海灘那顆是潮汐符文，藍藍的像冰鎮飲料。",
	"森林深處有光之符文，晚上會發光喔。",
	"遺跡那邊有機關符文，小心別迷路。",
	"島上散落著發光碎片，記錄著以前的故事。",
	"任務卡會告訴你方向，迷路就看它。",
	"探索前先吃飽，體力是冒險的本錢。",
	"神殿在島的中央，站在沙灘就看得到。",
]

var _body: Node3D
var _head: Node3D
var _arm_l: Node3D
var _arm_r: Node3D
var _leg_l: Node3D
var _leg_r: Node3D
var _skirt: MeshInstance3D
var _hair_back: MeshInstance3D
var _bubble: Label3D
var _player: Node3D

var _target := Vector2.ZERO
var _state := "pause" # pause | walk | wave
var _state_timer := 1.0
var _walk_phase := 0.0
var _bubble_timer := 0.0
var _ambient_timer := 8.0
var _was_near := false
var _chat_index := 0
var _dance_phase := 0.0
var _display_name := "國家級美食鑒定家"
var _greetings: Array[String] = []
var _daily: Array[String] = []
var _hints: Array[String] = []
var _dance_lines: Array[String] = []
var _waypoints: Array[Vector2] = []
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	if style == "qiuying":
		_display_name = "秋穎"
		_greetings.assign(QIUYING_GREETINGS)
		_daily.assign(QIUYING_DAILY)
		_hints.assign(QIUYING_HINTS)
		_dance_lines.assign(QIUYING_DANCE)
		_waypoints.assign(QIUYING_WAYPOINTS)
		_build_model_qiuying()
	else:
		_greetings.assign(GREETINGS)
		_daily.assign(DAILY)
		_hints.assign(HINTS)
		_dance_lines.assign(DANCE_LINES)
		_waypoints.assign(WAYPOINTS)
		_build_model()
	_build_labels()
	_player = _find_player()
	if style == "qiuying":
		position = Vector3(-14.0, terrain_height(-14.0, 26.0), 26.0)
		rotation.y = -0.6
	else:
		position = Vector3(-37.0, terrain_height(-37.0, 43.0), 43.0)
		rotation.y = 0.8
	_pick_target()


# Must match terrain_height() in tools/build_assets.py.
static func terrain_height(x: float, z: float) -> float:
	var h := 0.5
	h += 3.0 * _sstep(10.0, -40.0, z)
	h += 3.0 * _sstep(0.0, 40.0, x) * _sstep(0.0, -40.0, z)
	var r := sqrt(x * x + z * z)
	h += 6.0 * (1.0 - _sstep(15.0, 45.0, r))
	h += 0.3 * sin(x * 0.15) * cos(z * 0.13)
	h += 0.2 * sin(x * 0.05 + 1.7) * sin(z * 0.07)
	return h


static func _sstep(a: float, b: float, t: float) -> float:
	var x := clampf((t - a) / (b - a), 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)


func _process(delta: float) -> void:
	_update_bubble(delta)
	_update_player_interaction(delta)
	match _state:
		"walk":
			_do_walk(delta)
		"wave":
			_do_wave(delta)
		"dance":
			_do_dance(delta)
		_:
			_do_pause(delta)


func _do_walk(delta: float) -> void:
	var to := _target - Vector2(position.x, position.z)
	if to.length() < 0.6:
		_state = "pause"
		_state_timer = _rng.randf_range(3.0, 7.0)
		return
	var desired := atan2(-to.x, -to.y)
	rotation.y = _turn_toward(rotation.y, desired, TURN_SPEED * delta)
	var step := Vector3(-sin(rotation.y), 0.0, -cos(rotation.y)) * WALK_SPEED * delta
	position += step
	position.y = terrain_height(position.x, position.z)
	_walk_phase += delta * 6.4
	_animate_walk()


func _do_pause(delta: float) -> void:
	_animate_idle(delta)
	_state_timer -= delta
	if _state_timer <= 0.0:
		var roll := _rng.randf()
		if roll < 0.32:
			_start_dance()
		elif roll < 0.52:
			_state = "wave"
			_state_timer = 1.8
		else:
			_pick_target()
			_state = "walk"


func _do_wave(delta: float) -> void:
	_animate_idle(delta)
	_arm_r.rotation.z = -2.5 + sin(Time.get_ticks_msec() * 0.012) * 0.45
	_state_timer -= delta
	if _state_timer <= 0.0:
		_arm_r.rotation.z = 0.0
		_pick_target()
		_state = "walk"


const DANCE_LINES: Array[String] = [
	"鑑定到好吃的，就要跳舞慶祝！",
	"心情好，來跳一段島嶼之舞～",
	"這是美食鑑定家的慶祝之舞！",
	"跟著海浪的節奏，一起搖擺吧！",
]


func _start_dance() -> void:
	_state = "dance"
	_state_timer = 6.5
	_dance_phase = 0.0
	_say(_dance_lines[_rng.randi() % _dance_lines.size()], 4.0)


func _do_dance(delta: float) -> void:
	_dance_phase += delta * 7.0
	var p := _dance_phase
	var beat := sin(p)
	var beat2 := sin(p * 0.5)
	# Bounce on the beat, sway hips, spin once in a while.
	_body.position.y = absf(beat) * 0.09
	_body.rotation.z = beat * 0.10
	_body.rotation.y = sin(p * 0.25) * 0.9
	# Arms up, waving alternately; occasional both-up cheer.
	_arm_l.rotation.z = 2.45 + sin(p) * 0.55
	_arm_r.rotation.z = -2.45 + cos(p) * 0.55
	_arm_l.rotation.x = sin(p * 0.5) * 0.5
	_arm_r.rotation.x = -sin(p * 0.5) * 0.5
	# Alternating little kicks and steps.
	_leg_l.rotation.x = maxf(0.0, beat) * 0.65
	_leg_r.rotation.x = maxf(0.0, -beat) * 0.65
	_head.rotation.z = beat2 * 0.18
	_head.rotation.y = beat * 0.22
	if _skirt: _skirt.rotation.z = beat * 0.14
	if _hair_back: _hair_back.rotation.x = 0.10 + absf(beat) * 0.08
	_state_timer -= delta
	if _state_timer <= 0.0:
		_body.rotation = Vector3.ZERO
		_body.position.y = 0.0
		_arm_l.rotation = Vector3(0, 0, -0.10)
		_arm_r.rotation = Vector3(0, 0, 0.10)
		_leg_l.rotation.x = 0.0
		_leg_r.rotation.x = 0.0
		_head.rotation = Vector3.ZERO
		if _skirt: _skirt.rotation.z = 0.0
		_pick_target()
		_state = "walk"


func _animate_walk() -> void:
	var s := sin(_walk_phase)
	_leg_l.rotation.x = s * 0.55
	_leg_r.rotation.x = -s * 0.55
	_arm_l.rotation.x = -s * 0.42
	_arm_r.rotation.x = s * 0.42
	_body.position.y = absf(cos(_walk_phase)) * 0.035
	if _skirt: _skirt.rotation.z = s * 0.045
	if _hair_back: _hair_back.rotation.x = 0.06 + cos(_walk_phase) * 0.03
	_head.rotation.y = sin(_walk_phase * 0.5) * 0.08


func _animate_idle(delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	_leg_l.rotation.x = lerpf(_leg_l.rotation.x, 0.0, delta * 6.0)
	_leg_r.rotation.x = lerpf(_leg_r.rotation.x, 0.0, delta * 6.0)
	if _state != "dance":
		_arm_l.rotation.x = sin(t * 1.4) * 0.05
	if _state != "wave" and _state != "dance":
		_arm_r.rotation.x = -sin(t * 1.4) * 0.05
	_body.position.y = sin(t * 1.8) * 0.008
	_head.rotation.y = sin(t * 0.45) * 0.35
	if _skirt: _skirt.rotation.z = sin(t * 1.1) * 0.015


func _update_player_interaction(delta: float) -> void:
	if _player == null:
		_player = _find_player()
		if _player == null:
			return
	var dist := global_position.distance_to(_player.global_position)
	var near := dist < GREET_RANGE
	if near and not _was_near:
		_face_player()
		_say(_greetings[_rng.randi() % _greetings.size()], 4.0)
		_state = "wave"
		_state_timer = 1.8
	_was_near = near
	if dist < CHAT_RANGE:
		_face_player()
		if Input.is_action_just_pressed("interact"):
			var pool: Array[String] = []
			pool.append_array(_daily)
			pool.append_array(_hints)
			_say(pool[_chat_index % pool.size()], 5.0)
			_chat_index += 1
	_ambient_timer -= delta
	if _ambient_timer <= 0.0:
		_ambient_timer = _rng.randf_range(15.0, 26.0)
		if dist < AMBIENT_RANGE and _bubble_timer <= 0.0:
			_say(_daily[_rng.randi() % _daily.size()], 4.0)


func _face_player() -> void:
	var to := _player.global_position - global_position
	if Vector2(to.x, to.z).length() > 0.1:
		rotation.y = atan2(-to.x, -to.z)


func _say(text: String, seconds: float) -> void:
	_bubble.text = text
	_bubble.visible = true
	_bubble_timer = seconds


func _update_bubble(delta: float) -> void:
	if _bubble_timer > 0.0:
		_bubble_timer -= delta
		if _bubble_timer <= 0.0:
			_bubble.visible = false


func _pick_target() -> void:
	_target = _waypoints[_rng.randi() % _waypoints.size()]


func _turn_toward(current: float, desired: float, max_step: float) -> float:
	var diff := wrapf(desired - current, -PI, PI)
	return current + clampf(diff, -max_step, max_step)


func _find_player() -> Node3D:
	var root := get_tree().current_scene
	if root == null:
		root = get_tree().root
	var found := root.find_child("Player", true, false)
	return found as Node3D


func _mat(color: Color, roughness: float = 0.85) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	return m


func _part(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3,
		scale_v: Vector3 = Vector3.ONE, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.scale = scale_v
	mi.rotation = rot
	parent.add_child(mi)
	return mi


func _sphere(r: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = 18
	m.rings = 10
	return m


func _capsule(r: float, h: float) -> CapsuleMesh:
	var m := CapsuleMesh.new()
	m.radius = r
	m.height = h
	m.radial_segments = 12
	return m


func _cylinder(top_r: float, bottom_r: float, h: float, segments: int = 20) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = top_r
	m.bottom_radius = bottom_r
	m.height = h
	m.radial_segments = segments
	return m


func _box(size: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = size
	return m


func _build_model() -> void:
	var skin := _mat(Color(1.0, 0.85, 0.74))
	var hair := _mat(Color(0.08, 0.07, 0.09), 0.65)
	var blouse := _mat(Color(0.97, 0.98, 1.0))
	var navy := _mat(Color(0.10, 0.13, 0.34))
	var white := _mat(Color(1.0, 1.0, 1.0))
	var black := _mat(Color(0.05, 0.05, 0.06), 0.5)
	var pink := _mat(Color(1.0, 0.62, 0.66))
	var bag_mat := _mat(Color(0.16, 0.16, 0.19), 0.6)

	_body = Node3D.new()
	add_child(_body)

	# Legs (pivot at hip), white socks, black loafers.
	for side in [-1.0, 1.0]:
		var leg := Node3D.new()
		leg.position = Vector3(0.085 * side, 0.84, 0.0)
		_body.add_child(leg)
		_part(leg, _capsule(0.062, 0.72), skin, Vector3(0, -0.36, 0))
		_part(leg, _cylinder(0.068, 0.068, 0.20), white, Vector3(0, -0.68, 0))
		_part(leg, _box(Vector3(0.095, 0.07, 0.23)), black, Vector3(0, -0.805, -0.035))
		if side < 0.0:
			_leg_l = leg
		else:
			_leg_r = leg

	# Navy pleated skirt (cone) + hem band.
	_skirt = _part(_body, _cylinder(0.155, 0.30, 0.36, 24), navy, Vector3(0, 0.93, 0))
	_part(_body, _cylinder(0.295, 0.305, 0.045, 24), _mat(Color(0.08, 0.10, 0.28)), Vector3(0, 0.765, 0))

	# White blouse torso + collar + buttons.
	_part(_body, _cylinder(0.165, 0.145, 0.44), blouse, Vector3(0, 1.26, 0))
	_part(_body, _cylinder(0.075, 0.13, 0.07), blouse, Vector3(0, 1.50, 0))
	for i in 3:
		_part(_body, _sphere(0.012), navy, Vector3(0, 1.38 - i * 0.11, -0.152))

	# Arms (pivot at shoulder), short white sleeves.
	for side in [-1.0, 1.0]:
		var arm := Node3D.new()
		arm.position = Vector3(0.205 * side, 1.42, 0.0)
		arm.rotation.z = 0.10 * side
		_body.add_child(arm)
		_part(arm, _cylinder(0.068, 0.062, 0.15), blouse, Vector3(0, -0.07, 0))
		_part(arm, _capsule(0.048, 0.40), skin, Vector3(0, -0.30, 0))
		_part(arm, _sphere(0.052), skin, Vector3(0, -0.52, 0))
		if side < 0.0:
			_arm_l = arm
		else:
			_arm_r = arm

	# Head: face, eyes, blush, smile, long black hair with bangs.
	_head = Node3D.new()
	_head.position = Vector3(0, 1.52, 0)
	_body.add_child(_head)
	_part(_head, _sphere(0.16), skin, Vector3(0, 0.12, 0))
	_part(_head, _sphere(0.019), black, Vector3(-0.056, 0.135, -0.146))
	_part(_head, _sphere(0.019), black, Vector3(0.056, 0.135, -0.146))
	_part(_head, _sphere(0.030), pink, Vector3(-0.095, 0.075, -0.125), Vector3(1, 0.7, 0.35))
	_part(_head, _sphere(0.030), pink, Vector3(0.095, 0.075, -0.125), Vector3(1, 0.7, 0.35))
	_part(_head, _sphere(0.020), _mat(Color(0.85, 0.42, 0.48)), Vector3(0, 0.045, -0.150), Vector3(1.3, 0.55, 0.4))
	# Hair cap + bangs + side strands.
	_part(_head, _sphere(0.176), hair, Vector3(0, 0.165, 0.028), Vector3(1.02, 1.04, 1.02))
	_part(_head, _sphere(0.168), hair, Vector3(0, 0.215, -0.052), Vector3(1.0, 0.72, 0.92))
	_part(_head, _capsule(0.046, 0.52), hair, Vector3(-0.158, -0.10, -0.015))
	_part(_head, _capsule(0.046, 0.52), hair, Vector3(0.158, -0.10, -0.015))
	# Long hair down the back.
	_hair_back = _part(_body, _capsule(0.155, 0.80), hair, Vector3(0, 1.24, 0.135), Vector3(1.12, 1.0, 0.55))

	# Shoulder bag with strap and a little plush charm.
	var bag := Node3D.new()
	bag.position = Vector3(0.27, 1.00, 0.03)
	_body.add_child(bag)
	_part(bag, _box(Vector3(0.27, 0.21, 0.09)), bag_mat, Vector3.ZERO)
	_part(bag, _box(Vector3(0.27, 0.07, 0.095)), _mat(Color(0.22, 0.22, 0.26), 0.6), Vector3(0, 0.075, 0))
	_part(_body, _box(Vector3(0.035, 0.62, 0.012)), bag_mat, Vector3(0.10, 1.30, -0.10), Vector3.ONE, Vector3(0, 0, 0.62))
	_part(bag, _sphere(0.045), _mat(Color(0.95, 0.88, 0.75)), Vector3(-0.06, -0.17, -0.03))
	_part(bag, _capsule(0.038, 0.11), _mat(Color(0.25, 0.38, 0.75)), Vector3(-0.06, -0.26, -0.03))


const QIUYING_WAYPOINTS: Array[Vector2] = [
	Vector2(-14, 26), Vector2(-20, 8), Vector2(-8, -4),
	Vector2(4, -16), Vector2(16, -26), Vector2(30, -20),
	Vector2(12, 8), Vector2(-2, 30), Vector2(-30, 38),
	Vector2(24, 14), Vector2(0, -30), Vector2(-24, -14),
]

const QIUYING_GREETINGS: Array[String] = [
	"你好，我是秋穎！這座島好適合拍照。",
	"嗨～你也來探索這座島嗎？",
	"見到你真好，剛剛的風景超美的。",
	"你好呀！今天的光線特別好呢。",
]

const QIUYING_DAILY: Array[String] = [
	"丸子頭綁好，探索起來最方便了。",
	"這裡的海天一色，怎麼拍都好看。",
	"我喜歡黑白配，簡單又耐看。",
	"森林裡的光影，像天然的濾鏡。",
	"走累了就坐下來，聽聽海浪聲。",
	"島上的雲朵形狀，每天都不一樣。",
	"白色寬褲走路很舒服，適合探險。",
	"夕陽的時候，整座島都是金色的。",
	"風吹過來的時候，頭髮會亂飛，哈哈。",
	"這裡安靜得只剩下鳥叫和海浪。",
	"每個轉角都有新風景，捨不得停下來。",
	"今天也要把島上的美景都記在心裡。",
	"神殿的石柱很有年代感，好有故事。",
	"沙灘上的腳印，是我們來過的證明。",
]

const QIUYING_HINTS: Array[String] = [
	"聽說三顆符文分別在海灘、森林和遺跡。",
	"神殿大門需要三顆符文才能開啟喔。",
	"發光的碎片記錄著這座島以前的故事。",
	"迷路的時候，看任務卡的方向提示。",
	"遺跡那邊的石牆，紋路很值得細看。",
	"森林深處的光之符文，晚上最明顯。",
	"探索前記得存檔，進度才不會不見。",
	"站在高處，整座島的形狀一覽無遺。",
]

const QIUYING_DANCE: Array[String] = [
	"風景太美，忍不住跳一段！",
	"跟著海風的節奏，一起搖擺～",
	"心情好到想轉圈圈！",
	"這是秋穎的島嶼之舞！",
]


## 秋穎: high messy bun, black long-sleeve top with choker,
## white wide-leg pants with black buttons.
func _build_model_qiuying() -> void:
	var skin := _mat(Color(1.0, 0.87, 0.78))
	var hair := _mat(Color(0.10, 0.08, 0.09), 0.6)
	var black_top := _mat(Color(0.07, 0.07, 0.09), 0.75)
	var white_pants := _mat(Color(0.96, 0.95, 0.92))
	var black := _mat(Color(0.05, 0.05, 0.06), 0.5)
	var pink := _mat(Color(1.0, 0.62, 0.66))
	var silver := _mat(Color(0.85, 0.87, 0.90), 0.35)

	_body = Node3D.new()
	add_child(_body)

	# White wide-leg pants (pivot at hip) + black shoes.
	for side in [-1.0, 1.0]:
		var leg := Node3D.new()
		leg.position = Vector3(0.095 * side, 0.92, 0.0)
		_body.add_child(leg)
		_part(leg, _cylinder(0.105, 0.135, 0.84), white_pants, Vector3(0, -0.42, 0))
		_part(leg, _box(Vector3(0.10, 0.07, 0.24)), black, Vector3(0, -0.885, -0.04))
		if side < 0.0:
			_leg_l = leg
		else:
			_leg_r = leg
	# Waistband + black buttons down the front.
	_part(_body, _cylinder(0.185, 0.195, 0.14), white_pants, Vector3(0, 0.97, 0))
	for i in 4:
		_part(_body, _sphere(0.018), black, Vector3(0, 1.00 - i * 0.055, -0.188))
	_part(_body, _sphere(0.020), black, Vector3(-0.13, 1.02, -0.145))
	_part(_body, _sphere(0.020), black, Vector3(0.13, 1.02, -0.145))

	# Black long-sleeve top + skin band + choker with studs.
	_part(_body, _cylinder(0.165, 0.15, 0.40), black_top, Vector3(0, 1.24, 0))
	_part(_body, _cylinder(0.13, 0.15, 0.09), skin, Vector3(0, 1.465, 0))
	_part(_body, _cylinder(0.085, 0.085, 0.055), black, Vector3(0, 1.545, 0))
	for i in 7:
		var a := -0.9 + i * 0.3
		_part(_body, _sphere(0.011), silver, Vector3(sin(a) * 0.088, 1.545, -cos(a) * 0.088))

	# Arms in black sleeves (pivot at shoulder).
	for side in [-1.0, 1.0]:
		var arm := Node3D.new()
		arm.position = Vector3(0.205 * side, 1.40, 0.0)
		arm.rotation.z = 0.10 * side
		_body.add_child(arm)
		_part(arm, _capsule(0.055, 0.52), black_top, Vector3(0, -0.26, 0))
		_part(arm, _sphere(0.052), skin, Vector3(0, -0.55, 0))
		if side < 0.0:
			_arm_l = arm
		else:
			_arm_r = arm

	# Head: face, red lips, high messy bun, wispy strands.
	_head = Node3D.new()
	_head.position = Vector3(0, 1.54, 0)
	_body.add_child(_head)
	_part(_head, _sphere(0.155), skin, Vector3(0, 0.12, 0))
	_part(_head, _sphere(0.019), black, Vector3(-0.054, 0.135, -0.141))
	_part(_head, _sphere(0.019), black, Vector3(0.054, 0.135, -0.141))
	_part(_head, _sphere(0.028), pink, Vector3(-0.092, 0.075, -0.120), Vector3(1, 0.7, 0.35))
	_part(_head, _sphere(0.028), pink, Vector3(0.092, 0.075, -0.120), Vector3(1, 0.7, 0.35))
	_part(_head, _sphere(0.020), _mat(Color(0.82, 0.25, 0.32)), Vector3(0, 0.045, -0.145), Vector3(1.3, 0.55, 0.4))
	_part(_head, _sphere(0.170), hair, Vector3(0, 0.175, 0.035), Vector3(1.0, 1.0, 1.0))
	_part(_head, _sphere(0.115), hair, Vector3(0, 0.345, 0.045), Vector3(1.05, 0.95, 1.05))
	_part(_head, _sphere(0.075), hair, Vector3(0.05, 0.40, 0.02))
	_part(_head, _capsule(0.030, 0.30), hair, Vector3(-0.145, -0.02, -0.03))
	_part(_head, _capsule(0.030, 0.30), hair, Vector3(0.145, -0.02, -0.03))
	_hair_back = _part(_body, _capsule(0.10, 0.30), hair, Vector3(0, 1.52, 0.12), Vector3(1.1, 1.0, 0.6))


func _build_labels() -> void:
	var name_label := Label3D.new()
	name_label.text = _display_name
	name_label.position = Vector3(0, 2.02, 0)
	name_label.font_size = 38
	name_label.pixel_size = 0.004
	name_label.modulate = Color(1.0, 0.95, 0.80)
	name_label.outline_size = 12
	name_label.outline_modulate = Color(0.10, 0.12, 0.25, 0.9)
	name_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	name_label.no_depth_test = true
	add_child(name_label)

	_bubble = Label3D.new()
	_bubble.position = Vector3(0, 2.44, 0)
	_bubble.font_size = 40
	_bubble.pixel_size = 0.0042
	_bubble.width = 720.0
	_bubble.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bubble.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bubble.modulate = Color(1, 1, 1)
	_bubble.outline_size = 14
	_bubble.outline_modulate = Color(0.08, 0.14, 0.30, 0.92)
	_bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_bubble.no_depth_test = true
	_bubble.visible = false
	add_child(_bubble)
