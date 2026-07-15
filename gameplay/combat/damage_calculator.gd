extends RefCounted
class_name DamageCalculator


func calculate_direct_damage(attacker_stats: Dictionary, attack: Dictionary, target_stats: Dictionary = {}) -> Dictionary:
	var raw := float(attacker_stats.get("attack", 0.0)) * float(attack.get("coefficient", 0.0)) + float(attack.get("flat_damage", 0.0))
	var scaled := raw * float(attack.get("skill_multiplier", 1.0)) * float(attack.get("additive_damage_group", 1.0))
	var final_damage := scaled
	if target_stats.has("damage_reduction"):
		final_damage *= 1.0 - clampf(float(target_stats["damage_reduction"]), 0.0, 0.95)
	return {
		"raw": raw,
		"scaled": scaled,
		"final_damage": maxf(final_damage, 0.0),
		"poise_damage": float(attack.get("poise_damage", 0.0)),
		"knockback_force": float(attack.get("knockback_force", 0.0)),
		"hitstop_ms": int(attack.get("hitstop_ms", 0))
	}
