extends RefCounted
class_name PlayerMovement

const DEFAULT_MOVE_SPEED := 230.0

var move_speed := DEFAULT_MOVE_SPEED
var facing_vector := Vector2.RIGHT


func get_velocity(input_vector: Vector2) -> Vector2:
	if input_vector.is_zero_approx():
		return Vector2.ZERO
	var normalized_input := input_vector.normalized()
	facing_vector = normalized_input
	return normalized_input * move_speed


func integrate_position(origin: Vector2, input_vector: Vector2, delta: float) -> Vector2:
	return origin + get_velocity(input_vector) * delta
