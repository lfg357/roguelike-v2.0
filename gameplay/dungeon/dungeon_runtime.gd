extends Node2D
class_name DungeonRuntime

signal session_settled(settlement: Dictionary)

const DungeonGeneratorScript := preload("res://gameplay/dungeon/dungeon_generator.gd")
const CombatRoomScene := preload("res://gameplay/rooms/SingleCombatRoom.tscn")
const BossRoomScene := preload("res://gameplay/bosses/TutorialBossRoom.tscn")
const SaveManagerScript := preload("res://core/save/save_manager.gd")

const CELL_SIZE := Vector2(36, 30)
const MAP_ORIGIN := Vector2(42, 392)
const ROOM_SCREEN_POSITION := Vector2(640, 360)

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
var hud_layer: CanvasLayer
var objective_label: Label
var controls_label: Label
var room_state_label: Label
var combat_log_label: Label
var exit_hint_label: Label
var combat_log_lines: Array[String] = []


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
				var before_count := _get_alive_enemy_count()
				var hit_count: int = active_room.clear_alive_enemies_with_player_attack(3)
				_mark_current_node_cleared()
				_push_combat_log("Attack confirmed: combo 3 hit %d/%d enemies. Room cleared, exits unlocked." % [hit_count, before_count])
				_refresh_status_label()
				_refresh_playable_hud()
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
			_refresh_status_label()
			_refresh_playable_hud()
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


