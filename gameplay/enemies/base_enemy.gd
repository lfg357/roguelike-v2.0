extends CharacterBody2D
class_name BaseEnemy

const DataRegistryScript := preload("res://core/registry/data_registry.gd")
const EnemyAIControllerScript := preload("res://gameplay/enemies/enemy_ai_controller.gd")

@export var enemy_id := "enemy_blade_spirit"
@export var placeholder_asset_id := "placeholder_enemy_body"

var enemy_data: Dictionary = {}
var ai_controller: RefCounted = EnemyAIControllerScript.new()
var current_hp := 0.0
var drop_claimed := false
var last_attack_ready := false
var hit_flash_time := 0.0
var death_cleanup_remaining := -1.0

@onready var body_renderer: Node2D = $BodyRenderer
@onready var collision_shape: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	load_enemy_data(enemy_id)
	add_to_group("enemy")


func _physics_process(delta: float) -> void:
	if hit_flash_time > 0.0:
		hit_flash_time = maxf(hit_flash_time - delta, 0.0)
		_refresh_placeholder_damage_tint()
	if ai_controller.state == "dead":
		velocity = Vector2.ZERO
		_tick_death_cleanup(delta)
		return
	var target := _get_target_position()
	var ai_result: Dictionary = ai_controller.update(global_position, target, enemy_data, delta)
	velocity = ai_result.get("velocity", Vector2.ZERO)
	last_attack_ready = bool(ai_result.get("attack_ready", false))
	_update_placeholder_facing()
	move_and_slide()


func load_enemy_data(id: String) -> bool:
	var registry: RefCounted = DataRegistryScript.new()
	if not registry.load_from_path():
		return false
	var record: Dictionary = registry.get_record(id)
	if record.is_empty() or record.get("schema", "") != "EnemyData":
		return false
	enemy_id = id
	enemy_data = record
	current_hp = float(record.get("max_hp", 0.0))
	return true


func apply_damage(amount: float) -> bool:
	if is_dead():
		return false
	current_hp = maxf(current_hp - maxf(amount, 0.0), 0.0)
	hit_flash_time = 0.16
	if current_hp <= 0.0:
		ai_controller.kill()
		velocity = Vector2.ZERO
		last_attack_ready = false
		death_cleanup_remaining = 0.48
		collision_shape.set_deferred("disabled", true)
		_refresh_placeholder_damage_tint()
	else:
		_refresh_placeholder_damage_tint()
	return true


func apply_damage_result(result: Dictionary) -> bool:
	return apply_damage(float(result.get("final_damage", 0.0)))


func is_dead() -> bool:
	return ai_controller.state == "dead"


func claim_stone_drop() -> Dictionary:
	if not is_dead() or drop_claimed:
		return {"claimed": false, "stone": 0}
	drop_claimed = true
	return {
		"claimed": true,
		"stone_min": int(enemy_data.get("stone_drop_min", 0)),
		"stone_max": int(enemy_data.get("stone_drop_max", 0))
	}


func get_ai_state() -> String:
	return ai_controller.state


func _get_target_position() -> Vector2:
	var players := get_tree().get_nodes_in_group("player")
	if players.is_empty():
		return global_position
	return players[0].global_position


func _update_placeholder_facing() -> void:
	var facing: Vector2 = ai_controller.facing_vector
	if facing.x < -0.01:
		body_renderer.scale.x = -1.0
	elif facing.x > 0.01:
		body_renderer.scale.x = 1.0


func _refresh_placeholder_damage_tint() -> void:
	if is_dead():
		body_renderer.modulate = Color(0.42, 0.42, 0.40, 0.50)
		body_renderer.rotation = 0.18
	elif hit_flash_time > 0.0:
		body_renderer.modulate = Color(1.35, 1.05, 0.78, 1.0)
	else:
		body_renderer.modulate = Color.WHITE
		body_renderer.rotation = 0.0


func _tick_death_cleanup(delta: float) -> void:
	if death_cleanup_remaining < 0.0:
		return
	death_cleanup_remaining = maxf(death_cleanup_remaining - delta, 0.0)
	var alpha := clampf(death_cleanup_remaining / 0.48, 0.0, 1.0)
	body_renderer.modulate.a = alpha * 0.5
	body_renderer.scale = Vector2.ONE * lerpf(0.72, 1.0, alpha)
	if death_cleanup_remaining <= 0.0:
		queue_free()
