extends Node2D
class_name RoomBoundaryController

const ARENA_HALF_SIZE := Vector2(360, 220)
const WALL_THICKNESS := 32.0
const DOOR_HALF_SPAN := 58.0
const EXIT_TRIGGER_DEPTH := 42.0

var available_directions: Array[Vector2i] = []
var doors_locked := true
var door_nodes: Dictionary = {}


func _ready() -> void:
	z_index = 12
	_build_collision_walls()
	_build_door_markers()
	_refresh_doors()


func configure_exits(directions: Array) -> void:
	available_directions.clear()
	for direction in directions:
		available_directions.append(Vector2i(direction))
	_refresh_doors()


func set_doors_locked(locked: bool) -> void:
	doors_locked = locked
	_refresh_doors()


func is_body_at_exit(body: Node2D, direction: Vector2i) -> bool:
	if body == null or not available_directions.has(direction):
		return false
	var local_position := to_local(body.global_position)
	match direction:
		Vector2i.LEFT:
			return local_position.x <= -ARENA_HALF_SIZE.x + EXIT_TRIGGER_DEPTH and absf(local_position.y) <= DOOR_HALF_SPAN
		Vector2i.RIGHT:
			return local_position.x >= ARENA_HALF_SIZE.x - EXIT_TRIGGER_DEPTH and absf(local_position.y) <= DOOR_HALF_SPAN
		Vector2i.UP:
			return local_position.y <= -ARENA_HALF_SIZE.y + EXIT_TRIGGER_DEPTH and absf(local_position.x) <= DOOR_HALF_SPAN
		Vector2i.DOWN:
			return local_position.y >= ARENA_HALF_SIZE.y - EXIT_TRIGGER_DEPTH and absf(local_position.x) <= DOOR_HALF_SPAN
	return false


func get_body_exit_direction(body: Node2D) -> Vector2i:
	for direction in available_directions:
		if is_body_at_exit(body, direction):
			return direction
	return Vector2i.ZERO


func contains_body(body: Node2D, radius: float = 18.0) -> bool:
	if body == null:
		return false
	var local_position := to_local(body.global_position)
	return absf(local_position.x) <= ARENA_HALF_SIZE.x - radius + 0.5 and absf(local_position.y) <= ARENA_HALF_SIZE.y - radius + 0.5


func get_door_snapshot() -> Dictionary:
	var positions := {}
	var interaction_hints := {}
	for direction in available_directions:
		var node: Node2D = door_nodes.get(direction)
		var key := _direction_name(direction)
		positions[key] = node.position if node != null else Vector2.ZERO
		var hint: Label = null
		if node != null:
			hint = node.get_node_or_null("InteractionHint") as Label
		interaction_hints[key] = hint != null and hint.visible
	return {
		"directions": available_directions.duplicate(),
		"positions": positions,
		"locked": doors_locked,
		"interaction_key": "E",
		"interaction_hints": interaction_hints,
	}


func _build_collision_walls() -> void:
	_add_wall("WallTop", Vector2(0, -ARENA_HALF_SIZE.y - WALL_THICKNESS * 0.5), Vector2(ARENA_HALF_SIZE.x * 2.0, WALL_THICKNESS))
	_add_wall("WallBottom", Vector2(0, ARENA_HALF_SIZE.y + WALL_THICKNESS * 0.5), Vector2(ARENA_HALF_SIZE.x * 2.0, WALL_THICKNESS))
	_add_wall("WallLeft", Vector2(-ARENA_HALF_SIZE.x - WALL_THICKNESS * 0.5, 0), Vector2(WALL_THICKNESS, ARENA_HALF_SIZE.y * 2.0))
	_add_wall("WallRight", Vector2(ARENA_HALF_SIZE.x + WALL_THICKNESS * 0.5, 0), Vector2(WALL_THICKNESS, ARENA_HALF_SIZE.y * 2.0))


func _add_wall(wall_name: String, wall_position: Vector2, wall_size: Vector2) -> void:
	var wall := StaticBody2D.new()
	wall.name = wall_name
	wall.position = wall_position
	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = wall_size
	collision.shape = shape
	wall.add_child(collision)
	add_child(wall)


func _build_door_markers() -> void:
	_add_door(Vector2i.UP, "DoorUp", Vector2(0, -ARENA_HALF_SIZE.y), true)
	_add_door(Vector2i.DOWN, "DoorDown", Vector2(0, ARENA_HALF_SIZE.y), true)
	_add_door(Vector2i.LEFT, "DoorLeft", Vector2(-ARENA_HALF_SIZE.x, 0), false)
	_add_door(Vector2i.RIGHT, "ExitDoor", Vector2(ARENA_HALF_SIZE.x, 0), false)


func _add_door(direction: Vector2i, door_name: String, door_position: Vector2, horizontal: bool) -> void:
	var door := Node2D.new()
	door.name = door_name
	door.position = door_position
	door.set_meta("direction", direction)
	var marker := Polygon2D.new()
	marker.name = "Marker"
	if horizontal:
		marker.polygon = PackedVector2Array([Vector2(-58, -11), Vector2(58, -11), Vector2(58, 11), Vector2(-58, 11)])
	else:
		marker.polygon = PackedVector2Array([Vector2(-11, -58), Vector2(11, -58), Vector2(11, 58), Vector2(-11, 58)])
	door.add_child(marker)
	var hint := Label.new()
	hint.name = "InteractionHint"
	hint.text = "E"
	hint.position = Vector2(-14, -15)
	hint.size = Vector2(28, 30)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 16)
	hint.add_theme_color_override("font_color", Color(0.98, 0.90, 0.62, 1.0))
	hint.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.92))
	hint.add_theme_constant_override("shadow_offset_x", 2)
	hint.add_theme_constant_override("shadow_offset_y", 2)
	door.add_child(hint)
	door_nodes[direction] = door
	add_child(door)


func _refresh_doors() -> void:
	for direction in door_nodes:
		var door: Node2D = door_nodes[direction]
		var is_available := available_directions.has(direction)
		door.visible = is_available
		door.set_meta("available", is_available)
		door.set_meta("locked", doors_locked)
		var marker := door.get_node_or_null("Marker") as Polygon2D
		if marker != null:
			marker.color = Color(0.82, 0.68, 0.36, 0.92) if not doors_locked else Color(0.43, 0.30, 0.16, 0.92)
		var hint := door.get_node_or_null("InteractionHint") as Label
		if hint != null:
			hint.visible = is_available and not doors_locked


func _direction_name(direction: Vector2i) -> String:
	match direction:
		Vector2i.UP:
			return "up"
		Vector2i.DOWN:
			return "down"
		Vector2i.LEFT:
			return "left"
		Vector2i.RIGHT:
			return "right"
	return "unknown"
