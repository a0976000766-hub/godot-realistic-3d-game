extends SceneTree
## NPC checks: exists in island, model built, wanders, talks.

func _init() -> void:
	var island: PackedScene = load("res://scenes/island.tscn")
	var inst: Node = island.instantiate()
	root.add_child(inst)
	await process_frame
	await process_frame
	var npc: Node3D = inst.get_node_or_null("NpcGirl")
	var ok := true
	if npc == null:
		print("FAIL: NpcGirl missing")
		ok = false
	else:
		var meshes := 0
		var labels := 0
		var stack: Array[Node] = [npc]
		while not stack.is_empty():
			var n: Node = stack.pop_back()
			if n is MeshInstance3D:
				meshes += 1
			if n is Label3D:
				labels += 1
			for c in n.get_children():
				stack.append(c)
		print("npc meshes=", meshes, " labels=", labels, " pos=", npc.position)
		if meshes < 20 or labels != 2:
			ok = false
		# Force a walk step and a line of dialogue.
		npc._target = Vector2(0, 0)
		npc._state = "walk"
		var before: Vector3 = npc.position
		for i in 30:
			npc._process(0.05)
		print("moved=", before.distance_to(npc.position))
		if before.distance_to(npc.position) < 0.5:
			ok = false
		npc._start_dance()
		for i in 40:
			npc._process(0.05)
		if absf(npc._arm_l.rotation.z) < 1.0:
			ok = false
		npc._say("鑑定完畢！這顆椰子甜度清爽，我給 92 分。", 4.0)
		if not npc._bubble.visible or npc._bubble.text.is_empty():
			ok = false
		# Terrain height sanity at spawn.
		var h: float = npc.terrain_height(-37.0, 43.0)
		print("spawn height=", h)
		if h < 0.0 or h > 3.0:
			ok = false
	var qy: Node3D = inst.get_node_or_null("NpcQiuying")
	if qy == null:
		print("FAIL: NpcQiuying missing")
		ok = false
	else:
		print("qiuying name=", qy._display_name, " pos=", qy.position)
		if qy._display_name != "秋穎":
			ok = false
		qy._target = Vector2(0, 0)
		qy._state = "walk"
		var qbefore: Vector3 = qy.position
		for i in 30:
			qy._process(0.05)
		if qbefore.distance_to(qy.position) < 0.5:
			ok = false
		qy._start_dance()
		for i in 40:
			qy._process(0.05)
		if absf(qy._arm_l.rotation.z) < 1.0:
			ok = false
	print("PASS: npc girl exists, model, wander, dialogue" if ok else "FAIL: npc checks")
	quit()
