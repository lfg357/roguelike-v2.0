extends RefCounted
class_name PlayerState

const IDLE := "idle"
const RUN := "run"
const HURT := "hurt"
const DEAD := "dead"

const ALLOWED_TRANSITIONS := {
	IDLE: [RUN, HURT, DEAD],
	RUN: [IDLE, HURT, DEAD],
	HURT: [IDLE, RUN, DEAD],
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
	if current_state == DEAD or current_state == HURT:
		return
	if input_vector.is_zero_approx():
		transition_to(IDLE)
	else:
		transition_to(RUN)