func get_playable_status() -> Dictionary:
	return {
		"objective": objective_label.text if objective_label != null else "",
		"controls": controls_label.text if controls_label != null else "",
		"room_state": room_state_label.text if room_state_label != null else "",
		"combat_log": combat_log_label.text if combat_log_label != null else "",
		"exit_hint": exit_hint_label.text if exit_hint_label != null else "",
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
		KEY_ENTER, KEY_SPACE, KEY_J, KEY_F:
			confirm_current_room()


func _build_runtime_nodes() -> void:
	if map_layer != null:
		map_layer.queue_free()
	if room_layer != null:
		room_layer.queue_free()
	if status_label != null:
		status_label.queue_free()
	if hud_layer != null:
		hud_layer.queue_free()

	map_layer = Node2D.new()
	map_layer.name = "DungeonMap"
	add_child(map_layer)
	room_layer = Node2D.new()
	room_layer.name = "RoomLayer"
	add_child(room_layer)
	_build_playable_hud()

	var camera := Camera2D.new()
	camera.name = "RuntimeCamera"
	camera.enabled = true
	camera.position = Vector2.ZERO
	add_child(camera)

	_draw_map()


func _draw_map() -> void:
	var backing := ColorRect.new()
	backing.name = "MapBacking"
	backing.size = Vector2(232, 190)
	backing.position = MAP_ORIGIN + Vector2(-24, -44)
	backing.color = Color(0.025, 0.024, 0.021, 0.82)
	map_layer.add_child(backing)
	var title := Label.new()
	title.name = "MapTitle"
	title.text = "P0 Dungeon"
	title.position = MAP_ORIGIN + Vector2(-14, -36)
	title.add_theme_font_size_override("font_size", 14)
	map_layer.add_child(title)
	var nodes: Dictionary = layout["nodes"]
	var ids := nodes.keys()
	ids.sort()
	for id in ids:
		var node: Dictionary = nodes[id]
		var tile := ColorRect.new()
		tile.name = "MapTile_%s" % id
		tile.size = Vector2(24, 20)
		tile.position = MAP_ORIGIN + Vector2(node["x"] * CELL_SIZE.x, node["y"] * CELL_SIZE.y)
		tile.color = _type_color(node["type"])
		map_layer.add_child(tile)

		var label := Label.new()
		label.name = "MapLabel_%s" % id
		label.text = node["type"].substr(0, 1)
		label.position = tile.position + Vector2(7, 1)
		label.add_theme_font_size_override("font_size", 12)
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
		active_room.position = ROOM_SCREEN_POSITION
		active_room.enter_room()
	elif node["type"] == "BOSS":
		active_room = BossRoomScene.instantiate()
		room_layer.add_child(active_room)
		active_room.position = ROOM_SCREEN_POSITION
		if active_room.has_signal("boss_defeated"):
			active_room.boss_defeated.connect(_on_boss_defeated)
	else:
		active_room = _make_placeholder_room(node["type"])
		room_layer.add_child(active_room)
		active_room.position = ROOM_SCREEN_POSITION
	_refresh_playable_hud()


func _refresh_status_label() -> void:
	var node := get_current_node()
	status_label.text = "Seed %s | %s | exits: %d | state: %s" % [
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
	_push_combat_log("Stage clear: Stone +%d, reward %s." % [
		int(settlement_payload.get("stone_reward", 0)),
		str(settlement_payload.get("guaranteed_reward_tier", "")),
	])
	_refresh_status_label()
	_refresh_playable_hud()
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


func _build_playable_hud() -> void:
	hud_layer = CanvasLayer.new()
	hud_layer.name = "PlayableHUD"
	add_child(hud_layer)

	var top_panel := ColorRect.new()
	top_panel.name = "SidePanel"
	top_panel.position = Vector2(24, 18)
	top_panel.size = Vector2(238, 276)
	top_panel.color = Color(0.06, 0.07, 0.07, 0.84)
	hud_layer.add_child(top_panel)

	objective_label = _make_hud_label("ObjectiveLabel", Vector2(42, 34), Vector2(200, 52), 17)
	objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hud_layer.add_child(objective_label)
	controls_label = _make_hud_label("ControlsLabel", Vector2(42, 92), Vector2(200, 54), 13)
	controls_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hud_layer.add_child(controls_label)
	room_state_label = _make_hud_label("RoomStateLabel", Vector2(42, 156), Vector2(200, 54), 14)
	room_state_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hud_layer.add_child(room_state_label)
	exit_hint_label = _make_hud_label("ExitHintLabel", Vector2(42, 222), Vector2(200, 48), 13)
	exit_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hud_layer.add_child(exit_hint_label)

	var log_panel := ColorRect.new()
	log_panel.name = "CombatLogPanel"
	log_panel.position = Vector2(278, 624)
	log_panel.size = Vector2(724, 54)
	log_panel.color = Color(0.04, 0.05, 0.05, 0.80)
	hud_layer.add_child(log_panel)

	combat_log_label = _make_hud_label("CombatLogLabel", Vector2(296, 638), Vector2(690, 34), 13)
	combat_log_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hud_layer.add_child(combat_log_label)

	status_label = _make_hud_label("DebugStatus", Vector2(1018, 638), Vector2(228, 28), 12)
	hud_layer.add_child(status_label)


func _make_hud_label(label_name: String, label_position: Vector2, label_size: Vector2, font_size: int) -> Label:
	var label := Label.new()
	label.name = label_name
	label.position = label_position
	label.size = label_size
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color(0.94, 0.94, 0.88, 1.0))
	label.clip_text = true
	return label


func _refresh_playable_hud() -> void:
	if objective_label == null:
		return
	var node := get_current_node()
	var node_type := str(node.get("type", "UNKNOWN"))
	var alive_count := _get_alive_enemy_count()
	if session_state == "settlement":
		objective_label.text = "Stage Clear - P0 tutorial floor complete"
		controls_label.text = "Verify: settlement payload is visible and autosave has completed."
		room_state_label.text = "Settlement: Stone +%d | Reward %s | Next %s" % [
			int(settlement_payload.get("stone_reward", 0)),
			str(settlement_payload.get("guaranteed_reward_tier", "")),
			str(settlement_payload.get("next_floor_preview", "")),
		]
		exit_hint_label.text = "P0 Gate still requires formal Playtest scoring; this screen is not final art."
	elif node_type in ["MONSTER", "ELITE"]:
		objective_label.text = "Objective: clear the %s room" % node_type
		controls_label.text = "Move: WASD/Arrows after clear | Attack/Confirm: J, F, Enter, or Space"
		room_state_label.text = "Room: %s | Enemies alive: %d | Door: %s" % [
			node_type,
			alive_count,
			"open" if can_leave_current_room() else "locked",
		]
		exit_hint_label.text = _exit_hint_text()
	elif node_type == "BOSS":
		objective_label.text = "Objective: defeat Tutorial Boss - Jinjia General"
		controls_label.text = "Attack/Confirm: J, F, Enter, or Space"
		room_state_label.text = "Boss room: %s | Gate: %s" % [
			active_room.get_phase() if active_room != null and active_room.has_method("get_phase") else "ready",
			"settlement" if session_state == "settlement" else "locked",
		]
		exit_hint_label.text = "Defeat the boss to open the P0 settlement panel."
	else:
		objective_label.text = "Objective: resolve %s room" % node_type
		controls_label.text = "Confirm: J, F, Enter, or Space | Move after clear: WASD/Arrows"
		room_state_label.text = "Room: %s | Exits: %d | Seed: %s" % [node_type, get_available_exits().size(), layout.get("seed", "")]
		exit_hint_label.text = _exit_hint_text()
	combat_log_label.text = "\n".join(combat_log_lines)


func _push_combat_log(message: String) -> void:
	combat_log_lines.append(message)
	while combat_log_lines.size() > 4:
		combat_log_lines.pop_front()


func _get_alive_enemy_count() -> int:
	if active_room != null and active_room.has_method("get_alive_enemies"):
		return active_room.get_alive_enemies().size()
	return 0


func _exit_hint_text() -> String:
	if not can_leave_current_room():
		return "Exit locked: clear or confirm this room first."
	var exits := get_available_exits()
	if exits.is_empty():
		return "No exits from this node."
	var labels: Array[String] = []
	var current := get_current_node()
	for node_id in exits:
		var node: Dictionary = layout["nodes"].get(node_id, {})
		var delta := Vector2i(int(node.get("x", 0)) - int(current.get("x", 0)), int(node.get("y", 0)) - int(current.get("y", 0)))
		labels.append("%s %s" % [_direction_name(delta), str(node.get("type", "ROOM"))])
	return "Open exits: %s" % ", ".join(labels)


func _direction_name(delta: Vector2i) -> String:
	if delta == Vector2i.LEFT:
		return "Left"
	if delta == Vector2i.RIGHT:
		return "Right"
	if delta == Vector2i.UP:
		return "Up"
	if delta == Vector2i.DOWN:
		return "Down"
	return "Linked"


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
