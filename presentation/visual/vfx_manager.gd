extends Node
class_name VFXManager

var quality_level: String = "medium"
var profiles: Dictionary = {}
var pool: Dictionary = {}


func register_profile(profile: VFXProfile) -> bool:
	if profile == null:
		return false
	if not profile.validate_profile().is_empty():
		return false
	profiles[profile.vfx_id] = profile
	if not pool.has(profile.vfx_id):
		pool[profile.vfx_id] = []
	return true


func request_profile(vfx_id: String) -> VFXProfile:
	return profiles.get(vfx_id, null)


func preload_group(group_id: String) -> int:
	var warmed := 0
	for profile: VFXProfile in profiles.values():
		if profile.quality_group != group_id:
			continue
		var bucket: Array = pool.get(profile.vfx_id, [])
		while bucket.size() < profile.pool_size:
			bucket.append(_create_placeholder_instance(profile))
			warmed += 1
		pool[profile.vfx_id] = bucket
	return warmed


func spawn(vfx_id: String, context: Dictionary = {}) -> Node2D:
	var profile: VFXProfile = request_profile(vfx_id)
	if profile == null:
		return null
	var bucket: Array = pool.get(vfx_id, [])
	var instance: Node2D
	if bucket.is_empty():
		instance = _create_placeholder_instance(profile)
	else:
		instance = bucket.pop_back()
	pool[vfx_id] = bucket
	instance.visible = true
	instance.position = context.get("position", Vector2.ZERO)
	instance.set_meta("vfx_id", vfx_id)
	instance.set_meta("released", false)
	if instance.get_parent() == null:
		add_child(instance)
	return instance


func release(instance: Node2D) -> void:
	if instance == null:
		return
	var vfx_id: String = String(instance.get_meta("vfx_id", ""))
	if vfx_id.is_empty() or not profiles.has(vfx_id):
		instance.queue_free()
		return
	instance.visible = false
	instance.set_meta("released", true)
	if instance.get_parent() == self:
		remove_child(instance)
	var bucket: Array = pool.get(vfx_id, [])
	bucket.append(instance)
	pool[vfx_id] = bucket


func set_quality(level: String) -> void:
	if ["low", "medium", "high"].has(level):
		quality_level = level


func _create_placeholder_instance(profile: VFXProfile) -> Node2D:
	var root := Node2D.new()
	root.name = "%sInstance" % profile.vfx_id
	root.set_meta("vfx_id", profile.vfx_id)
	root.set_meta("placeholder_only", true)
	var burst := Polygon2D.new()
	burst.name = "PlaceholderBurst"
	burst.color = profile.color
	var radius := profile.draw_radius
	burst.polygon = PackedVector2Array([
		Vector2(0, -radius),
		Vector2(radius * 0.42, -radius * 0.28),
		Vector2(radius, 0),
		Vector2(radius * 0.42, radius * 0.28),
		Vector2(0, radius),
		Vector2(-radius * 0.42, radius * 0.28),
		Vector2(-radius, 0),
		Vector2(-radius * 0.42, -radius * 0.28)
	])
	root.add_child(burst)
	return root
