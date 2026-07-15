extends RefCounted
class_name DungeonGenerator

const WIDTH := 5
const HEIGHT := 6
const TARGET_ROOM_COUNT := 16
const START_TYPE := "START"
const MONSTER_TYPE := "MONSTER"
const ELITE_TYPE := "ELITE"
const SHOP_TYPE := "SHOP"
const BOSS_TYPE := "BOSS"

var _state := 1


func generate(seed: String) -> Dictionary:
	_state = _seed_to_int(seed)
	var nodes := {}
	var edges := {}
	var start_pos := Vector2i(WIDTH / 2, 0)
	var current_pos := start_pos
	var start_id := _node_id(current_pos)

	_add_node(nodes, edges, current_pos, START_TYPE)
	for row in range(1, HEIGHT):
		var vertical_pos := Vector2i(current_pos.x, row)
		_add_node(nodes, edges, vertical_pos, MONSTER_TYPE)
		_connect(edges, _node_id(current_pos), _node_id(vertical_pos))
		current_pos = vertical_pos

		var next_x := clampi(current_pos.x + _next_step(), 0, WIDTH - 1)
		if next_x != current_pos.x:
			var horizontal_pos := Vector2i(next_x, row)
			_add_node(nodes, edges, horizontal_pos, MONSTER_TYPE)
			_connect(edges, _node_id(current_pos), _node_id(horizontal_pos))
			current_pos = horizontal_pos

	var boss_id := _node_id(current_pos)
	nodes[boss_id]["type"] = BOSS_TYPE

	while nodes.size() < TARGET_ROOM_COUNT:
		var frontier := _frontier_positions(nodes)
		if frontier.is_empty():
			break
		var pos: Vector2i = frontier[_next_int(frontier.size())]
		var neighbor_id := _pick_existing_neighbor(nodes, pos)
		_add_node(nodes, edges, pos, MONSTER_TYPE)
		_connect(edges, neighbor_id, _node_id(pos))

	_assign_special_rooms(nodes, start_id, boss_id)

	var layout := {
		"seed": seed,
		"width": WIDTH,
		"height": HEIGHT,
		"start_id": start_id,
		"boss_id": boss_id,
		"nodes": nodes,
		"edges": edges,
	}
	layout["hash"] = calculate_hash(layout)
	return layout


func calculate_hash(layout: Dictionary) -> String:
	var parts: Array[String] = []
	var ids: Array = layout["nodes"].keys()
	ids.sort()
	for id in ids:
		var node: Dictionary = layout["nodes"][id]
		parts.append("%s:%s:%d:%d" % [id, node["type"], node["x"], node["y"]])
		var links: Array = layout["edges"].get(id, []).duplicate()
		links.sort()
		parts.append(">%s" % ",".join(links))
	return "%08x" % _stable_hash("|".join(parts))


func is_start_to_boss_connected(layout: Dictionary) -> bool:
	var start_id: String = layout["start_id"]
	var boss_id: String = layout["boss_id"]
	var edges: Dictionary = layout["edges"]
	var open := [start_id]
	var seen := {}
	while not open.is_empty():
		var id: String = open.pop_front()
		if id == boss_id:
			return true
		if seen.has(id):
			continue
		seen[id] = true
		for next_id in edges.get(id, []):
			if not seen.has(next_id):
				open.append(next_id)
	return false


func generate_with_cosmetic_noise(seed: String, cosmetic_steps: int) -> Dictionary:
	var layout := generate(seed)
	var cosmetic_state := _seed_to_int("%s:cosmetic" % seed)
	for _index in cosmetic_steps:
		cosmetic_state = int((1103515245 * cosmetic_state + 12345) & 0x7fffffff)
	return layout


func _add_node(nodes: Dictionary, edges: Dictionary, pos: Vector2i, node_type: String) -> void:
	var id := _node_id(pos)
	if nodes.has(id):
		return
	nodes[id] = {
		"id": id,
		"x": pos.x,
		"y": pos.y,
		"type": node_type,
		"room_data_id": "room_p0_single_combat_001" if node_type == MONSTER_TYPE else "",
	}
	edges[id] = []


func _connect(edges: Dictionary, a: String, b: String) -> void:
	if a == "" or b == "" or a == b:
		return
	if not edges[a].has(b):
		edges[a].append(b)
	if not edges[b].has(a):
		edges[b].append(a)


func _assign_special_rooms(nodes: Dictionary, start_id: String, boss_id: String) -> void:
	var ids := nodes.keys()
	ids.sort()
	var assigned_elite := false
	var assigned_shop := false
	for id in ids:
		if id == start_id or id == boss_id:
			continue
		if not assigned_elite and nodes[id]["y"] >= 2:
			nodes[id]["type"] = ELITE_TYPE
			nodes[id]["room_data_id"] = "room_p0_single_combat_001"
			assigned_elite = true
			continue
		if not assigned_shop and nodes[id]["y"] >= 1:
			nodes[id]["type"] = SHOP_TYPE
			nodes[id]["room_data_id"] = ""
			assigned_shop = true


func _frontier_positions(nodes: Dictionary) -> Array[Vector2i]:
	var candidates: Array[Vector2i] = []
	for id in nodes.keys():
		var node: Dictionary = nodes[id]
		for pos in _neighbors(Vector2i(node["x"], node["y"])):
			if not nodes.has(_node_id(pos)) and not candidates.has(pos):
				candidates.append(pos)
	candidates.sort()
	return candidates


func _pick_existing_neighbor(nodes: Dictionary, pos: Vector2i) -> String:
	var existing: Array[String] = []
	for neighbor in _neighbors(pos):
		var id := _node_id(neighbor)
		if nodes.has(id):
			existing.append(id)
	existing.sort()
	if existing.is_empty():
		return ""
	return existing[_next_int(existing.size())]


func _neighbors(pos: Vector2i) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	var offsets: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
	for offset in offsets:
		var next_pos: Vector2i = pos + offset
		if next_pos.x >= 0 and next_pos.x < WIDTH and next_pos.y >= 0 and next_pos.y < HEIGHT:
			result.append(next_pos)
	return result


func _next_step() -> int:
	return [-1, 0, 1][_next_int(3)]


func _next_int(max_value: int) -> int:
	_state = int((1103515245 * _state + 12345) & 0x7fffffff)
	return _state % max_value


func _node_id(pos: Vector2i) -> String:
	return "node_%d_%d" % [pos.x, pos.y]


func _seed_to_int(seed: String) -> int:
	return max(1, _stable_hash(seed))


func _stable_hash(text: String) -> int:
	var value := 2166136261
	for index in text.length():
		value = int((value ^ text.unicode_at(index)) * 16777619) & 0x7fffffff
	return value
