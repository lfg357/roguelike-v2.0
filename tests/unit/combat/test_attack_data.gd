extends SceneTree

const DataRegistryScript := preload("res://core/registry/data_registry.gd")
const AttackTimelineScript := preload("res://gameplay/combat/attack_timeline.gd")
const CombatControllerScript := preload("res://gameplay/combat/combat_controller.gd")

var failures: Array[String] = []


func _init() -> void:
	_check_attack_data_timeline()
	_check_controller_hit_counts()
	_finish()


func _check_attack_data_timeline() -> void:
	var registry: RefCounted = DataRegistryScript.new()
	if not registry.load_from_path():
		failures.append("TEST-COMBAT-ATTACKDATA-001 failed: data registry did not load.")
		return
	var timeline: RefCounted = AttackTimelineScript.new()
	var expected := {
		"atk_yan_combo_1": {"coefficient": 0.9, "active_start": 0.09, "active_end": 0.17, "recovery_end": 0.35, "size": Vector2(110, 70), "cancel_action": "attack2"},
		"atk_yan_combo_2": {"coefficient": 1.0, "active_start": 0.11, "active_end": 0.2, "recovery_end": 0.4, "size": Vector2(125, 80), "cancel_action": "attack3"},
		"atk_yan_combo_3": {"coefficient": 1.45, "active_start": 0.16, "active_end": 0.27, "recovery_end": 0.57, "size": Vector2(155, 70), "cancel_action": "dodge"}
	}
	for id in expected.keys():
		var attack: Dictionary = registry.get_record(id)
		if attack.is_empty():
			failures.append("TEST-COMBAT-ATTACKDATA-001 failed: missing %s." % id)
			continue
		var errors: Array[String] = timeline.validate_attack(attack)
		if not errors.is_empty():
			failures.append("TEST-COMBAT-ATTACKDATA-001 failed: %s" % "; ".join(errors))
		var spec: Dictionary = expected[id]
		if not is_equal_approx(float(attack["coefficient"]), spec["coefficient"]):
			failures.append("TEST-COMBAT-ATTACKDATA-001 failed: coefficient mismatch for %s." % id)
		if not is_equal_approx(float(attack["active_start"]), spec["active_start"]):
			failures.append("TEST-COMBAT-HITBOX-002 failed: active_start mismatch for %s." % id)
		if not is_equal_approx(float(attack["active_end"]), spec["active_end"]):
			failures.append("TEST-COMBAT-HITBOX-002 failed: active_end mismatch for %s." % id)
		if not is_equal_approx(float(attack["recovery_end"]), spec["recovery_end"]):
			failures.append("TEST-COMBAT-ATTACKDATA-001 failed: recovery_end mismatch for %s." % id)
		var size := Vector2(float(attack["hitbox_size"][0]), float(attack["hitbox_size"][1]))
		if not size.is_equal_approx(spec["size"]):
			failures.append("TEST-COMBAT-HITBOX-002 failed: hitbox size mismatch for %s." % id)
		var cancel_targets: Array = timeline.get_cancel_targets(attack, float(attack["cancel_windows"][0]["start"]))
		if not cancel_targets.has(spec["cancel_action"]):
			failures.append("TEST-COMBAT-ATTACKDATA-001 failed: cancel target mismatch for %s." % id)
		if int(attack.get("hitstop_ms", 0)) != 60:
			failures.append("TEST-COMBAT-FEEDBACK-005 failed: hitstop_ms mismatch for %s." % id)


func _check_controller_hit_counts() -> void:
	var registry: RefCounted = DataRegistryScript.new()
	registry.load_from_path()
	var controller: RefCounted = CombatControllerScript.new()
	var attack: Dictionary = registry.get_record("atk_yan_combo_1")
	if not controller.start_attack(attack):
		failures.append("TEST-COMBAT-HITBOX-002 failed: controller rejected valid attack.")
		return
	controller.advance(0.089)
	if controller.is_hitbox_active():
		failures.append("TEST-COMBAT-HITBOX-002 failed: hitbox active before startup finished.")
	controller.advance(0.001)
	if not controller.is_hitbox_active():
		failures.append("TEST-COMBAT-HITBOX-002 failed: hitbox inactive at active_start.")
	if not controller.register_hit("target_a"):
		failures.append("TEST-COMBAT-HITBOX-002 failed: first target hit rejected.")
	if controller.register_hit("target_a"):
		failures.append("TEST-COMBAT-HITBOX-002 failed: second same-target hit accepted.")
	if not controller.register_hit("target_b"):
		failures.append("TEST-COMBAT-HITBOX-002 failed: multi-target hit rejected.")
	controller.advance(0.081)
	if controller.is_hitbox_active():
		failures.append("TEST-COMBAT-HITBOX-002 failed: hitbox active after active_end.")


func _finish() -> void:
	if failures.is_empty():
		print("TEST-COMBAT-ATTACKDATA-001 PASS")
		print("TEST-COMBAT-HITBOX-002 PASS")
		print("TEST-COMBAT-FEEDBACK-005 PASS")
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		quit(1)
