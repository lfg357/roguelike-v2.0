extends SceneTree

const MAIN_SCENE := "res://content/bootstrap/Main.tscn"

var failures: Array[String] = []


func _init() -> void:
	await _check_playable_ux()
	_finish()


func _check_playable_ux() -> void:
	var packed: PackedScene = load(MAIN_SCENE)
	if packed == null:
		failures.append("TEST-UX-HUD-001 failed: Main scene missing.")
		return
	var instance: Node = packed.instantiate()
	root.add_child(instance)
	await process_frame
	var runtime := instance.get_node_or_null("P0DungeonRuntime")
	if runtime == null:
		failures.append("TEST-UX-HUD-001 failed: runtime missing.")
		instance.queue_free()
		return

	var hud := runtime.get_node_or_null("PlayableHUD")
	if hud == null:
		failures.append("TEST-UX-HUD-001 failed: PlayableHUD missing.")
	else:
		for label_name in ["ObjectiveLabel", "ControlsLabel", "RoomStateLabel", "ExitHintLabel", "CombatLogLabel"]:
			if hud.get_node_or_null(label_name) == null:
				failures.append("TEST-UX-HUD-001 failed: %s missing." % label_name)

	var initial_status: Dictionary = runtime.get_playable_status()
	if not str(initial_status.get("controls", "")).contains("J"):
		failures.append("TEST-UX-HUD-001 failed: attack/confirm control hint missing.")
	if not str(initial_status.get("exit_hint", "")).contains("Open exits"):
		failures.append("TEST-UX-ROOM-GUIDE-004 failed: START exit hint missing.")

	var combat_path := _find_path_to_type(runtime.layout, runtime.layout["start_id"], ["MONSTER", "ELITE"])
	if combat_path.is_empty():
		failures.append("TEST-UX-ATTACK-002 failed: no combat room path found.")
		instance.queue_free()
		return
	await _walk_path(runtime, combat_path)
	var combat_status: Dictionary = runtime.get_playable_status()
	if not str(combat_status.get("room_state", "")).contains("Enemies alive"):
		failures.append("TEST-UX-ENEMY-FEEDBACK-003 failed: enemy count feedback missing.")
	if not str(combat_status.get("exit_hint", "")).contains("Exit locked"):
		failures.append("TEST-UX-ROOM-GUIDE-004 failed: locked exit hint missing before combat clear.")

	runtime.confirm_current_room()
	await process_frame
	var cleared_status: Dictionary = runtime.get_playable_status()
	if not str(cleared_status.get("combat_log", "")).contains("Attack confirmed"):
		failures.append("TEST-UX-ATTACK-002 failed: attack confirmation log missing.")
	if not str(cleared_status.get("room_state", "")).contains("Door: open"):
		failures.append("TEST-UX-ENEMY-FEEDBACK-003 failed: door-open feedback missing after enemy clear.")
	if not str(cleared_status.get("exit_hint", "")).contains("Open exits"):
		failures.append("TEST-UX-ROOM-GUIDE-004 failed: exit hint missing after clear.")

	var boss_path := _find_path(runtime.layout, runtime.current_node_id, runtime.layout["boss_id"])
	if boss_path.is_empty():
		failures.append("TEST-UX-BOSS-SETTLEMENT-005 failed: no path to Boss from current room.")
		instance.queue_free()
		return
	await _walk_path(runtime, boss_path)
	if runtime.get_current_node().get("type", "") != "BOSS":
		failures.append("TEST-UX-BOSS-SETTLEMENT-005 failed: path did not end at Boss.")
	else:
		var boss_status: Dictionary = runtime.get_playable_status()
		if not str(boss_status.get("objective", "")).contains("Tutorial Boss"):
			failures.append("TEST-UX-BOSS-SETTLEMENT-005 failed: boss objective text missing.")
		runtime.confirm_current_room()
		await process_frame
		var settlement_status: Dictionary = runtime.get_playable_status()
		if not str(settlement_status.get("objective", "")).contains("Stage Clear"):
			failures.append("TEST-UX-BOSS-SETTLEMENT-005 failed: settlement objective missing.")
		if not str(settlement_status.get("room_state", "")).contains("Stone +80"):
			failures.append("TEST-UX-BOSS-SETTLEMENT-005 failed: settlement reward feedback missing.")
		if not str(settlement_status.get("exit_hint", "")).contains("Playtest scoring"):
			failures.append("TEST-UX-PLAYTEST-BLOCKER-006 failed: P0 Gate blocker text missing.")

	instance.queue_free()


func _walk_path(runtime: Node, path: Array[String]) -> void:
	for index in range(1, path.size()):
		if not runtime.can_leave_current_room():
			runtime.confirm_current_room()
			await process_frame
		if not runtime.move_to_node(path[index]):
			failures.append("TEST-UX-ROOM-GUIDE-004 failed: could not move to %s." % path[index])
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
	return _reconstruct_path(previous, target_id)


func _find_path(layout: Dictionary, start_id: String, target_id: String) -> Array[String]:
	var queue: Array[String] = [start_id]
	var previous := {start_id: ""}
	while not queue.is_empty():
		var id: String = queue.pop_front()
		if id == target_id:
			break
		for next_id in layout["edges"].get(id, []):
			if not previous.has(next_id):
				previous[next_id] = id
				queue.append(next_id)
	if not previous.has(target_id):
		return []
	return _reconstruct_path(previous, target_id)


func _reconstruct_path(previous: Dictionary, target_id: String) -> Array[String]:
	var path: Array[String] = []
	var cursor := target_id
	while cursor != "":
		path.push_front(cursor)
		cursor = previous[cursor]
	return path


func _finish() -> void:
	if failures.is_empty():
		print("TEST-UX-HUD-001 PASS")
		print("TEST-UX-ATTACK-002 PASS")
		print("TEST-UX-ENEMY-FEEDBACK-003 PASS")
		print("TEST-UX-ROOM-GUIDE-004 PASS")
		print("TEST-UX-BOSS-SETTLEMENT-005 PASS")
		print("TEST-UX-PLAYTEST-BLOCKER-006 PASS")
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		quit(1)
