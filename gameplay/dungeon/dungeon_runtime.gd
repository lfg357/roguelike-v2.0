extends Node2D
class_name DungeonRuntime

signal session_settled(settlement: Dictionary)
signal presentation_changed

const DungeonGeneratorScript := preload("res://gameplay/dungeon/dungeon_generator.gd")
const CombatRoomScene := preload("res://gameplay/rooms/SingleCombatRoom.tscn")
const BossRoomScene := preload("res://gameplay/bosses/TutorialBossRoom.tscn")
const SaveManagerScript := preload("res://core/save/save_manager.gd")
const ExplorationRoomScript := preload("res://gameplay/rooms/p0_exploration_room.gd")

const ROOM_WORLD_POSITION := Vector2(-4, 10)

@export var run_seed := "P0_DUNGEON_SEED_001"

var generator: RefCounted
var layout: Dictionary = {}
var current_node_id := ""
var active_room: Node = null
var visited_node_ids: Array[String] = []
var cleared_node_ids: Array[String] = []
var settlement_payload: Dictionary = {}
var session_state := "exploring"
var save_manager: RefCounted
var save_path := "user://p0_session_save.json"
var autosave_enabled := true
var room_layer: Node2D
var runtime_camera: Camera2D
var presentation: Node = null
var combat_log_lines: Array[String] = []
var exit_transition_cooldown := 0.0


func _ready() -> void:
	generator = DungeonGeneratorScript.new()
	save_manager = SaveManagerScript.new()
	start_run(run_seed)


func attach_presentation(presentation_node: Node) -> void:
	presentation = presentation_node
	refresh_presentation()


func refresh_presentation() -> void:
	presentation_changed.emit()


func _physics_process(delta: float) -> void:
	exit_transition_cooldown = maxf(exit_transition_cooldown - delta, 0.0)


func start_run(seed: String) -> void:
	run_seed = seed
	layout = generator.generate(seed)
	current_node_id = layout["start_id"]
	visited_node_ids = [current_node_id]
	cleared_node_ids.clear()
	settlement_payload.clear()
	combat_log_lines.clear()
	session_state = "exploring"
	_build_runtime_nodes()
	_refresh_room()
	if autosave_enabled:
		save_current_session()


func move_to_node(node_id: String) -> bool:
	if not get_available_exits().has(node_id):
		return false
	if not can_leave_current_room():
		return false
	current_node_id = node_id
	if not visited_node_ids.has(current_node_id):
		visited_node_ids.append(current_node_id)
	_refresh_room()
	if autosave_enabled:
		save_current_session()
	return true


func move_in_direction(direction: Vector2i) -> bool:
	if direction == Vector2i.ZERO:
		return false
	var current := get_current_node()
	if current.is_empty():
		return false
	var target_x := int(current["x"]) + direction.x
	var target_y := int(current["y"]) + direction.y
	for node_id in get_available_exits():
		var node: Dictionary = layout["nodes"].get(node_id, {})
		if int(node.get("x", -99)) == target_x and int(node.get("y", -99)) == target_y:
			return move_to_node(node_id)
	return false


func confirm_current_room() -> bool:
	var node := get_current_node()
	if node.is_empty():
		return false
	match str(node.get("type", "")):
		"MONSTER", "ELITE":
			if active_room != null and active_room.has_method("clear_alive_enemies_with_player_attack"):
				var before_count := _get_alive_enemy_count()
				var hit_count: int = active_room.clear_alive_enemies_with_player_attack(3)
				_mark_current_node_cleared()
				_push_combat_log("Attack confirmed: combo 3 hit %d/%d enemies. Room cleared, exits unlocked." % [hit_count, before_count])
				refresh_presentation()
				if autosave_enabled:
					save_current_session()
				return true
		"BOSS":
			if active_room != null and active_room.has_method("force_defeat_for_test"):
				_push_combat_log("Boss attack confirmed: tutorial boss defeated, settlement opened.")
				active_room.force_defeat_for_test()
				return session_state == "settlement"
		_:
			_mark_current_node_cleared()
			_push_combat_log("%s confirmed. Exits are open." % str(node.get("type", "ROOM")))
			refresh_presentation()
			if autosave_enabled:
				save_current_session()
			return true
	return false


