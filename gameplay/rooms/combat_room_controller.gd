extends Node2D
class_name CombatRoomController

signal room_cleared
signal player_attack_resolved(combo_index: int, hit_count: int, enemies_remaining: int)

const DataRegistryScript := preload("res://core/registry/data_registry.gd")
const PlayerScene := preload("res://gameplay/characters/YanWuguiPlayer.tscn")
const EnemyScene := preload("res://gameplay/enemies/BaseEnemy.tscn")
const DamageCalculatorScript := preload("res://gameplay/combat/damage_calculator.gd")

const STATE_READY := "ready"
const STATE_LOCKED := "locked"
const STATE_CLEARED := "cleared"

@export var room_id := "room_p0_single_combat_001"

var room_data: Dictionary = {}
var state := STATE_READY
var spawned_enemies: Array[Node] = []
var player: Node = null
var slash_effects: Array[Dictionary] = []
var impact_effects: Array[Dictionary] = []
var floating_texts: Array[Dictionary] = []
var room_message := "Defeat all enemies"
var pending_attack: Dictionary = {}

@onready var player_spawn: Marker2D = $SpawnRoot/PlayerSpawn
@onready var enemy_spawn_root: Node2D = $SpawnRoot/EnemySpawns
@onready var boundary: Node2D = $RoomBoundary


func _ready() -> void:
	load_room_data(room_id)
	set_process(true)


func load_room_data(id: String) -> bool:
	var registry: RefCounted = DataRegistryScript.new()
	if not registry.load_from_path():
		return false
	var record: Dictionary = registry.get_record(id)
	if record.is_empty() or record.get("schema", "") != "RoomData":
		return false
	room_id = id
	room_data = record
	return true


func enter_room(already_cleared: bool = false) -> void:
	_lock_doors()
	_spawn_player_if_needed()
	if already_cleared:
		_open_doors()
		room_message = "Room already cleared - press E at a door"
	else:
		_spawn_enemies()
		_update_clear_state()
		room_message = "Enemies closing in"
	queue_redraw()


func configure_exits(directions: Array) -> void:
	boundary.configure_exits(directions)


func is_player_at_exit(direction: Vector2i) -> bool:
	return boundary.is_body_at_exit(player, direction)


func get_player_exit_direction() -> Vector2i:
	return boundary.get_body_exit_direction(player)


func get_door_snapshot() -> Dictionary:
	return boundary.get_door_snapshot()


func get_room_player() -> Node:
	return player


func is_locked() -> bool:
	return state == STATE_LOCKED


func is_cleared() -> bool:
	return state == STATE_CLEARED


func get_alive_enemies() -> Array[Node]:
	var alive: Array[Node] = []
	for enemy in spawned_enemies:
		if is_instance_valid(enemy) and not enemy.is_dead():
			alive.append(enemy)
	return alive


func clear_alive_enemies_with_player_attack(combo_index: int = 3) -> int:
	if player == null:
		return 0
	var registry: RefCounted = DataRegistryScript.new()
	registry.load_from_path()
	var calculator: RefCounted = DamageCalculatorScript.new()
	var attacker: Dictionary = registry.get_record("char_yan_wugui")
	var attack: Dictionary = registry.get_record("atk_yan_combo_%d" % combo_index)
	var hit_count := 0
	var alive_enemies := get_alive_enemies()
	_spawn_slash_feedback(combo_index, alive_enemies)
	for enemy in alive_enemies:
		var damage_total := 0.0
		while not enemy.is_dead():
			var result: Dictionary = calculator.calculate_direct_damage(attacker, attack, enemy.enemy_data)
			damage_total += float(result.get("final_damage", 0.0))
			enemy.apply_damage_result(result)
		_spawn_impact_feedback(to_local(enemy.global_position), damage_total)
		hit_count += 1
	_update_clear_state()
	room_message = "Room clear - exits open" if state == STATE_CLEARED else "Enemies remaining"
	queue_redraw()
	return hit_count


func perform_player_attack() -> int:
	if player == null:
		return 0
	if not pending_attack.is_empty() and not bool(pending_attack.get("resolved", false)):
		return 0
	var combo_index := _next_combo_index()
	if not player.start_attack_by_combo(combo_index):
		return 0
	var attack: Dictionary = player.attacks_by_combo.get(combo_index, {})
	if attack.is_empty():
		return 0
	pending_attack = {
		"combo_index": combo_index,
		"attack": attack,
		"elapsed": 0.0,
		"resolved": false,
	}
	_spawn_slash_feedback(combo_index, [])
	room_message = "Sword strike %d" % combo_index
	queue_redraw()
	return 1


