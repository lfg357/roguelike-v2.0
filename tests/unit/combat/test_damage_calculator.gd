extends SceneTree

const DataRegistryScript := preload("res://core/registry/data_registry.gd")
const DamageCalculatorScript := preload("res://gameplay/combat/damage_calculator.gd")

var failures: Array[String] = []


func _init() -> void:
	_check_yan_damage_formula()
	_finish()


func _check_yan_damage_formula() -> void:
	var registry: RefCounted = DataRegistryScript.new()
	if not registry.load_from_path():
		failures.append("TEST-COMBAT-DAMAGE-003 failed: data registry did not load.")
		return
	var attacker: Dictionary = registry.get_record("char_yan_wugui")
	var calculator: RefCounted = DamageCalculatorScript.new()
	var expected := {
		"atk_yan_combo_1": 9.0,
		"atk_yan_combo_2": 10.0,
		"atk_yan_combo_3": 14.5
	}
	for attack_id in expected.keys():
		var result: Dictionary = calculator.calculate_direct_damage(attacker, registry.get_record(attack_id))
		if not is_equal_approx(float(result["raw"]), expected[attack_id]):
			failures.append("TEST-COMBAT-DAMAGE-003 failed: raw damage mismatch for %s." % attack_id)
		if not is_equal_approx(float(result["final_damage"]), expected[attack_id]):
			failures.append("TEST-COMBAT-DAMAGE-003 failed: final damage mismatch for %s." % attack_id)
		if int(result["hitstop_ms"]) != 60:
			failures.append("TEST-COMBAT-FEEDBACK-005 failed: hitstop result mismatch for %s." % attack_id)


func _finish() -> void:
	if failures.is_empty():
		print("TEST-COMBAT-DAMAGE-003 PASS")
		print("TEST-COMBAT-FEEDBACK-005 PASS")
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		quit(1)
