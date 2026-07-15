extends SceneTree

const PLAYER_SCENE := "res://gameplay/characters/YanWuguiPlayer.tscn"

var failures: Array[String] = []


func _init() -> void:
	await _check_player_combat_skeleton()
	_finish()


func _check_player_combat_skeleton() -> void:
	var packed := load(PLAYER_SCENE)
	if packed == null or not packed is PackedScene:
		failures.append("TEST-COMBAT-HURT-DODGE-004 failed: player scene not loadable.")
		return
	var player: Node = packed.instantiate()
	root.add_child(player)
	await player.ready
	if player.get_node_or_null("HitboxRoot/ActiveHitbox/CollisionShape2D") == null:
		failures.append("TEST-COMBAT-HITBOX-002 failed: hitbox skeleton missing.")
	if not player.start_attack_by_combo(1):
		failures.append("TEST-COMBAT-ATTACKDATA-001 failed: player could not start combo attack 1.")
	if player.get_state() != "attack1":
		failures.append("TEST-COMBAT-ATTACKDATA-001 failed: player did not enter attack1.")
	player._tick_combat(0.089)
	if player.is_attack_hitbox_active():
		failures.append("TEST-COMBAT-HITBOX-002 failed: player hitbox active before active_start.")
	player._tick_combat(0.001)
	if not player.is_attack_hitbox_active():
		failures.append("TEST-COMBAT-HITBOX-002 failed: player hitbox inactive at active_start.")
	if not player.try_register_hit("target_a"):
		failures.append("TEST-COMBAT-HITBOX-002 failed: player first hit rejected.")
	if player.try_register_hit("target_a"):
		failures.append("TEST-COMBAT-HITBOX-002 failed: player duplicate target hit accepted.")
	if not player.start_dodge():
		failures.append("TEST-COMBAT-HURT-DODGE-004 failed: dodge was rejected.")
	if player.is_attack_hitbox_active():
		failures.append("TEST-COMBAT-HURT-DODGE-004 failed: dodge did not cancel active hitbox.")
	if not player.is_invulnerable():
		failures.append("TEST-COMBAT-HURT-DODGE-004 failed: dodge did not grant iframe.")
	if player.apply_hurt():
		failures.append("TEST-COMBAT-HURT-DODGE-004 failed: hurt applied during iframe.")
	player._tick_combat(0.5)
	if player.is_invulnerable():
		failures.append("TEST-COMBAT-HURT-DODGE-004 failed: dodge iframe did not expire.")
	if not player.apply_hurt():
		failures.append("TEST-COMBAT-HURT-DODGE-004 failed: hurt was rejected after iframe expired.")
	if not player.is_invulnerable():
		failures.append("TEST-COMBAT-HURT-DODGE-004 failed: hurt did not grant hurt iframe.")
	player.queue_free()


func _finish() -> void:
	if failures.is_empty():
		print("TEST-COMBAT-ATTACKDATA-001 PASS")
		print("TEST-COMBAT-HITBOX-002 PASS")
		print("TEST-COMBAT-HURT-DODGE-004 PASS")
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		quit(1)
