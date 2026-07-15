extends SceneTree

const SaveManagerScript := preload("res://core/save/save_manager.gd")
const MAIN_SCENE := "res://content/bootstrap/Main.tscn"
const SAVE_PATH := "user://test_p0_session_save.json"

var failures: Array[String] = []


func _init() -> void:
	_cleanup()
	await _check_empty_save()
	await _check_write_read_and_backup()
	await _check_session_runtime_restore()
	_cleanup()
	_finish()


func _check_empty_save() -> void:
	var manager: RefCounted = SaveManagerScript.new()
	var loaded: Dictionary = manager.load_session(SAVE_PATH)
	if loaded.get("status", "") != "EMPTY":
		failures.append("TEST-SAVE-EMPTY-001 failed: missing save should return EMPTY.")


func _check_write_read_and_backup() -> void:
	var manager: RefCounted = SaveManagerScript.new()
	var first_summary := _make_summary("node_0_0", ["node_0_0"], [])
	var first_save: Dictionary = manager.save_session(first_summary, SAVE_PATH)
	if first_save.get("status", "") != "PASS":
		failures.append("TEST-SAVE-WRITE-002 failed: first save did not pass.")
	var first_load: Dictionary = manager.load_session(SAVE_PATH)
	if first_load.get("status", "") != "PASS":
		failures.append("TEST-SAVE-READ-003 failed: first load did not pass.")
	elif first_load.get("payload", {}).get("session", {}).get("current_node_id", "") != "node_0_0":
		failures.append("TEST-SAVE-READ-003 failed: loaded node mismatch.")

	var second_summary := _make_summary("node_1_0", ["node_0_0", "node_1_0"], ["node_0_0"])
	var second_save: Dictionary = manager.save_session(second_summary, SAVE_PATH)
	if second_save.get("status", "") != "PASS":
		failures.append("TEST-SAVE-ATOMIC-004 failed: second save did not pass.")
	if not FileAccess.file_exists("%s.bak" % SAVE_PATH):
		failures.append("TEST-SAVE-ATOMIC-004 failed: backup was not created.")

	var corrupt := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	corrupt.store_string("{not valid json")
	corrupt.close()
	var recovered: Dictionary = manager.load_session(SAVE_PATH)
	if recovered.get("status", "") != "RECOVERED":
		failures.append("TEST-SAVE-CORRUPT-005 failed: corrupt active save did not recover from backup.")


func _check_session_runtime_restore() -> void:
	_cleanup()
	var packed: PackedScene = load(MAIN_SCENE)
	if packed == null:
		failures.append("TEST-SAVE-SESSION-006 failed: Main scene missing.")
		return
	var instance: Node = packed.instantiate()
	root.add_child(instance)
	await process_frame
	var runtime := instance.get_node_or_null("P0DungeonRuntime")
	if runtime == null:
		failures.append("TEST-SAVE-SESSION-006 failed: runtime missing.")
		instance.queue_free()
		return
	runtime.set_save_path(SAVE_PATH)
	var target_id := ""
	for node_id in runtime.get_available_exits():
		target_id = node_id
		break
	if target_id.is_empty():
		failures.append("TEST-SAVE-SESSION-006 failed: no exit to persist.")
	else:
		runtime.confirm_current_room()
		await process_frame
		if not runtime.move_to_node(target_id):
			failures.append("TEST-SAVE-SESSION-006 failed: could not move to target node.")
		var saved: Dictionary = runtime.save_current_session()
		if saved.get("status", "") != "PASS":
			failures.append("TEST-SAVE-SESSION-006 failed: runtime save did not pass.")
	instance.queue_free()

	var restore_instance: Node = packed.instantiate()
	root.add_child(restore_instance)
	await process_frame
	var restored := restore_instance.get_node_or_null("P0DungeonRuntime")
	if restored == null:
		failures.append("TEST-SAVE-SESSION-006 failed: restore runtime missing.")
	else:
		restored.set_save_path(SAVE_PATH)
		var loaded: Dictionary = restored.load_saved_session()
		if not (loaded.get("status", "") in ["PASS", "RECOVERED"]):
			failures.append("TEST-SAVE-SESSION-006 failed: runtime load did not pass.")
		elif restored.get_session_summary().get("current_node_id", "") != target_id:
			failures.append("TEST-SAVE-SESSION-006 failed: restored node mismatch.")
	restore_instance.queue_free()


func _make_summary(current_node_id: String, visited: Array[String], cleared: Array[String]) -> Dictionary:
	return {
		"seed": "P0_DUNGEON_SEED_001",
		"state": "exploring",
		"current_node_id": current_node_id,
		"current_type": "MONSTER",
		"visited_node_ids": visited,
		"cleared_node_ids": cleared,
		"visited_count": visited.size(),
		"cleared_count": cleared.size(),
		"settlement": {},
	}


func _cleanup() -> void:
	for path in [SAVE_PATH, "%s.tmp" % SAVE_PATH, "%s.bak" % SAVE_PATH]:
		var absolute := ProjectSettings.globalize_path(path)
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(absolute)


func _finish() -> void:
	if failures.is_empty():
		print("TEST-SAVE-EMPTY-001 PASS")
		print("TEST-SAVE-WRITE-002 PASS")
		print("TEST-SAVE-READ-003 PASS")
		print("TEST-SAVE-ATOMIC-004 PASS")
		print("TEST-SAVE-CORRUPT-005 PASS")
		print("TEST-SAVE-SESSION-006 PASS")
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		quit(1)
