extends SceneTree

const ENEMY_SCENE := "res://gameplay/enemies/BaseEnemy.tscn"
const DataRegistryScript := preload("res://core/registry/data_registry.gd")
const DamageCalculatorScript := preload("res://gameplay/combat/damage_calculator.gd")

var failures: Array[String] = []


func _init() -> void:
	_check_enemy_data_and_scene()
	_check_damage_death_and_drop()
	_finish()


func _check_enemy_data_and_scene() -> void:
	var registry: RefCounted = DataRegistryScript.new()
	if not registry.load_from_path():
		failures.append("TEST-ENEMY-DATA-001 failed: data registry did not load.")
		return
	var expected := {
		"enemy_blade_spirit": {"hp": 28.0, "attack": 10.0, "speed": 180.0, "ai": "chase"},
		"enemy_bronze_guard": {"hp": 46.0, "attack": 8.0, "speed": 145.0, "ai": "shielder"},
		"enemy_dart_thrower": {"hp": 22.0, "attack": 12.0, "speed": 160.0, "ai": "ranged"}
	}
	for id in expected.keys():
		var record: Dictionary = registry.get_record(id)
		if record.is_empty():
			failures.append("TEST-ENEMY-DATA-001 failed: missing %s." % id)
			continue
		var spec: Dictionary = expected[id]
		if record.get("schema", "") != "EnemyData":
			failures.append("TEST-ENEMY-DATA-001 failed: %s schema mismatch." % id)
		if not is_equal_approx(float(record["max_hp"]), spec["hp"]):
			failures.append("TEST-ENEMY-DATA-001 failed: %s max_hp mismatch." % id)
		if not is_equal_approx(float(record["attack"]), spec["attack"]):
			failures.append("TEST-ENEMY-DATA-001 failed: %s attack mismatch." % id)
		if not is_equal_approx(float(record["move_speed"]), spec["speed"]):
			failures.append("TEST-ENEMY-DATA-001 failed: %s move_speed mismatch." % id)
		if record.get("ai_type", "") != spec["ai"]:
			failures.append("TEST-ENEMY-DATA-001 failed: %s ai_type mismatch." % id)
		if int(record.get("stone_drop_min", 0)) > int(record.get("stone_drop_max", 0)):
			failures.append("TEST-ENEMY-DROP-005 failed: %s drop range invalid." % id)

	var packed := load(ENEMY_SCENE)
	if packed == null or not packed is PackedScene:
		failures.append("TEST-ENEMY-COMPONENT-002 failed: BaseEnemy scene not loadable.")
		return
	var enemy: Node = packed.instantiate()
	enemy.load_enemy_data("enemy_blade_spirit")
	if enemy.get_node_or_null("CollisionShape2D") == null:
		failures.append("TEST-ENEMY-COMPONENT-002 failed: CollisionShape2D missing.")
	if enemy.get_node_or_null("BodyRenderer") == null:
		failures.append("TEST-ENEMY-COMPONENT-002 failed: BodyRenderer missing.")
	if enemy.get("enemy_id") != "enemy_blade_spirit":
		failures.append("TEST-ENEMY-COMPONENT-002 failed: default enemy_id mismatch.")
	if not is_equal_approx(enemy.current_hp, 28.0):
		failures.append("TEST-ENEMY-COMPONENT-002 failed: default enemy hp not loaded.")
	enemy.queue_free()


func _check_damage_death_and_drop() -> void:
	var registry: RefCounted = DataRegistryScript.new()
	registry.load_from_path()
	var packed := load(ENEMY_SCENE)
	var enemy: Node = packed.instantiate()
	enemy.load_enemy_data("enemy_blade_spirit")
	var calculator: RefCounted = DamageCalculatorScript.new()
	var damage_result: Dictionary = calculator.calculate_direct_damage(
		registry.get_record("char_yan_wugui"),
		registry.get_record("atk_yan_combo_3"),
		enemy.enemy_data
	)
	enemy.apply_damage_result(damage_result)
	enemy.apply_damage_result(damage_result)
	if not enemy.is_dead():
		failures.append("TEST-ENEMY-HURT-DEATH-004 failed: enemy did not die after lethal combat damage.")
	var drop: Dictionary = enemy.claim_stone_drop()
	if not bool(drop.get("claimed", false)):
		failures.append("TEST-ENEMY-DROP-005 failed: first drop claim rejected.")
	if int(drop.get("stone_min", 0)) != 3 or int(drop.get("stone_max", 0)) != 5:
		failures.append("TEST-ENEMY-DROP-005 failed: drop range mismatch.")
	if bool(enemy.claim_stone_drop().get("claimed", false)):
		failures.append("TEST-ENEMY-DROP-005 failed: duplicate drop claim accepted.")
	enemy.queue_free()


func _finish() -> void:
	if failures.is_empty():
		print("TEST-ENEMY-DATA-001 PASS")
		print("TEST-ENEMY-COMPONENT-002 PASS")
		print("TEST-ENEMY-HURT-DEATH-004 PASS")
		print("TEST-ENEMY-DROP-005 PASS")
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		quit(1)
