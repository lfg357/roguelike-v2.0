extends SceneTree

const DataRegistryScript := preload("res://core/registry/data_registry.gd")
const BOSS_SCENE := "res://gameplay/bosses/TutorialBossRoom.tscn"
const MAIN_SCENE := "res://content/bootstrap/Main.tscn"

var failures: Array[String] = []


func _init() -> void:
	_check_boss_data()
	await _check_boss_scene_and_flow()
	await _check_runtime_entry()

	if failures.is_empty():
		print("TEST-BOSS-DATA-001 PASS")
		print("TEST-BOSS-SCENE-002 PASS")
		print("TEST-BOSS-PHASE-003 PASS")
		print("TEST-BOSS-DEFEAT-SETTLEMENT-004 PASS")
		print("TEST-BOSS-RUNTIME-ENTRY-005 PASS")
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		quit(1)


func _check_boss_data() -> void:
	var registry: RefCounted = DataRegistryScript.new()
	if not registry.load_from_path():
		failures.append("TEST-BOSS-DATA-001 failed: registry could not load.")
		return
	var record: Dictionary = registry.get_record("boss_jinjia_general_p0")
	if record.is_empty() or record.get("schema", "") != "EnemyData":
		failures.append("TEST-BOSS-DATA-001 failed: boss record missing or wrong schema.")
		return
	if record.get("tier", "") != "Boss":
		failures.append("TEST-BOSS-DATA-001 failed: tier must be Boss.")
	if int(record.get("max_hp", 0)) + int(record.get("shield_hp", 0)) != 800:
		failures.append("TEST-BOSS-DATA-001 failed: P0 Boss EHP should be 800.")
	if float(record.get("telegraph_min", 0.0)) < 0.8:
		failures.append("TEST-BOSS-DATA-001 failed: telegraph is too short.")
	if int(record.get("stone_drop", 0)) != 80:
		failures.append("TEST-BOSS-DATA-001 failed: stone reward should be 80.")


func _check_boss_scene_and_flow() -> void:
	var packed: PackedScene = load(BOSS_SCENE)
	if packed == null:
		failures.append("TEST-BOSS-SCENE-002 failed: scene missing.")
		return
	var boss: Node = packed.instantiate()
	root.add_child(boss)
	await process_frame
	if boss.boss_data.is_empty() or boss.get_phase() != "phase_1":
		failures.append("TEST-BOSS-SCENE-002 failed: boss did not start phase 1.")
	boss.apply_player_damage(475.0)
	if boss.get_phase() != "phase_2":
		failures.append("TEST-BOSS-PHASE-003 failed: boss did not enter phase 2 below half HP.")
	var settlement: Dictionary = boss.force_defeat_for_test()
	if boss.get_phase() != "defeated":
		failures.append("TEST-BOSS-DEFEAT-SETTLEMENT-004 failed: boss did not enter defeated state.")
	if not bool(settlement.get("cleared", false)) or int(settlement.get("stone_reward", 0)) != 80:
		failures.append("TEST-BOSS-DEFEAT-SETTLEMENT-004 failed: settlement payload invalid.")
	if boss.get_node_or_null("UILayer/SettlementPanel") == null or not boss.get_node("UILayer/SettlementPanel").visible:
		failures.append("TEST-BOSS-DEFEAT-SETTLEMENT-004 failed: settlement panel not visible.")
	boss.queue_free()


func _check_runtime_entry() -> void:
	var packed: PackedScene = load(MAIN_SCENE)
	if packed == null:
		failures.append("TEST-BOSS-RUNTIME-ENTRY-005 failed: Main scene missing.")
		return
	var instance: Node = packed.instantiate()
	root.add_child(instance)
	await process_frame
	var runtime := instance.get_node_or_null("P0DungeonRuntime")
	if runtime == null:
		failures.append("TEST-BOSS-RUNTIME-ENTRY-005 failed: runtime missing.")
	else:
		var path := _find_path(runtime.layout, runtime.layout["start_id"], runtime.layout["boss_id"])
		if path.is_empty():
			failures.append("TEST-BOSS-RUNTIME-ENTRY-005 failed: no path to Boss node.")
		for index in range(1, path.size()):
			runtime.confirm_current_room()
			await process_frame
			if not runtime.move_to_node(path[index]):
				failures.append("TEST-BOSS-RUNTIME-ENTRY-005 failed: could not move to %s." % path[index])
				break
			await process_frame
		if runtime.active_room == null or runtime.active_room.name != "TutorialBossRoom":
			failures.append("TEST-BOSS-RUNTIME-ENTRY-005 failed: Boss node did not instantiate TutorialBossRoom.")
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
