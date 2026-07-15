extends Node2D
class_name DungeonRuntime

signal session_settled(settlement: Dictionary)

const DungeonGeneratorScript := preload("res://gameplay/dungeon/dungeon_generator.gd")
const CombatRoomScene := preload("res://gameplay/rooms/SingleCombatRoom.tscn")
const BossRoomScene := preload("res://gameplay/bosses/TutorialBossRoom.tscn")
const SaveManagerScript := preload("res://core/save/save_manager.gd")

const CELL_SIZE := Vector2(72, 56)
const MAP_ORIGIN := Vector2(-160, -220)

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
var map_layer: Node2D
var room_layer: Node2D
var status_label: Label


func _ready() -> void:
	generator = DungeonGeneratorScript.new()
	save_manager = SaveManagerScript.new()
	start_run(run_seed)


func start_run(seed: String) -> void:
	run_seed = seed
	layout = generator.generate(seed)
	current_node_id = layout["start_id"]
	visited_node_ids = [current_node_id]
	cleared_node_ids.clear()
	settlement_payload.clear()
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
				active_room.clear_alive_enemies_with_player_attack(3)
				_mark_current_node_cleared()
				_refresh_status_label()
				if autosave_enabled:
					save_current_session()
				return true
		"BOSS":
			if active_room != null and active_room.has_method("force_defeat_for_test"):
				active_room.force_defeat_for_test()
				return session_state == "settlement"
		_:
			_mark_current_node_cleared()
			_refresh_status_label()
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


func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_LEFT, KEY_A:
			move_in_direction(Vector2i.LEFT)
		KEY_RIGHT, KEY_D:
			move_in_direction(Vector2i.RIGHT)
		KEY_UP, KEY_W:
			move_in_direction(Vector2i.UP)
		KEY_DOWN, KEY_S:
			move_in_direction(Vector2i.DOWN)
		KEY_ENTER, KEY_SPACE:
			confirm_current_room()


func _build_runtime_nodes() -> void:
	if map_layer != null:
		map_layer.queue_free()
	if room_layer != null:
		room_layer.queue_free()
	if status_label != null:
		status_label.queue_free()

	map_layer = Node2D.new()
	map_layer.name = "DungeonMap"
	add_child(map_layer)
	room_layer = Node2D.new()
	room_layer.name = "RoomLayer"
	add_child(room_layer)
	status_label = Label.new()
	status_label.name = "DebugStatus"
	status_label.position = Vector2(24, 20)
	add_child(status_label)

	var camera := Camera2D.new()
	camera.name = "RuntimeCamera"
	camera.enabled = true
	camera.position = Vector2.ZERO
	add_child(camera)

	_draw_map()


func _draw_map() -> void:
	var nodes: Dictionary = layout["nodes"]
	var ids := nodes.keys()
	ids.sort()
	for id in ids:
		var node: Dictionary = nodes[id]
		var tile := ColorRect.new()
		tile.name = "MapTile_%s" % id
		tile.size = Vector2(46, 34)
		tile.position = MAP_ORIGIN + Vector2(node["x"] * CELL_SIZE.x, node["y"] * CELL_SIZE.y)
		tile.color = _type_color(node["type"])
		map_layer.add_child(tile)

		var label := Label.new()
		label.name = "MapLabel_%s" % id
		label.text = node["type"].substr(0, 1)
		label.position = tile.position + Vector2(15, 6)
		map_layer.add_child(label)


func _refresh_room() -> void:
	for child in room_layer.get_children():
		child.queue_free()

	var node := get_current_node()
	if node.is_empty():
		return
	_refresh_map_highlight()
	_refresh_status_label()

	if node["type"] == "MONSTER" or node["type"] == "ELITE":
		active_room = CombatRoomScene.instantiate()
		room_layer.add_child(active_room)
		active_room.position = Vector2(240, 40)
		active_room.enter_room()
	elif node["type"] == "BOSS":
		active_room = BossRoomScene.instantiate()
		room_layer.add_child(active_room)
		active_room.position = Vector2(240, 40)
		if active_room.has_signal("boss_defeated"):
			active_room.boss_defeated.connect(_on_boss_defeated)
	else:
		active_room = _make_placeholder_room(node["type"])
		room_layer.add_child(active_room)


func _refresh_status_label() -> void:
	var node := get_current_node()
	status_label.text = "Seed %s | %s | exits: %d | state: %s\nArrows/WASD move after clear, Enter/Space clears placeholder room" % [
		layout["seed"],
		node.get("type", ""),
		get_available_exits().size(),
		session_state,
	]


func _refresh_map_highlight() -> void:
	for child in map_layer.get_children():
		if child is ColorRect:
			child.scale = Vector2.ONE
			child.modulate = Color.WHITE
			if child.name == "MapTile_%s" % current_node_id:
				child.scale = Vector2(1.12, 1.12)
			elif cleared_node_ids.has(String(child.name).replace("MapTile_", "")):
				child.modulate = Color(1.0, 1.0, 1.0, 0.72)


func _mark_current_node_cleared() -> void:
	if not cleared_node_ids.has(current_node_id):
		cleared_node_ids.append(current_node_id)


func _on_boss_defeated(settlement: Dictionary) -> void:
	if session_state == "settlement":
		return
	_mark_current_node_cleared()
	settlement_payload = settlement
	session_state = "settlement"
	_refresh_status_label()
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
	_refresh_status_label()
	autosave_enabled = was_autosave_enabled


func _string_array(value: Variant) -> Array[String]:
	var result: Array[String] = []
	if value is Array:
		for item in value:
			result.append(str(item))
	return result


func _make_placeholder_room(node_type: String) -> Node2D:
	var root := Node2D.new()
	root.name = "%sPlaceholderRoom" % node_type
	var panel := ColorRect.new()
	panel.size = Vector2(360, 220)
	panel.position = Vector2(80, -20)
	panel.color = _type_color(node_type)
	root.add_child(panel)
	var label := Label.new()
	label.text = "%s ROOM PLACEHOLDER" % node_type
	label.position = Vector2(112, 72)
	root.add_child(label)
	return root


func _type_color(node_type: String) -> Color:
	match node_type:
		"START":
			return Color(0.18, 0.36, 0.42, 0.9)
		"BOSS":
			return Color(0.48, 0.12, 0.12, 0.9)
		"ELITE":
			return Color(0.48, 0.36, 0.12, 0.9)
		"SHOP":
			return Color(0.18, 0.42, 0.22, 0.9)
		_:
			return Color(0.26, 0.26, 0.28, 0.9)
