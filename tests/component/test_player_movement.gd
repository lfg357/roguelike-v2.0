extends SceneTree

const PLAYER_SCENE := "res://gameplay/characters/YanWuguiPlayer.tscn"
const PlayerMovementScript := preload("res://gameplay/characters/player_movement.gd")

var failures: Array[String] = []


func _init() -> void:
	_check_movement_math()
	_check_player_facing_and_state()
	_finish()


func _check_movement_math() -> void:
	var movement: RefCounted = PlayerMovementScript.new()
	var velocity: Vector2 = movement.get_velocity(Vector2.RIGHT)
	if not is_equal_approx(velocity.length(), 230.0):
		failures.append("TEST-PLAYER-MOVEMENT-002 failed: move speed is not 230px/s.")
	var diagonal_velocity: Vector2 = movement.get_velocity(Vector2(1.0, 1.0))
	if not is_equal_approx(diagonal_velocity.length(), 230.0):
		failures.append("TEST-PLAYER-MOVEMENT-002 failed: diagonal movement is not normalized.")
	var one_second: Vector2 = movement.integrate_position(Vector2.ZERO, Vector2.RIGHT, 1.0)
	var two_halves: Vector2 = movement.integrate_position(
		movement.integrate_position(Vector2.ZERO, Vector2.RIGHT, 0.5),
		Vector2.RIGHT,
		0.5
	)
	if not one_second.is_equal_approx(two_halves):
		failures.append("TEST-PLAYER-MOVEMENT-002 failed: movement integration depends on frame slice.")


func _check_player_facing_and_state() -> void:
	var packed := load(PLAYER_SCENE)
	if packed == null or not packed is PackedScene:
		failures.append("TEST-PLAYER-FACING-003 failed: player scene not loadable.")
		return
	var player: Node = packed.instantiate()
	root.add_child(player)
	await process_frame
	player.apply_movement_input(Vector2.LEFT)
	if not player.get_facing_vector().is_equal_approx(Vector2.LEFT):
		failures.append("TEST-PLAYER-FACING-003 failed: left input did not update facing.")
	if player.get_state() != "run":
		failures.append("TEST-PLAYER-STATE-004 failed: moving player did not enter run.")
	player.apply_movement_input(Vector2.ZERO)
	if not player.get_facing_vector().is_equal_approx(Vector2.LEFT):
		failures.append("TEST-PLAYER-FACING-003 failed: idle lost last facing.")
	if player.get_state() != "idle":
		failures.append("TEST-PLAYER-STATE-004 failed: zero input did not enter idle.")
	player.queue_free()


func _finish() -> void:
	if failures.is_empty():
		print("TEST-PLAYER-MOVEMENT-002 PASS")
		print("TEST-PLAYER-FACING-003 PASS")
		print("TEST-PLAYER-STATE-004 PASS")
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		quit(1)
