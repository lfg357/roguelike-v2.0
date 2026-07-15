extends Node2D
class_name P0ExplorationRoom

const PlayerScene := preload("res://gameplay/characters/YanWuguiPlayer.tscn")
const BoundaryScript := preload("res://gameplay/rooms/room_boundary_controller.gd")

var node_type := "START"
var player: Node2D
var boundary: Node2D
var room_title: Label


func _ready() -> void:
	_build_room()


func configure(room_type: String, exit_directions: Array) -> void:
	node_type = room_type
	if boundary == null:
		_build_room()
	boundary.configure_exits(exit_directions)
	boundary.set_doors_locked(false)
	room_title.text = "残碑前庭" if node_type == "START" else "%s · 行路歇处" % node_type


func is_player_at_exit(direction: Vector2i) -> bool:
	return boundary != null and boundary.is_body_at_exit(player, direction)


func get_player_exit_direction() -> Vector2i:
	return boundary.get_body_exit_direction(player) if boundary != null else Vector2i.ZERO


func get_door_snapshot() -> Dictionary:
	return boundary.get_door_snapshot() if boundary != null else {}


func get_room_player() -> Node:
	return player


func _build_room() -> void:
	if boundary != null:
		return
	var floor := Polygon2D.new()
	floor.name = "InkFloor"
	floor.color = Color(0.055, 0.062, 0.055, 1.0)
	floor.polygon = PackedVector2Array([
		Vector2(-360, -220), Vector2(360, -220), Vector2(360, 220), Vector2(-360, 220),
	])
	add_child(floor)

	var inner := Line2D.new()
	inner.name = "GoldFrame"
	inner.width = 2.0
	inner.default_color = Color(0.65, 0.50, 0.22, 0.52)
	inner.closed = true
	inner.points = PackedVector2Array([
		Vector2(-342, -202), Vector2(342, -202), Vector2(342, 202), Vector2(-342, 202),
	])
	add_child(inner)

	var path := Line2D.new()
	path.name = "InkPath"
	path.width = 42.0
	path.default_color = Color(0.12, 0.13, 0.11, 0.72)
	path.points = PackedVector2Array([Vector2(-330, 112), Vector2(-150, 56), Vector2(52, 82), Vector2(330, 12)])
	add_child(path)

	var stele := Polygon2D.new()
	stele.name = "AncientStele"
	stele.color = Color(0.28, 0.29, 0.25, 1.0)
	stele.polygon = PackedVector2Array([
		Vector2(-64, 116), Vector2(-54, -86), Vector2(-28, -128), Vector2(28, -128),
		Vector2(54, -86), Vector2(64, 116),
	])
	add_child(stele)

	var inscription := Label.new()
	inscription.name = "SteleInscription"
	inscription.text = "金\n域"
	inscription.position = Vector2(-20, -70)
	inscription.size = Vector2(40, 92)
	inscription.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	inscription.add_theme_font_size_override("font_size", 23)
	inscription.add_theme_color_override("font_color", Color(0.86, 0.72, 0.40, 0.92))
	add_child(inscription)

	room_title = Label.new()
	room_title.name = "RoomInscription"
	room_title.position = Vector2(-160, -184)
	room_title.size = Vector2(320, 36)
	room_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	room_title.add_theme_font_size_override("font_size", 22)
	room_title.add_theme_color_override("font_color", Color(0.91, 0.88, 0.79, 0.86))
	add_child(room_title)

	var prompt := Label.new()
	prompt.name = "RoomPrompt"
	prompt.text = "走近金色门扉，按 E 前往相邻房间"
	prompt.position = Vector2(-245, 160)
	prompt.size = Vector2(490, 28)
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.add_theme_font_size_override("font_size", 14)
	prompt.add_theme_color_override("font_color", Color(0.72, 0.65, 0.46, 0.84))
	add_child(prompt)

	boundary = BoundaryScript.new()
	boundary.name = "RoomBoundary"
	add_child(boundary)

	player = PlayerScene.instantiate()
	player.name = "Player"
	player.position = Vector2(-170, 72)
	add_child(player)
