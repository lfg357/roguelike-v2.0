extends Node2D
class_name DungeonRuntime

const DungeonGeneratorScript := preload("res://gameplay/dungeon/dungeon_generator.gd")
const CombatRoomScene := preload("res://gameplay/rooms/SingleCombatRoom.tscn")
const BossRoomScene := preload("res://gameplay/bosses/TutorialBossRoom.tscn")

const CELL_SIZE := Vector2(72, 56)
const MAP_ORIGIN := Vector2(-160, -220)

@export var run_seed := "P0_DUNGEON_SEED_001"

var generator: RefCounted
var layout: Dictionary = {}
var current_node_id := ""
var active_room: Node = null
var map_layer: Node2D
var room_layer: Node2D
var status_label: Label


func _ready() -> void:
	generator = DungeonGeneratorScript.new()
	start_run(run_seed)


func start_run(seed: String) -> void:
	run_seed = seed
	layout = generator.generate(seed)
	current_node_id = layout["start_id"]
	_build_runtime_nodes()
	_refresh_room()


func move_to_node(node_id: String) -> bool:
	if not get_available_exits().has(node_id):
		return false
	current_node_id = node_id
	_refresh_room()
	return true


func get_available_exits() -> Array:
	return layout.get("edges", {}).get(current_node_id, [])


func get_current_node() -> Dictionary:
	return layout.get("nodes", {}).get(current_node_id, {})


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
	status_label.text = "Seed %s | %s | exits: %d" % [layout["seed"], node["type"], get_available_exits().size()]

	if node["type"] == "MONSTER" or node["type"] == "ELITE":
		active_room = CombatRoomScene.instantiate()
		room_layer.add_child(active_room)
		active_room.position = Vector2(240, 40)
		active_room.enter_room()
	elif node["type"] == "BOSS":
		active_room = BossRoomScene.instantiate()
		room_layer.add_child(active_room)
		active_room.position = Vector2(240, 40)
	else:
		active_room = _make_placeholder_room(node["type"])
		room_layer.add_child(active_room)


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
