extends RefCounted
class_name EnemyAIController

const IDLE := "idle"
const CHASE := "chase"
const KEEP_RANGE := "keep_range"
const WINDUP := "windup"
const ATTACK := "attack"
const RECOVERY := "recovery"
const DEAD := "dead"

var state := IDLE
var elapsed := 0.0
var facing_vector := Vector2.LEFT


func update(enemy_position: Vector2, target_position: Vector2, enemy_data: Dictionary, delta: float) -> Dictionary:
	if state == DEAD:
		return {"state": state, "velocity": Vector2.ZERO, "attack_ready": false}

	elapsed += maxf(delta, 0.0)
	var to_target := target_position - enemy_position
	var distance := to_target.length()
	if distance > 0.001:
		facing_vector = to_target.normalized()

	if state == WINDUP:
		if elapsed >= float(enemy_data.get("attack_windup", 0.0)):
			_set_state(ATTACK)
		return {"state": state, "velocity": Vector2.ZERO, "attack_ready": state == ATTACK}

	if state == ATTACK:
		if elapsed >= float(enemy_data.get("attack_duration", 0.0)):
			_set_state(RECOVERY)
		return {"state": state, "velocity": Vector2.ZERO, "attack_ready": true}

	if state == RECOVERY:
		if elapsed >= float(enemy_data.get("attack_recovery", 0.0)):
			_set_state(IDLE)
		return {"state": state, "velocity": Vector2.ZERO, "attack_ready": false}

	var detect_range := float(enemy_data.get("detect_range", 0.0))
	var attack_range := float(enemy_data.get("attack_range", 0.0))
	var ai_type := str(enemy_data.get("ai_type", "chase"))
	if ai_type == "ranged":
		var preferred_range := float(enemy_data.get("preferred_range", attack_range))
		if distance < preferred_range * 0.75:
			var retreat_velocity := _get_movement_velocity(to_target, distance, enemy_data)
			return {"state": state, "velocity": retreat_velocity, "attack_ready": false}
	if distance <= attack_range:
		_set_state(WINDUP)
		return {"state": state, "velocity": Vector2.ZERO, "attack_ready": false}
	if distance > detect_range:
		_set_state(IDLE)
		return {"state": state, "velocity": Vector2.ZERO, "attack_ready": false}

	var velocity := _get_movement_velocity(to_target, distance, enemy_data)
	return {"state": state, "velocity": velocity, "attack_ready": false}


func kill() -> void:
	_set_state(DEAD)


func _get_movement_velocity(to_target: Vector2, distance: float, enemy_data: Dictionary) -> Vector2:
	var ai_type := str(enemy_data.get("ai_type", "chase"))
	var speed := float(enemy_data.get("move_speed", 0.0))
	if ai_type == "ranged":
		var preferred_range := float(enemy_data.get("preferred_range", enemy_data.get("attack_range", 0.0)))
		if distance < preferred_range * 0.75:
			_set_state(KEEP_RANGE)
			return -to_target.normalized() * speed
		_set_state(CHASE)
		return to_target.normalized() * speed * 0.65
	if ai_type == "shielder":
		_set_state(CHASE)
		return to_target.normalized() * speed * 0.8
	_set_state(CHASE)
	return to_target.normalized() * speed


func _set_state(next_state: String) -> void:
	if state == next_state:
		return
	state = next_state
	elapsed = 0.0
