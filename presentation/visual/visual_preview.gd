extends Node2D
class_name VisualPreview

const EntityVisualProfileScript := preload("res://presentation/visual/entity_visual_profile.gd")
const VFXProfileScript := preload("res://presentation/visual/vfx_profile.gd")

var entity_profiles: Array[EntityVisualProfile] = []
var vfx_manager: VFXManager


func _ready() -> void:
	_setup_profiles()
	_build_entity_preview()
	_build_vfx_preview()


func _setup_profiles() -> void:
	entity_profiles = [
		EntityVisualProfileScript.create_placeholder("visual_profile_yan_wugui_placeholder", "char_yan_wugui", Color(0.48, 0.74, 0.70, 1.0)),
		EntityVisualProfileScript.create_placeholder("visual_profile_enemy_placeholder", "enemy_blade_spirit", Color(0.72, 0.68, 0.48, 1.0)),
		EntityVisualProfileScript.create_placeholder("visual_profile_boss_placeholder", "boss_jinjia_general_p0", Color(0.78, 0.68, 0.36, 1.0))
	]
	vfx_manager = VFXManager.new()
	vfx_manager.name = "VFXManager"
	add_child(vfx_manager)
	var hit := VFXProfileScript.new()
	hit.vfx_id = "vfx_profile_hit_t1_placeholder"
	vfx_manager.register_profile(hit)


func _build_entity_preview() -> void:
	var root := Node2D.new()
	root.name = "EntityPreviewRoot"
	add_child(root)
	var index := 0
	for profile: EntityVisualProfile in entity_profiles:
		var body := _create_entity_body(profile)
		body.position = Vector2(180 + index * 120, 240)
		root.add_child(body)
		index += 1


func _build_vfx_preview() -> void:
	var root := Node2D.new()
	root.name = "VFXPreviewRoot"
	add_child(root)
	var instance := vfx_manager.spawn("vfx_profile_hit_t1_placeholder", {"position": Vector2(540, 240)})
	if instance != null:
		instance.reparent(root)


func _create_entity_body(profile: EntityVisualProfile) -> Node2D:
	var root := Node2D.new()
	root.name = profile.profile_id
	root.set_meta("visual_profile_id", profile.profile_id)
	root.set_meta("placeholder_only", true)
	var shadow := Polygon2D.new()
	shadow.name = "Shadow"
	shadow.color = Color(0.02, 0.02, 0.02, 0.32)
	shadow.polygon = PackedVector2Array([
		Vector2(-24, 16),
		Vector2(-12, 24),
		Vector2(12, 24),
		Vector2(24, 16),
		Vector2(12, 8),
		Vector2(-12, 8)
	])
	root.add_child(shadow)
	var body := Polygon2D.new()
	body.name = "Body"
	body.color = profile.default_color
	body.polygon = PackedVector2Array([
		Vector2(0, -36),
		Vector2(18, -10),
		Vector2(14, 18),
		Vector2(0, 30),
		Vector2(-14, 18),
		Vector2(-18, -10)
	])
	root.add_child(body)
	return root
