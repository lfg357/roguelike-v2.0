extends CharacterBody2D
class_name YanWuguiPlayer

const PlayerMovementScript := preload("res://gameplay/characters/player_movement.gd")
const PlayerStateScript := preload("res://gameplay/characters/player_state.gd")
const DataRegistryScript := preload("res://core/registry/data_registry.gd")
const CombatControllerScript := preload("res://gameplay/combat/combat_controller.gd")

@export var character_id := "char_yan_wugui"
@export var placeholder_asset_id := "placeholder_yan_wugui_body"

var movement: RefCounted = PlayerMovementScript.new()
var state_machine: RefCounted = PlayerStateScript.new()
var combat_controller: RefCounted = CombatControllerScript.new()
var last_input_vector := Vector2.ZERO
var character_stats: Dictionary = {}
var attacks_by_combo: Dictionary = {}
var invulnerable_time_remaining := 0.0
var dodge_cooldown_remaining := 0.0
var dodge_time_remaining := 0.0
var dodge_distance_remaining := 0.0
var dodge_direction := Vector2.RIGHT
var dodge_visual_time_remaining := 0.0

@onready var body_renderer: Node2D = $BodyRenderer
@onready var hitbox_root: Node2D = $HitboxRoot
@onready var hitbox_shape: CollisionShape2D = $HitboxRoot/ActiveHitbox/CollisionShape2D


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	_load_registered_stats()
	add_to_group("player")


func _physics_process(delta: float) -> void:
	_tick_combat(delta)
	if state_machine.current_state == PlayerState.DODGE:
		_advance_dodge(delta)
		move_and_slide()
		return
	apply_movement_input(_read_input_vector())
	move_and_slide()


func apply_movement_input(input_vector: Vector2) -> void:
	last_input_vector = input_vector
	velocity = movement.get_velocity(input_vector)
	state_machine.sync_from_movement(input_vector)
	_update_placeholder_facing()


func get_state() -> String:
	return state_machine.current_state


func get_facing_vector() -> Vector2:
	return movement.facing_vector


func start_attack_by_combo(combo_index: int) -> bool:
	if not attacks_by_combo.has(combo_index):
		return false
	var attack: Dictionary = attacks_by_combo[combo_index]
	if not state_machine.transition_to(str(attack.get("action_id", ""))):
		return false
	if not combat_controller.start_attack(attack):
		state_machine.transition_to(PlayerState.IDLE)
		return false
	_apply_hitbox_from_attack(attack)
	return true


func is_attack_hitbox_active() -> bool:
	return combat_controller.is_hitbox_active()


func try_register_hit(target_id: String) -> bool:
	return combat_controller.register_hit(target_id)


func get_active_attack_id() -> String:
	return str(combat_controller.active_attack.get("id", ""))


func start_dodge() -> bool:
	if not can_dodge():
		return false
	if not state_machine.transition_to(PlayerState.DODGE):
		return false
	combat_controller.cancel_attack()
	var input_direction := _read_input_vector()
	if input_direction.is_zero_approx():
		input_direction = last_input_vector
	if input_direction.is_zero_approx():
		input_direction = get_facing_vector()
	dodge_direction = input_direction.normalized()
	movement.facing_vector = dodge_direction
	dodge_time_remaining = maxf(float(character_stats.get("dodge_iframe", 0.0)), 0.01)
	dodge_distance_remaining = float(character_stats.get("dodge_distance", 0.0))
	dodge_visual_time_remaining = dodge_time_remaining
	invulnerable_time_remaining = dodge_time_remaining
	dodge_cooldown_remaining = float(character_stats.get("dodge_cooldown", 0.0))
	_update_hitbox_enabled()
	queue_redraw()
	return true


func can_dodge() -> bool:
	return state_machine.current_state != PlayerState.DEAD and dodge_cooldown_remaining <= 0.0


func apply_hurt() -> bool:
	if state_machine.current_state == PlayerState.DEAD or is_invulnerable():
		return false
	if not state_machine.transition_to(PlayerState.HURT):
		return false
	invulnerable_time_remaining = float(character_stats.get("hurt_iframe", 0.0))
	return true


