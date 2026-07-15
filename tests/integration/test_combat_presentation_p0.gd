extends SceneTree

const MAIN_SCENE := "res://content/bootstrap/Main.tscn"

var failures: Array[String] = []


func _init() -> void:
	await _check_combat_presentation()
	_finish()


func _check_combat_presentation() -> void:
	var packed: PackedScene = load(MAIN_SCENE)
	if packed == null:
		failures.append("TEST-PRESENTATION-ARENA-001 failed: Main scene missing.")
		return
	var instance: Node = packed.instantiate()
	root.add_child(instance)
	await process_frame
	var runtime := instance.get_node_or_null("P0DungeonRuntime")
	if runtime == null:
		failures.append("TEST-PRESENTATION-ARENA-001 failed: runtime missing.")
		instance.queue_free()
		return

	var hud := runtime.get_node_or_null("PlayableHUD")
	if hud == null or hud.get_node_or_null("SidePanel") == null:
		failures.append("TEST-PRESENTATION-LAYOUT-005 failed: side HUD panel missing.")
	if runtime.get_node_or_null("PlayableHUD/DungeonMap/MapBacking") == null:
		failures.append("TEST-PRESENTATION-LAYOUT-005 failed: compact map backing missing.")

	var combat_path := _find_path_to_type(runtime.layout, runtime.layout["start_id"], ["MONSTER", "ELITE"])
	if combat_path.is_empty():
		failures.append("TEST-PRESENTATION-ARENA-001 failed: no combat path.")
		instance.queue_free()
		return
	await _walk_path(runtime, combat_path)
	var room: Node = runtime.active_room
	if room == null or not room.has_method("get_presentation_snapshot"):
		failures.append("TEST-PRESENTATION-ARENA-001 failed: combat room presentation snapshot missing.")
		instance.queue_free()
		return
	if absf(room.position.x) > 260.0 or absf(room.position.y) > 180.0:
		failures.append("TEST-PRESENTATION-LAYOUT-005 failed: combat room is offset outside the camera-safe world frame at %s." % room.position)
	var before: Dictionary = room.get_presentation_snapshot()
	if int(before.get("alive_enemies", 0)) <= 0:
		failures.append("TEST-PRESENTATION-ENEMY-HP-004 failed: combat room has no alive enemies before attack.")
	if str(before.get("message", "")).is_empty():
		failures.append("TEST-PRESENTATION-ARENA-001 failed: room message missing.")

	runtime.confirm_current_room()
	var after: Dictionary = room.get_presentation_snapshot()
	if int(after.get("slash_effects", 0)) <= 0:
		failures.append("TEST-PRESENTATION-SLASH-002 failed: slash feedback was not spawned.")
	if int(after.get("impact_effects", 0)) <= 0:
		failures.append("TEST-PRESENTATION-IMPACT-003 failed: impact feedback was not spawned.")
	if int(after.get("floating_texts", 0)) <= 0:
		failures.append("TEST-PRESENTATION-IMPACT-003 failed: floating damage text was not spawned.")
	if str(after.get("state", "")) != "cleared":
		failures.append("TEST-PRESENTATION-ENEMY-HP-004 failed: room did not enter cleared state.")
	if not str(after.get("message", "")).contains("Room clear"):
		failures.append("TEST-PRESENTATION-BLOCKER-006 failed: clear-state presentation message missing.")

	var playable_status: Dictionary = runtime.get_playable_status()
	if not str(playable_status.get("exit_hint", "")).contains("可用出口"):
		failures.append("TEST-PRESENTATION-BLOCKER-006 failed: exit hint did not update after combat clear.")

	instance.queue_free()


func _walk_path(runtime: Node, path: Array[String]) -> void:
	for index in range(1, path.size()):
		if not runtime.can_leave_current_room():
			runtime.confirm_current_room()
			await process_frame
		if not runtime.move_to_node(path[index]):
			failures.append("TEST-PRESENTATION-LAYOUT-005 failed: could not move to %s." % path[index])
			return
		await process_frame


func _find_path_to_type(layout: Dictionary, start_id: String, target_types: Array[String]) -> Array[String]:
	var queue: Array[String] = [start_id]
	var previous := {start_id: ""}
	var target_id := ""
	while not queue.is_empty():
		var id: String = queue.pop_front()
		var node: Dictionary = layout["nodes"].get(id, {})
		if id != start_id and target_types.has(str(node.get("type", ""))):
			target_id = id
			break
		for next_id in layout["edges"].get(id, []):
			if not previous.has(next_id):
				previous[next_id] = id
				queue.append(next_id)
	if target_id == "":
		return []
	var path: Array[String] = []
	var cursor := target_id
	while cursor != "":
		path.push_front(cursor)
		cursor = previous[cursor]
	return path


func _finish() -> void:
	if failures.is_empty():
		print("TEST-PRESENTATION-ARENA-001 PASS")
		print("TEST-PRESENTATION-SLASH-002 PASS")
		print("TEST-PRESENTATION-IMPACT-003 PASS")
		print("TEST-PRESENTATION-ENEMY-HP-004 PASS")
		print("TEST-PRESENTATION-LAYOUT-005 PASS")
		print("TEST-PRESENTATION-BLOCKER-006 PASS")
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		quit(1)
