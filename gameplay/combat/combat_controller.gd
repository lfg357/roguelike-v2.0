extends RefCounted
class_name CombatController

const AttackTimelineScript := preload("res://gameplay/combat/attack_timeline.gd")

var timeline: RefCounted = AttackTimelineScript.new()
var active_attack: Dictionary = {}
var elapsed := 0.0
var hit_counts_by_target: Dictionary = {}


func start_attack(attack: Dictionary) -> bool:
	if not timeline.validate_attack(attack).is_empty():
		return false
	active_attack = attack
	elapsed = 0.0
	hit_counts_by_target.clear()
	return true


func advance(delta: float) -> void:
	if active_attack.is_empty():
		return
	elapsed += maxf(delta, 0.0)
	if timeline.is_recovered(active_attack, elapsed):
		active_attack = {}
		elapsed = 0.0
		hit_counts_by_target.clear()


func cancel_attack() -> void:
	active_attack = {}
	elapsed = 0.0
	hit_counts_by_target.clear()


func is_attacking() -> bool:
	return not active_attack.is_empty()


func is_hitbox_active() -> bool:
	if active_attack.is_empty():
		return false
	return timeline.is_hitbox_active(active_attack, elapsed)


func can_hit_target(target_id: String) -> bool:
	if active_attack.is_empty() or not is_hitbox_active():
		return false
	var current_hits := int(hit_counts_by_target.get(target_id, 0))
	return current_hits < int(active_attack.get("max_hits_per_target", 1))


func register_hit(target_id: String) -> bool:
	if not can_hit_target(target_id):
		return false
	hit_counts_by_target[target_id] = int(hit_counts_by_target.get(target_id, 0)) + 1
	return true


func get_cancel_targets() -> Array:
	if active_attack.is_empty():
		return []
	return timeline.get_cancel_targets(active_attack, elapsed)