func can_leave_current_room() -> bool:
	var node := get_current_node()
	if node.is_empty():
		return false
	match str(node.get("type", "")):
		"MONSTER", "ELITE":
			return active_room != null and active_room.has_method("is_cleared") and active_room.is_cleared()
		"BOSS":
			return session_state == "settlement"
		_:
			return true


func get_available_exits() -> Array:
	return layout.get("edges", {}).get(current_node_id, [])


func get_exit_directions() -> Array[Vector2i]:
	var directions: Array[Vector2i] = []
	var current := get_current_node()
	for node_id in get_available_exits():
		var node: Dictionary = layout.get("nodes", {}).get(node_id, {})
		var direction := Vector2i(int(node.get("x", 0)) - int(current.get("x", 0)), int(node.get("y", 0)) - int(current.get("y", 0)))
		if direction in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			directions.append(direction)
	return directions


func get_room_door_snapshot() -> Dictionary:
	if active_room != null and active_room.has_method("get_door_snapshot"):
		return active_room.get_door_snapshot()
	return {}


func get_current_node() -> Dictionary:
	return layout.get("nodes", {}).get(current_node_id, {})


func get_session_summary() -> Dictionary:
	return {
		"seed": run_seed,
		"state": session_state,
		"current_node_id": current_node_id,
		"current_type": get_current_node().get("type", ""),
		"visited_node_ids": visited_node_ids.duplicate(),
		"cleared_node_ids": cleared_node_ids.duplicate(),
		"visited_count": visited_node_ids.size(),
		"cleared_count": cleared_node_ids.size(),
		"settlement": settlement_payload,
	}


func get_playable_status() -> Dictionary:
	if presentation != null and presentation.has_method("get_status_snapshot"):
		return presentation.get_status_snapshot()
	return {}


func set_save_path(path: String) -> void:
	save_path = path


func save_current_session() -> Dictionary:
	if save_manager == null:
		save_manager = SaveManagerScript.new()
	return save_manager.save_session(get_session_summary(), save_path)


func load_saved_session() -> Dictionary:
	if save_manager == null:
		save_manager = SaveManagerScript.new()
	var result: Dictionary = save_manager.load_session(save_path)
	if result.get("status", "") in ["PASS", "RECOVERED"]:
		_apply_session_summary(result.get("payload", {}).get("session", {}))
	return result


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_handle_player_attack()
		return
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_J:
			_handle_player_attack()
		KEY_K, KEY_SPACE:
			_handle_player_dodge()
		KEY_E:
			_handle_interaction()


func _build_runtime_nodes() -> void:
	if is_instance_valid(room_layer):
		room_layer.free()
	if is_instance_valid(runtime_camera):
		runtime_camera.free()

	room_layer = Node2D.new()
	room_layer.name = "RoomLayer"
	add_child(room_layer)

	runtime_camera = Camera2D.new()
	runtime_camera.name = "RuntimeCamera"
	runtime_camera.enabled = true
	runtime_camera.position = Vector2.ZERO
	add_child(runtime_camera)


func _refresh_room() -> void:
	for child in room_layer.get_children():
		child.queue_free()
	active_room = null

	var node := get_current_node()
	if node.is_empty():
		refresh_presentation()
		return

	if node["type"] == "MONSTER" or node["type"] == "ELITE":
		active_room = CombatRoomScene.instantiate()
		room_layer.add_child(active_room)
		active_room.position = ROOM_WORLD_POSITION
		active_room.configure_exits(get_exit_directions())
		active_room.player_attack_resolved.connect(_on_player_attack_resolved)
		active_room.enter_room(cleared_node_ids.has(current_node_id))
	elif node["type"] == "BOSS":
		active_room = BossRoomScene.instantiate()
		room_layer.add_child(active_room)
		active_room.position = ROOM_WORLD_POSITION
		if active_room.has_signal("boss_defeated"):
			active_room.boss_defeated.connect(_on_boss_defeated)
	else:
		active_room = ExplorationRoomScript.new()
		room_layer.add_child(active_room)
		active_room.position = ROOM_WORLD_POSITION
		active_room.configure(str(node["type"]), get_exit_directions())
	refresh_presentation()