func get_presentation_snapshot() -> Dictionary:
	var enemy_telegraphs := 0
	for enemy in get_alive_enemies():
		if enemy.get_ai_state() in ["windup", "attack"]:
			enemy_telegraphs += 1
	return {
		"state": state,
		"alive_enemies": get_alive_enemies().size(),
		"slash_effects": slash_effects.size(),
		"impact_effects": impact_effects.size(),
		"floating_texts": floating_texts.size(),
		"attack_range_visible": not pending_attack.is_empty(),
		"enemy_telegraphs": enemy_telegraphs,
		"message": room_message,
	}


func _process(delta: float) -> void:
	_tick_pending_attack(delta)
	_tick_effects(slash_effects, delta)
	_tick_effects(impact_effects, delta)
	_tick_effects(floating_texts, delta)
	if state == STATE_LOCKED or not slash_effects.is_empty() or not impact_effects.is_empty() or not floating_texts.is_empty():
		queue_redraw()


func _draw() -> void:
	_draw_arena()
	_draw_enemy_health_bars()
	_draw_enemy_attack_telegraphs()
	_draw_player_attack_range()
	_draw_slash_effects()
	_draw_impact_effects()
	_draw_floating_texts()
	_draw_room_message()


func _lock_doors() -> void:
	state = STATE_LOCKED
	boundary.set_doors_locked(true)
	queue_redraw()


func _open_doors() -> void:
	if state == STATE_CLEARED:
		return
	state = STATE_CLEARED
	boundary.set_doors_locked(false)
	room_cleared.emit()
	queue_redraw()


func _spawn_player_if_needed() -> void:
	if player != null and is_instance_valid(player):
		return
	player = PlayerScene.instantiate()
	add_child(player)
	player.global_position = player_spawn.global_position


func _spawn_enemies() -> void:
	if not spawned_enemies.is_empty():
		return
	var enemy_pool: Array = room_data.get("enemy_pool", [])
	var spawn_points := enemy_spawn_root.get_children()
	for index in enemy_pool.size():
		if index >= spawn_points.size():
			break
		var enemy: Node = EnemyScene.instantiate()
		enemy.enemy_id = str(enemy_pool[index])
		add_child(enemy)
		enemy.global_position = spawn_points[index].global_position
		spawned_enemies.append(enemy)


func _update_clear_state() -> void:
	if get_alive_enemies().is_empty():
		_open_doors()


func _draw_arena() -> void:
	var arena := Rect2(Vector2(-380, -236), Vector2(760, 472))
	draw_rect(arena.grow(18), Color(0.025, 0.024, 0.021, 0.92), true)
	draw_rect(arena, Color(0.075, 0.083, 0.072, 1.0), true)
	draw_rect(arena, Color(0.82, 0.68, 0.36, 0.28), false, 3.0)
	draw_line(arena.position + Vector2(0, 22), arena.position + Vector2(arena.size.x, 22), Color(0.82, 0.68, 0.36, 0.12), 2.0)
	for index in range(1, 6):
		var x := arena.position.x + index * arena.size.x / 6.0
		draw_line(Vector2(x, arena.position.y + 44), Vector2(x, arena.end.y - 34), Color(0.91, 0.87, 0.79, 0.035), 1.0)
	for index in range(1, 4):
		var y := arena.position.y + index * arena.size.y / 4.0
		draw_line(Vector2(arena.position.x + 28, y), Vector2(arena.end.x - 28, y), Color(0.91, 0.87, 0.79, 0.035), 1.0)


func _draw_enemy_health_bars() -> void:
	for enemy in spawned_enemies:
		if not is_instance_valid(enemy):
			continue
		var enemy_pos := to_local(enemy.global_position)
		var max_hp := maxf(float(enemy.enemy_data.get("max_hp", 1.0)), 1.0)
		var hp := maxf(float(enemy.current_hp), 0.0)
		var pct := hp / max_hp
		var bar_pos := enemy_pos + Vector2(-28, -42)
		_draw_bar(bar_pos, Vector2(56, 5), pct, Color(0.76, 0.30, 0.25, 0.95))


func _draw_enemy_attack_telegraphs() -> void:
	for enemy in get_alive_enemies():
		var ai_state := str(enemy.get_ai_state())
		if ai_state not in ["windup", "attack"]:
			continue
		var enemy_pos := to_local(enemy.global_position)
		var direction: Vector2 = enemy.ai_controller.facing_vector.normalized()
		var attack_range := float(enemy.enemy_data.get("attack_range", 0.0))
		var windup := maxf(float(enemy.enemy_data.get("attack_windup", 0.01)), 0.01)
		var progress := clampf(float(enemy.ai_controller.elapsed) / windup, 0.0, 1.0)
		var color := Color(0.90, 0.25, 0.18, 0.16 + progress * 0.34)
		if str(enemy.enemy_data.get("ai_type", "")) == "ranged":
			draw_line(enemy_pos, enemy_pos + direction * attack_range, color, 12.0)
			draw_circle(enemy_pos + direction * attack_range, 14.0 + 5.0 * progress, color)
		else:
			draw_arc(enemy_pos, attack_range, direction.angle() - 0.72, direction.angle() + 0.72, 20, color, 10.0)
			draw_line(enemy_pos, enemy_pos + direction * attack_range, Color(0.96, 0.76, 0.38, 0.45 + progress * 0.35), 3.0)


