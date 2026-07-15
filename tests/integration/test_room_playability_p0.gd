extends SceneTree

const MAIN_SCENE := "res://content/bootstrap/Main.tscn"

var failures: Array[String] = []


func _init() -> void:
	await _check_room_playability()
	_finish()


func _check_room_playability() -> void:
	var packed: PackedScene = load(MAIN_SCENE)
	if packed == null:
		failures.append("TEST-SHELL-START-DOORS-010 failed: Main scene missing.")
		return
	var instance: Node = packed.instantiate()
	root.add_child(instance)
	await process_frame
	var runtime: Node = instance.get_node_or_null("P0DungeonRuntime")
	var shell: Node = instance.get_node_or_null("PlayableShell")
	if runtime == null or shell == null:
		failures.append("TEST-SHELL-START-DOORS-010 failed: runtime or shell missing.")
		return
	shell.begin_run()
	await process_frame

	var start_room: Node = runtime.active_room
	var start_directions: Array[Vector2i] = runtime.get_exit_directions()
	var start_snapshot: Dictionary = runtime.get_room_door_snapshot()
	_assert_door_match(start_directions, start_snapshot, "START")
	if not start_room.has_method("get_room_player") or start_room.get_room_player() == null:
		failures.append("TEST-SHELL-START-DOORS-010 failed: START room player missing.")
	if start_room.get_node_or_null("RoomBoundary/WallTop") == null:
		failures.append("TEST-SHELL-START-DOORS-010 failed: START room boundary missing.")

	var start_player: CharacterBody2D = start_room.get_room_player()
	start_player.position = Vector2(330, 120)
	start_player.move_and_collide(Vector2(120, 0))
	if not start_room.get_node("RoomBoundary").contains_body(start_player):
		failures.append("TEST-SHELL-BOUNDARY-007 failed: player crossed the START room boundary.")

	if start_directions.is_empty():
		failures.append("TEST-SHELL-START-DOORS-010 failed: START room has no graph exits.")
		instance.queue_free()
		return
	var chosen_direction: Vector2i = start_directions[0]
	start_player.position = _door_trigger_position(chosen_direction)
	var start_id: String = str(runtime.current_node_id)
	if not runtime.try_move_through_door(chosen_direction) or runtime.current_node_id == start_id:
		failures.append("TEST-SHELL-DOOR-MAP-009 failed: matching START door did not enter its graph neighbor.")
		instance.queue_free()
		return
	await process_frame

	if str(runtime.get_current_node().get("type", "")) not in ["MONSTER", "ELITE"]:
		var combat_path := _find_path_to_type(runtime.layout, runtime.current_node_id, ["MONSTER", "ELITE"])
		if combat_path.is_empty():
			failures.append("TEST-SHELL-ATTACK-008 failed: no combat room reachable.")
			instance.queue_free()
			return
		await _walk_path(runtime, combat_path)

	var room: Node = runtime.active_room
	var combat_directions: Array[Vector2i] = runtime.get_exit_directions()
	_assert_door_match(combat_directions, runtime.get_room_door_snapshot(), "combat")
	var room_player: CharacterBody2D = room.get_room_player()
	room_player.position = Vector2(-330, 120)
	room_player.move_and_collide(Vector2(-120, 0))
	if not room.get_node("RoomBoundary").contains_body(room_player):
		failures.append("TEST-SHELL-BOUNDARY-007 failed: player crossed the combat room boundary.")
	var first_enemy: CharacterBody2D = room.get_alive_enemies()[0]
	first_enemy.position = Vector2(330, -120)
	first_enemy.move_and_collide(Vector2(120, 0))
	if not room.get_node("RoomBoundary").contains_body(first_enemy, 16.0):
		failures.append("TEST-SHELL-BOUNDARY-007 failed: enemy crossed the combat room boundary.")

	first_enemy = room.get_alive_enemies()[0]
	room_player.global_position = first_enemy.global_position - Vector2(72, 0)
	room_player.apply_movement_input(Vector2.RIGHT)
	room_player.velocity = Vector2.ZERO
	var hp_before := float(first_enemy.current_hp)
	var attack_event := InputEventKey.new()
	attack_event.keycode = KEY_J
	attack_event.pressed = true
	runtime._input(attack_event)
	await create_timer(0.14).timeout
	attack_event.pressed = false
	runtime._input(attack_event)
	if float(first_enemy.current_hp) >= hp_before:
		failures.append("TEST-SHELL-ATTACK-008 failed: J input did not damage a nearby enemy.")
	if first_enemy.is_dead():
		failures.append("TEST-SHELL-ATTACK-008 failed: one basic strike incorrectly killed a healthy enemy.")

	var attack_attempts := 0
	while not room.is_cleared() and attack_attempts < 24:
		var alive: Array[Node] = room.get_alive_enemies()
		if alive.is_empty():
			break
		var target: Node2D = alive[0]
		room_player.global_position = target.global_position - Vector2(72, 0)
		room_player.apply_movement_input(Vector2.RIGHT)
		room_player.velocity = Vector2.ZERO
		room.perform_player_attack()
		attack_attempts += 1
		await create_timer(0.62).timeout
	if not room.is_cleared():
		failures.append("TEST-SHELL-ATTACK-008 failed: repeated registered attacks did not clear the room.")
	var unlocked_snapshot: Dictionary = room.get_door_snapshot()
	if bool(unlocked_snapshot.get("locked", true)):
		failures.append("TEST-SHELL-ATTACK-008 failed: doors remained locked after actual attacks cleared the room.")
	instance.queue_free()


