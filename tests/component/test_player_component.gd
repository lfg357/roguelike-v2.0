extends SceneTree

const PLAYER_SCENE := "res://gameplay/characters/YanWuguiPlayer.tscn"
const PlayerStateScript := preload("res://gameplay/characters/player_state.gd")

var failures: Array[String] = []


func _init() -> void:
	_check_scene_instancing()
	_check_state_machine()
	_finish()


func _check_scene_instancing() -> void:
	var packed := load(PLAYER_SCENE)
	if packed == null or not packed is PackedScene:
		failures.append("TEST-PLAYER-COMPONENT-001 failed: player scene not loadable.")
		return
	var player: Node = packed.instantiate()
	root.add_child(player)
	await process_frame
	if player.get("character_id") != "char_yan_wugui":
		failures.append("TEST-PLAYER-COMPONENT-001 failed: character_id mismatch.")
	if not is_equal_approx(player.movement.move_speed, 230.0):
		failures.append("TEST-PLAYER-COMPONENT-001 failed: registered move_speed was not loaded.")
	if player.get_node_or_null("BodyRenderer") == null:
		failures.append("TEST-PLAYER-COMPONENT-001 failed: BodyRenderer missing.")
	if player.get_node_or_null("CollisionShape2D") == null:
		failures.append("TEST-PLAYER-COMPONENT-001 failed: CollisionShape2D missing.")
	player.queue_free()


func _check_state_machine() -> void:
	var state: RefCounted = PlayerStateScript.new()
	if state.current_state != "idle":
		failures.append("TEST-PLAYER-STATE-004 failed: initial state is not idle.")
	if not state.transition_to("run"):
		failures.append("TEST-PLAYER-STATE-004 failed: idle to run rejected.")
	if not state.transition_to("hurt"):
		failures.append("TEST-PLAYER-STATE-004 failed: run to hurt rejected.")
	if not state.transition_to("dead"):
		failures.append("TEST-PLAYER-STATE-004 failed: hurt to dead rejected.")
	if state.transition_to("idle"):
		failures.append("TEST-PLAYER-STATE-004 failed: dead to idle accepted.")


func _finish() -> void:
	if failures.is_empty():
		print("TEST-PLAYER-COMPONENT-001 PASS")
		print("TEST-PLAYER-STATE-004 PASS")
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		quit(1)