func _draw_player_attack_range() -> void:
	if pending_attack.is_empty() or player == null:
		return
	var attack: Dictionary = pending_attack.get("attack", {})
	var elapsed := float(pending_attack.get("elapsed", 0.0))
	var active_start := float(attack.get("active_start", 0.0))
	var active_end := float(attack.get("active_end", active_start))
	var recovery_end := maxf(float(attack.get("recovery_end", active_end)), 0.001)
	var color := Color(0.86, 0.68, 0.28, 0.24)
	if elapsed >= active_start and elapsed <= active_end:
		color = Color(0.98, 0.88, 0.52, 0.52)
	elif elapsed > active_end:
		color.a = 0.18 * (1.0 - clampf((elapsed - active_end) / maxf(recovery_end - active_end, 0.001), 0.0, 1.0))
	var facing: Vector2 = player.get_facing_vector().normalized()
	if facing.is_zero_approx():
		facing = Vector2.RIGHT
	var side := facing.orthogonal()
	var size_data: Array = attack.get("hitbox_size", [0.0, 0.0])
	var offset_data: Array = attack.get("hitbox_offset", [0.0, 0.0])
	var half_forward := float(size_data[0]) * 0.5
	var half_side := float(size_data[1]) * 0.5
	var center := to_local(player.global_position) + facing * float(offset_data[0]) + side * float(offset_data[1])
	var corners := PackedVector2Array([
		center - facing * half_forward - side * half_side,
		center + facing * half_forward - side * half_side,
		center + facing * half_forward + side * half_side,
		center - facing * half_forward + side * half_side,
	])
	draw_colored_polygon(corners, color)
	for index in corners.size():
		draw_line(corners[index], corners[(index + 1) % corners.size()], Color(color.r, color.g, color.b, minf(color.a + 0.35, 0.9)), 2.0)


func _draw_slash_effects() -> void:
	for effect in slash_effects:
		var progress := 1.0 - float(effect["ttl"]) / float(effect["duration"])
		var alpha := sin(progress * PI)
		var center: Vector2 = effect["center"]
		var angle: float = effect["angle"]
		var radius: float = effect["radius"]
		draw_arc(center, radius, angle - 0.72, angle + 0.72, 24, Color(0.86, 0.76, 0.48, 0.72 * alpha), 8.0)
		draw_arc(center, radius * 0.72, angle - 0.62, angle + 0.62, 18, Color(0.93, 0.91, 0.84, 0.38 * alpha), 4.0)


func _draw_impact_effects() -> void:
	for effect in impact_effects:
		var progress := 1.0 - float(effect["ttl"]) / float(effect["duration"])
		var alpha := 1.0 - progress
		var pos: Vector2 = effect["pos"]
		var radius := lerpf(12.0, 44.0, progress)
		draw_circle(pos, radius * 0.24, Color(0.96, 0.82, 0.40, 0.30 * alpha))
		draw_arc(pos, radius, 0.0, TAU, 26, Color(0.95, 0.80, 0.38, 0.72 * alpha), 3.0)
		for spoke in range(8):
			var dir := Vector2.RIGHT.rotated(float(spoke) * TAU / 8.0)
			draw_line(pos + dir * 8.0, pos + dir * radius, Color(0.08, 0.08, 0.07, 0.42 * alpha), 2.0)


func _draw_floating_texts() -> void:
	for text in floating_texts:
		var progress := 1.0 - float(text["ttl"]) / float(text["duration"])
		var alpha := 1.0 - progress
		var pos: Vector2 = text["pos"] + Vector2(0, -26 * progress)
		draw_string(ThemeDB.fallback_font, pos, str(text["text"]), HORIZONTAL_ALIGNMENT_CENTER, 80, 16, Color(0.95, 0.87, 0.58, alpha))


func _draw_room_message() -> void:
	var panel := Rect2(Vector2(-354, -224), Vector2(252, 34))
	draw_rect(panel, Color(0.018, 0.018, 0.016, 0.74), true)
	draw_line(panel.position + Vector2(0, 1), panel.position + Vector2(panel.size.x, 1), Color(0.82, 0.68, 0.36, 0.36), 2.0)
	draw_string(ThemeDB.fallback_font, panel.position + Vector2(12, 22), room_message, HORIZONTAL_ALIGNMENT_LEFT, 230, 14, Color(0.91, 0.87, 0.79, 0.96))


