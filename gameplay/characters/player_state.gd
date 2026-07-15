extends RefCounted
class_name PlayerState

const IDLE := "idle"
const RUN := "run"
const ATTACK_1 := "attack1"
const ATTACK_2 := "attack2"
const ATTACK_3 := "attack3"
const DODGE := "dodge"
const HURT := "hurt"
const DEAD := "dead"

const ALLOWED_TRANSITIONS := {
	IDLE: [RUN, ATTACK_1, DODGE, HURT, DEAD],
	RUN: [IDLE, ATTACK_1, DODGE, HURT, DEAD],
	ATTACK_1: [ATTACK_2, DODGE, IDLE, HURT, DEAD],
	ATTACK_2: [ATTACK_3, DODGE, IDLE, HURT, DEAD],
	ATTACK_3: [DODGE, IDLE, HURT, DEAD],
	DODGE: [IDLE, RUN, ATTACK_1, HURT, DEAD],
	HURT: [IDLE, RUN, DODGE, DEAD],
	DEAD: []
}

var current_state := IDLE


func can_transition_to(next_state: String) -> bool:
	return ALLOWED_TRANSITIONS.get(current_state, []).has(next_state)


func transition_to(next_state: String) -> bool:
	if current_state == next_state:
		return true
	if not can_transition_to(next_state):
		return false
	current_state = next_state
	return true


func sync_from_movement(input_vector: Vector2) -> void:
	if current_state == DEAD or current_state == HURT or current_state.begins_with("attack") or current_state == DODGE:
		return
	if input_vector.is_zero_approx():
		transition_to(IDLE)
	else:
		transition_to(RUN)
