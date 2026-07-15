extends RefCounted
class_name AttackTimeline

const REQUIRED_FIELDS := [
	"action_id",
	"combo_index",
	"startup",
	"active_start",
	"active_end",
	"recovery_end",
	"hitbox_shape",
	"hitbox_size",
	"hitbox_offset",
	"coefficient",
	"flat_damage",
	"poise_damage",
	"knockback_force",
	"max_hits_per_target",
	"hitstop_ms"
]


func validate_attack(attack: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	for field in REQUIRED_FIELDS:
		if not attack.has(field):
			errors.append("%s missing field %s." % [attack.get("id", "unknown_attack"), field])

	var active_start := float(attack.get("active_start", -1.0))
	var active_end := float(attack.get("active_end", -1.0))
	var recovery_end := float(attack.get("recovery_end", -1.0))
	if active_start <= 0.0:
		errors.append("%s active_start must be greater than 0." % attack.get("id", "unknown_attack"))
	if active_end <= active_start:
		errors.append("%s must satisfy active_start < active_end." % attack.get("id", "unknown_attack"))
	if recovery_end < active_end:
		errors.append("%s must satisfy active_end <= recovery_end." % attack.get("id", "unknown_attack"))
	if float(attack.get("startup", 0.0)) > active_start:
		errors.append("%s startup must not exceed active_start." % attack.get("id", "unknown_attack"))
	if int(attack.get("max_hits_per_target", 0)) < 1:
		errors.append("%s max_hits_per_target must be at least 1." % attack.get("id", "unknown_attack"))
	return errors


func is_hitbox_active(attack: Dictionary, elapsed: float) -> bool:
	return elapsed >= float(attack.get("active_start", 0.0)) and elapsed < float(attack.get("active_end", 0.0))


func is_recovered(attack: Dictionary, elapsed: float) -> bool:
	return elapsed >= float(attack.get("recovery_end", 0.0))


func get_cancel_targets(attack: Dictionary, elapsed: float) -> Array:
	for window in attack.get("cancel_windows", []):
		var start := float(window.get("start", 0.0))
		var end := float(window.get("end", 0.0))
		if elapsed >= start and elapsed <= end:
			return window.get("actions", [])
	return []