func _draw_bar(pos: Vector2, size: Vector2, pct: float, color: Color) -> void:
	draw_rect(Rect2(pos, size), Color(0.0, 0.0, 0.0, 0.50), true)
	draw_rect(Rect2(pos, Vector2(size.x * clampf(pct, 0.0, 1.0), size.y)), color, true)
	draw_rect(Rect2(pos, size), Color(0.91, 0.87, 0.79, 0.35), false, 1.0)


func _spawn_slash_feedback(combo_index: int, alive_enemies: Array[Node]) -> void:
	var player_pos := to_local(player.global_position)
	var target_pos := player_pos + Vector2(150, 0)
	if not alive_enemies.is_empty() and is_instance_valid(alive_enemies[0]):
		target_pos = to_local(alive_enemies[0].global_position)
	var direction := (target_pos - player_pos).normalized()
	if direction == Vector2.ZERO:
		direction = Vector2.RIGHT
	slash_effects.append({
		"center": player_pos + direction * 72.0,
		"angle": direction.angle(),
		"radius": 84.0 + combo_index * 10.0,
		"ttl": 0.28,
		"duration": 0.28,
	})


func _spawn_impact_feedback(pos: Vector2, damage_total: float) -> void:
	impact_effects.append({"pos": pos, "ttl": 0.42, "duration": 0.42})
	floating_texts.append({
		"pos": pos + Vector2(-38, -36),
		"text": "-%d" % roundi(damage_total),
		"ttl": 0.78,
		"duration": 0.78,
	})


func _next_combo_index() -> int:
	match str(player.get_state()):
		"attack1":
			return 2
		"attack2":
			return 3
	return 1


func _tick_pending_attack(delta: float) -> void:
	if pending_attack.is_empty():
		return
	pending_attack["elapsed"] = float(pending_attack.get("elapsed", 0.0)) + delta
	var attack: Dictionary = pending_attack.get("attack", {})
	if not bool(pending_attack.get("resolved", false)) and float(pending_attack["elapsed"]) >= float(attack.get("active_start", 0.0)) and player.is_attack_hitbox_active():
		pending_attack["resolved"] = true
		_resolve_pending_attack()
	if float(pending_attack.get("elapsed", 0.0)) >= float(attack.get("recovery_end", 0.0)):
		pending_attack.clear()


func _resolve_pending_attack() -> void:
	var attack: Dictionary = pending_attack.get("attack", {})
	var combo_index := int(pending_attack.get("combo_index", 1))
	var registry: RefCounted = DataRegistryScript.new()
	registry.load_from_path()
	var calculator: RefCounted = DamageCalculatorScript.new()
	var attacker: Dictionary = registry.get_record("char_yan_wugui")
	var hit_targets: Array[Node] = []
	for enemy in get_alive_enemies():
		if not _is_enemy_inside_attack(enemy, attack):
			continue
		if not player.try_register_hit(str(enemy.get_instance_id())):
			continue
		var result: Dictionary = calculator.calculate_direct_damage(attacker, attack, enemy.enemy_data)
		enemy.apply_damage_result(result)
		hit_targets.append(enemy)
		_spawn_impact_feedback(to_local(enemy.global_position), float(result.get("final_damage", 0.0)))
	_update_clear_state()
	var remaining := get_alive_enemies().size()
	room_message = "Room clear - exits open" if state == STATE_CLEARED else "Sword strike %d - %d enemies remain" % [combo_index, remaining]
	player_attack_resolved.emit(combo_index, hit_targets.size(), remaining)
	queue_redraw()


func _is_enemy_inside_attack(enemy: Node2D, attack: Dictionary) -> bool:
	var facing: Vector2 = player.get_facing_vector().normalized()
	if facing.is_zero_approx():
		facing = Vector2.RIGHT
	var perpendicular := facing.orthogonal()
	var relative: Vector2 = enemy.global_position - player.global_position
	var size: Array = attack.get("hitbox_size", [0.0, 0.0])
	var offset: Array = attack.get("hitbox_offset", [0.0, 0.0])
	var center_forward := float(offset[0])
	var center_side := float(offset[1])
	var forward_distance: float = relative.dot(facing)
	var side_distance: float = relative.dot(perpendicular)
	return absf(forward_distance - center_forward) <= float(size[0]) * 0.5 + 18.0 and absf(side_distance - center_side) <= float(size[1]) * 0.5 + 18.0


func _tick_effects(effects: Array[Dictionary], delta: float) -> void:
	for index in range(effects.size() - 1, -1, -1):
		effects[index]["ttl"] = float(effects[index]["ttl"]) - delta
		if float(effects[index]["ttl"]) <= 0.0:
			effects.remove_at(index)