func is_invulnerable() -> bool:
	return invulnerable_time_remaining > 0.0


func _read_input_vector() -> Vector2:
	return Input.get_vector("move_left", "move_right", "move_up", "move_down")


func _update_placeholder_facing() -> void:
	var facing := get_facing_vector()
	if facing.x < -0.01:
		body_renderer.scale.x = -1.0
	elif facing.x > 0.01:
		body_renderer.scale.x = 1.0


func _load_registered_stats() -> void:
	var registry: RefCounted = DataRegistryScript.new()
	if registry.load_from_path():
		var character_record: Dictionary = registry.get_record(character_id)
		character_stats = character_record
		if character_record.has("move_speed"):
			movement.move_speed = float(character_record["move_speed"])
		for record in registry.records:
			if record.get("schema", "") == "AttackData" and record.get("owner_character_id", "") == character_id:
				attacks_by_combo[int(record.get("combo_index", 0))] = record


func _tick_combat(delta: float) -> void:
	if invulnerable_time_remaining > 0.0:
		invulnerable_time_remaining = maxf(invulnerable_time_remaining - delta, 0.0)
	if dodge_cooldown_remaining > 0.0:
		dodge_cooldown_remaining = maxf(dodge_cooldown_remaining - delta, 0.0)
	if dodge_visual_time_remaining > 0.0:
		dodge_visual_time_remaining = maxf(dodge_visual_time_remaining - delta, 0.0)
		queue_redraw()
	combat_controller.advance(delta)
	if not combat_controller.is_attacking() and state_machine.current_state.begins_with("attack"):
		state_machine.transition_to(PlayerState.IDLE)
	_update_hitbox_enabled()


func _advance_dodge(delta: float) -> void:
	if dodge_time_remaining <= 0.0 or dodge_distance_remaining <= 0.0:
		velocity = Vector2.ZERO
		state_machine.transition_to(PlayerState.IDLE)
		return
	var step_time := minf(delta, dodge_time_remaining)
	var dodge_speed := dodge_distance_remaining / maxf(dodge_time_remaining, 0.001)
	velocity = dodge_direction * dodge_speed
	dodge_time_remaining = maxf(dodge_time_remaining - step_time, 0.0)
	dodge_distance_remaining = maxf(dodge_distance_remaining - dodge_speed * step_time, 0.0)
	if dodge_time_remaining <= 0.0 or dodge_distance_remaining <= 0.0:
		state_machine.transition_to(PlayerState.IDLE)


func _draw() -> void:
	if dodge_visual_time_remaining <= 0.0:
		return
	var duration := maxf(float(character_stats.get("dodge_iframe", 0.5)), 0.01)
	var alpha := clampf(dodge_visual_time_remaining / duration, 0.0, 1.0)
	for index in range(1, 4):
		var offset := -dodge_direction * float(index) * 24.0
		draw_circle(offset, 13.0 - index * 1.5, Color(0.30, 0.72, 0.68, alpha * (0.28 - index * 0.05)))
		draw_line(offset - dodge_direction.orthogonal() * 11.0, offset + dodge_direction.orthogonal() * 11.0, Color(0.88, 0.78, 0.48, alpha * 0.30), 2.0)


func _apply_hitbox_from_attack(attack: Dictionary) -> void:
	var shape := hitbox_shape.shape as RectangleShape2D
	if shape != null:
		var size: Array = attack.get("hitbox_size", [0.0, 0.0])
		shape.size = Vector2(float(size[0]), float(size[1]))
	var offset: Array = attack.get("hitbox_offset", [0.0, 0.0])
	var facing_sign := -1.0 if get_facing_vector().x < 0.0 else 1.0
	hitbox_shape.position = Vector2(float(offset[0]) * facing_sign, float(offset[1]))
	_update_hitbox_enabled()


func _update_hitbox_enabled() -> void:
	hitbox_shape.disabled = not combat_controller.is_hitbox_active()
