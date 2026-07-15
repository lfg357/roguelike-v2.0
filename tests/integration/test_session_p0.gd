extends SceneTree

const MAIN_SCENE := "res://content/bootstrap/Main.tscn"

var failures: Array[String] = []


func _init() -> void:
	await _check_session_flow()
	_finish()


func _check_session_flow() -> void:
	var packed: PackedScene = load(MAIN_SCENE)
	if packed == null:
		failures.append("TEST-SESSION-NAV-001 failed: Main scene missing.")
		return
	var instance: Node = packed.instantiate()
	root.add_child(instance)
	await process_frame
	var runtime := instance.get_node_or_null("P0DungeonRuntime")
	if runtime == null:
		failures.append("TEST-SESSION-NAV-001 failed: runtime missing.")
		instance.queue_free()
		return
	var start_summary: Dictionary = runtime.get_session_summary()
	if start_summary.get("current_type", "") != "START":
		failures.append("TEST-SESSION-NAV-001 failed: session did not start at START.")
	if runtime.get_available_exits().is_empty():
		failures.append("TEST-SESSION-NAV-001 failed: START has no exits.")

	var path := _find_path(runtime.layout, runtime.layout["start_id"], runtime.layout["boss_id"])
	if path.is_empty():
		failures.append("TEST-SESSION-BOSS-003 failed: no path to Boss.")
		instance.queue_free()
		return

	for index in range(1, path.size()):
		runtime.confirm_current_room()
		await process_frame
		if not runtime.move_to_node(path[index]):
			failures.append("TEST-SESSION-NAV-001 failed: could not move to %s." % path[index])
			break
		await process_frame
		var summary: Dictionary = runtime.get_session_summary()
		if summary.get("current_node_id", "") != path[index]:
			failures.append("TEST-SESSION-NAV-001 failed: current node summary mismatch.")
		if summary.get("current_type", "") in ["MONSTER", "ELITE"]:
			if runtime.active_room == null or not runtime.active_room.has_method("is_locked"):
				failures.append("TEST-SESSION-ROOM-002 failed: combat room did not instantiate.")
			elif not runtime.active_room.is_locked():
				failures.append("TEST-SESSION-ROOM-002 failed: combat room did not lock on entry.")

	if runtime.get_current_node().get("type", "") != "BOSS":
		failures.append("TEST-SESSION-BOSS-003 failed: path did not end at Boss.")
	else:
		if runtime.active_room == null or runtime.active_room.name != "TutorialBossRoom":
			failures.append("TEST-SESSION-BOSS-003 failed: Boss room did not instantiate.")
		runtime.confirm_current_room()
		await process_frame
		var final_summary: Dictionary = runtime.get_session_summary()
		var settlement: Dictionary = final_summary.get("settlement", {})
		if final_summary.get("state", "") != "settlement":
			failures.append("TEST-SESSION-SETTLEMENT-004 failed: runtime did not enter settlement state.")
		if not bool(settlement.get("cleared", false)) or int(settlement.get("stone_reward", 0)) != 80:
			failures.append("TEST-SESSION-SETTLEMENT-004 failed: settlement payload invalid.")
		if int(final_summary.get("visited_count", 0)) < path.size():
			failures.append("TEST-SESSION-NAV-001 failed: visited count did not cover path.")

	if runtime.get_session_summary().get("state", "") == "settlement":
		print("TEST-SESSION-BLOCKERS-005 INFO: Save, performance soak, and Playtest remain outside this session skeleton.")
	instance.queue_free()


func _find_path(layout: Dictionary, start_id: String, boss_id: String) -> Array[String]:
	var queue: Array[String] = [start_id]
	var previous := {start_id: ""}
	while not queue.is_empty():
		var id: String = queue.pop_front()
		if id == boss_id:
			break
		for next_id in layout["edges"].get(id, []):
			if not previous.has(next_id):
				previous[next_id] = id
				queue.append(next_id)
	if not previous.has(boss_id):
		return []
	var path: Array[String] = []
	var cursor := boss_id
	while cursor != "":
		path.push_front(cursor)
		cursor = previous[cursor]
	return path


func _finish() -> void:
	if failures.is_empty():
		print("TEST-SESSION-NAV-001 PASS")
		print("TEST-SESSION-ROOM-002 PASS")
		print("TEST-SESSION-BOSS-003 PASS")
		print("TEST-SESSION-SETTLEMENT-004 PASS")
		print("TEST-SESSION-BLOCKERS-005 PASS")
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		quit(1)
