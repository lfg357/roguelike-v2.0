extends SceneTree

const EnemyAIControllerScript := preload("res://gameplay/enemies/enemy_ai_controller.gd")
const DataRegistryScript := preload("res://core/registry/data_registry.gd")

var failures: Array[String] = []


func _init() -> void:
	_check_chase_ai()
	_check_ranged_ai()
	_check_attack_timeline_states()
	_finish()


func _check_chase_ai() -> void:
	var registry: RefCounted = DataRegistryScript.new()
	registry.load_from_path()
	var ai: RefCounted = EnemyAIControllerScript.new()
	var result: Dictionary = ai.update(Vector2.ZERO, Vector2(100, 0), registry.get_record("enemy_blade_spirit"), 0.016)
	if result["state"] != "chase":
		failures.append("TEST-ENEMY-AI-003 failed: chase enemy did not enter chase.")
	if not is_equal_approx(Vector2(result["velocity"]).length(), 180.0):
		failures.append("TEST-ENEMY-AI-003 failed: chase velocity does not use registered speed.")


func _check_ranged_ai() -> void:
	var registry: RefCounted = DataRegistryScript.new()
	registry.load_from_path()
	var ai: RefCounted = EnemyAIControllerScript.new()
	var result: Dictionary = ai.update(Vector2.ZERO, Vector2(60, 0), registry.get_record("enemy_dart_thrower"), 0.016)
	if result["state"] != "keep_range":
		failures.append("TEST-ENEMY-AI-003 failed: ranged enemy did not keep distance when too close.")
	if Vector2(result["velocity"]).x >= 0.0:
		failures.append("TEST-ENEMY-AI-003 failed: ranged enemy did not move away from close target.")


func _check_attack_timeline_states() -> void:
	var registry: RefCounted = DataRegistryScript.new()
	registry.load_from_path()
	var ai: RefCounted = EnemyAIControllerScript.new()
	var enemy_data: Dictionary = registry.get_record("enemy_blade_spirit")
	var windup: Dictionary = ai.update(Vector2.ZERO, Vector2(20, 0), enemy_data, 0.016)
	if windup["state"] != "windup":
		failures.append("TEST-ENEMY-AI-003 failed: enemy in range did not enter windup.")
	var attack: Dictionary = ai.update(Vector2.ZERO, Vector2(20, 0), enemy_data, 0.35)
	if attack["state"] != "attack" or not bool(attack["attack_ready"]):
		failures.append("TEST-ENEMY-AI-003 failed: windup did not advance to attack_ready.")
	var recovery: Dictionary = ai.update(Vector2.ZERO, Vector2(20, 0), enemy_data, 0.13)
	if recovery["state"] != "recovery":
		failures.append("TEST-ENEMY-AI-003 failed: attack did not advance to recovery.")
	ai.kill()
	var dead: Dictionary = ai.update(Vector2.ZERO, Vector2(20, 0), enemy_data, 1.0)
	if dead["state"] != "dead" or Vector2(dead["velocity"]) != Vector2.ZERO:
		failures.append("TEST-ENEMY-AI-003 failed: dead enemy still produced movement.")


func _finish() -> void:
	if failures.is_empty():
		print("TEST-ENEMY-AI-003 PASS")
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		quit(1)
