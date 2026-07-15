extends SceneTree

const ROOM_SCENE := "res://gameplay/rooms/SingleCombatRoom.tscn"
const DataRegistryScript := preload("res://core/registry/data_registry.gd")

var failures: Array[String] = []


func _init() -> void:
	await _check_room_data()
	await _check_room_scene_flow()
	_finish()


func _check_room_data() -> void:
	var registry: RefCounted = DataRegistryScript.new()
	if not registry.load_from_path():
		failures.append("TEST-ROOM-DATA-001 failed: data registry did not load.")
		return
	var room: Dictionary = registry.get_record("room_p0_single_combat_001")
	if room.is_empty():
		failures.append("TEST-ROOM-DATA-001 failed: missing room_p0_single_combat_001.")
		return
	if room.get("schema", "") != "RoomData":
		failures.append("TEST-ROOM-DATA-001 failed: room schema mismatch.")
	if room.get("room_type", "") != "MONSTER":
		failures.append("TEST-ROOM-DATA-001 failed: room_type mismatch.")
	if room.get("enemy_pool", []).size() != 3:
		failures.append("TEST-ROOM-DATA-001 failed: enemy pool should contain 3 enemies.")
	for enemy_id in room.get("enemy_pool", []):
		if not registry.has_record(str(enemy_id)):
			failures.append("TEST-ROOM-DATA-001 failed: missing enemy reference %s." % enemy_id)


func _check_room_scene_flow() -> void:
	var packed := load(ROOM_SCENE)
	if packed == null or not packed is PackedScene:
		failures.append("TEST-ROOM-SCENE-002 failed: room scene not loadable.")
		return
	var room: Node = packed.instantiate()
	root.add_child(room)
	await room.ready
	if room.get_node_or_null("SpawnRoot/PlayerSpawn") == null:
		failures.append("TEST-ROOM-SCENE-002 failed: PlayerSpawn missing.")
	if room.get_node_or_null("SpawnRoot/EnemySpawns/EnemySpawn1") == null:
		failures.append("TEST-ROOM-SCENE-002 failed: EnemySpawn1 missing.")
	if room.get_node_or_null("RoomBoundary/ExitDoor") == null:
		failures.append("TEST-ROOM-SCENE-002 failed: ExitDoor missing.")
	if room.get_node_or_null("RoomBoundary/WallTop") == null or room.get_node_or_null("RoomBoundary/WallLeft") == null:
		failures.append("TEST-ROOM-SCENE-002 failed: physical arena walls missing.")
	room.configure_exits([Vector2i.RIGHT])
	room.enter_room()
	await process_frame
	if not room.is_locked():
		failures.append("TEST-ROOM-LOCK-003 failed: room did not lock on enter.")
	if int(room.spawned_enemies.size()) != 3:
		failures.append("TEST-ROOM-SPAWN-CLEAR-004 failed: room did not spawn three enemies.")
	if room.player == null:
		failures.append("TEST-ROOM-SCENE-002 failed: player did not spawn.")
	var hit_count: int = room.clear_alive_enemies_with_player_attack(3)
	if hit_count != 3:
		failures.append("TEST-ROOM-COMBAT-SMOKE-005 failed: expected to clear three enemies.")
	if not room.is_cleared():
		failures.append("TEST-ROOM-SPAWN-CLEAR-004 failed: room did not clear after enemies died.")
	if bool(room.get_node("RoomBoundary/ExitDoor").get_meta("locked")):
		failures.append("TEST-ROOM-LOCK-003 failed: exit door did not unlock after clear.")
	room.queue_free()


func _finish() -> void:
	if failures.is_empty():
		print("TEST-ROOM-DATA-001 PASS")
		print("TEST-ROOM-SCENE-002 PASS")
		print("TEST-ROOM-LOCK-003 PASS")
		print("TEST-ROOM-SPAWN-CLEAR-004 PASS")
		print("TEST-ROOM-COMBAT-SMOKE-005 PASS")
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		quit(1)