func _assert_door_match(expected: Array[Vector2i], snapshot: Dictionary, context: String) -> void:
	var actual: Array = snapshot.get("directions", [])
	if actual.size() != expected.size():
		failures.append("TEST-SHELL-DOOR-MAP-009 failed: %s door count differs from graph exits." % context)
	for direction in expected:
		if not actual.has(direction):
			failures.append("TEST-SHELL-DOOR-MAP-009 failed: %s missing door for %s." % [context, direction])
	var positions: Dictionary = snapshot.get("positions", {})
	for direction in expected:
		var key := _direction_name(direction)
		if not positions.has(key):
			failures.append("TEST-SHELL-DOOR-MAP-009 failed: %s door position missing for %s." % [context, key])
			continue
		var position: Vector2 = positions[key]
		if direction == Vector2i.LEFT and position.x >= 0.0:
			failures.append("TEST-SHELL-DOOR-MAP-009 failed: left door is not on the left wall.")
		elif direction == Vector2i.RIGHT and position.x <= 0.0:
			failures.append("TEST-SHELL-DOOR-MAP-009 failed: right door is not on the right wall.")
		elif direction == Vector2i.UP and position.y >= 0.0:
			failures.append("TEST-SHELL-DOOR-MAP-009 failed: up door is not on the top wall.")
		elif direction == Vector2i.DOWN and position.y <= 0.0:
			failures.append("TEST-SHELL-DOOR-MAP-009 failed: down door is not on the bottom wall.")


func _door_trigger_position(direction: Vector2i) -> Vector2:
	match direction:
		Vector2i.LEFT:
			return Vector2(-330, 0)
		Vector2i.RIGHT:
			return Vector2(330, 0)
		Vector2i.UP:
			return Vector2(0, -190)
		Vector2i.DOWN:
			return Vector2(0, 190)
	return Vector2.ZERO


func _direction_name(direction: Vector2i) -> String:
	match direction:
		Vector2i.LEFT:
			return "left"
		Vector2i.RIGHT:
			return "right"
		Vector2i.UP:
			return "up"
		Vector2i.DOWN:
			return "down"
	return "unknown"


func _walk_path(runtime: Node, path: Array[String]) -> void:
	for index in range(1, path.size()):
		if not runtime.can_leave_current_room():
			runtime.confirm_current_room()
			await process_frame
		if not runtime.move_to_node(path[index]):
			failures.append("TEST-SHELL-DOOR-MAP-009 failed: could not reach %s." % path[index])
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
	if target_id.is_empty():
		return []
	var path: Array[String] = []
	var cursor := target_id
	while not cursor.is_empty():
		path.push_front(cursor)
		cursor = previous[cursor]
	return path


func _finish() -> void:
	if failures.is_empty():
		print("TEST-SHELL-BOUNDARY-007 PASS")
		print("TEST-SHELL-ATTACK-008 PASS")
		print("TEST-SHELL-DOOR-MAP-009 PASS")
		print("TEST-SHELL-START-DOORS-010 PASS")
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		quit(1)