func _mark_current_node_cleared() -> void:
	if not cleared_node_ids.has(current_node_id):
		cleared_node_ids.append(current_node_id)


func _on_boss_defeated(settlement: Dictionary) -> void:
	if session_state == "settlement":
		return
	_mark_current_node_cleared()
	settlement_payload = settlement
	session_state = "settlement"
	_push_combat_log("Stage clear: Stone +%d, reward %s." % [
		int(settlement_payload.get("stone_reward", 0)),
		str(settlement_payload.get("guaranteed_reward_tier", "")),
	])
	refresh_presentation()
	if autosave_enabled:
		save_current_session()
	session_settled.emit(settlement_payload)


func _apply_session_summary(summary: Dictionary) -> void:
	var was_autosave_enabled := autosave_enabled
	autosave_enabled = false
	start_run(str(summary.get("seed", run_seed)))
	current_node_id = str(summary.get("current_node_id", current_node_id))
	visited_node_ids = _string_array(summary.get("visited_node_ids", [current_node_id]))
	cleared_node_ids = _string_array(summary.get("cleared_node_ids", []))
	settlement_payload = summary.get("settlement", {})
	session_state = str(summary.get("state", "exploring"))
	_refresh_room()
	autosave_enabled = was_autosave_enabled


func _string_array(value: Variant) -> Array[String]:
	var result: Array[String] = []
	if value is Array:
		for item in value:
			result.append(str(item))
	return result


func try_move_through_door(direction: Vector2i) -> bool:
	if not can_leave_current_room() or active_room == null or not active_room.has_method("is_player_at_exit"):
		return false
	if not active_room.is_player_at_exit(direction):
		return false
	if not move_in_direction(direction):
		return false
	exit_transition_cooldown = 0.35
	return true


func interact_at_door() -> bool:
	if exit_transition_cooldown > 0.0 or active_room == null:
		return false
	if not can_leave_current_room():
		_push_combat_log("门扉封锁：先完成当前房间。")
		refresh_presentation()
		return false
	if not active_room.has_method("get_player_exit_direction"):
		return false
	var direction: Vector2i = active_room.get_player_exit_direction()
	if direction == Vector2i.ZERO:
		_push_combat_log("靠近金色门扉后按 E 交互。")
		refresh_presentation()
		return false
	return try_move_through_door(direction)


func _handle_player_attack() -> void:
	var node_type := str(get_current_node().get("type", ""))
	if node_type in ["MONSTER", "ELITE"] and active_room != null and active_room.has_method("perform_player_attack"):
		active_room.perform_player_attack()
	elif node_type == "BOSS":
		confirm_current_room()


func _handle_player_dodge() -> void:
	if active_room == null or not active_room.has_method("get_room_player"):
		return
	var room_player: Node = active_room.get_room_player()
	if room_player != null and room_player.has_method("start_dodge"):
		room_player.start_dodge()


func _handle_interaction() -> void:
	interact_at_door()


func _on_player_attack_resolved(combo_index: int, hit_count: int, enemies_remaining: int) -> void:
	_push_combat_log("剑式 %d：命中 %d，剩余敌人 %d。" % [combo_index, hit_count, enemies_remaining])
	if enemies_remaining == 0:
		_mark_current_node_cleared()
	refresh_presentation()
	if autosave_enabled and enemies_remaining == 0:
		save_current_session()


func _push_combat_log(message: String) -> void:
	combat_log_lines.append(message)
	while combat_log_lines.size() > 4:
		combat_log_lines.pop_front()


func _get_alive_enemy_count() -> int:
	if active_room != null and active_room.has_method("get_alive_enemies"):
		return active_room.get_alive_enemies().size()
	return 0
