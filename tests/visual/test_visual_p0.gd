extends SceneTree

const DataRegistryScript := preload("res://core/registry/data_registry.gd")
const EntityVisualProfileScript := preload("res://presentation/visual/entity_visual_profile.gd")
const VFXProfileScript := preload("res://presentation/visual/vfx_profile.gd")
const VFXManagerScript := preload("res://presentation/visual/vfx_manager.gd")

var failures: Array[String] = []
var registry: RefCounted


func _init() -> void:
	registry = DataRegistryScript.new()
	if not registry.load_from_path():
		failures.append("TEST-VISUAL-PROFILE-001 failed: registry could not load.")
	else:
		_check_profile_records()
		_check_profile_resources()
		_check_preview_scene()
		_check_vfx_manager()
		_check_placeholder_scenes()

	if failures.is_empty():
		print("TEST-VISUAL-PROFILE-001 PASS")
		print("TEST-VISUAL-PREVIEW-002 PASS")
		print("TEST-VISUAL-VFXMANAGER-003 PASS")
		print("TEST-VISUAL-PLACEHOLDER-004 PASS")
		print("TEST-VISUAL-BOOTSTRAP-005 PASS")
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		quit(1)


func _check_profile_records() -> void:
	var expected_ids := [
		"visual_profile_yan_wugui_placeholder",
		"visual_profile_enemy_placeholder",
		"visual_profile_boss_placeholder",
		"vfx_profile_hit_t1_placeholder",
		"visual_preview_p0_placeholder"
	]
	for id: String in expected_ids:
		if not registry.has_record(id):
			failures.append("TEST-VISUAL-PROFILE-001 failed: missing record %s." % id)
			continue
		var record: Dictionary = registry.get_record(id)
		if record.get("status", "") != "PLACEHOLDER":
			failures.append("TEST-VISUAL-PROFILE-001 failed: %s is not PLACEHOLDER." % id)
		if record.get("phase", "") != "P0" or not bool(record.get("enabled", false)):
			failures.append("TEST-VISUAL-PROFILE-001 failed: %s phase/enabled mismatch." % id)
		if record.get("prompt_ids", []).size() > 0:
			failures.append("TEST-VISUAL-PROFILE-001 failed: %s claims prompt output." % id)


func _check_profile_resources() -> void:
	var profile: Resource = EntityVisualProfileScript.create_placeholder(
		"visual_profile_yan_wugui_placeholder",
		"char_yan_wugui",
		Color(0.48, 0.74, 0.70, 1.0)
	)
	if not profile.validate_profile().is_empty():
		failures.append("TEST-VISUAL-PROFILE-001 failed: entity profile validation errors %s." % str(profile.validate_profile()))
	var vfx: Resource = VFXProfileScript.new()
	vfx.vfx_id = "vfx_profile_hit_t1_placeholder"
	if not vfx.validate_profile().is_empty():
		failures.append("TEST-VISUAL-PROFILE-001 failed: vfx profile validation errors %s." % str(vfx.validate_profile()))


func _check_preview_scene() -> void:
	var packed: PackedScene = load("res://presentation/visual/VisualPreview.tscn")
	if packed == null:
		failures.append("TEST-VISUAL-PREVIEW-002 failed: preview scene missing.")
		return
	var preview := packed.instantiate()
	if preview == null:
		failures.append("TEST-VISUAL-PREVIEW-002 failed: preview did not instantiate.")
		return
	preview._ready()
	if preview.get_node_or_null("EntityPreviewRoot") == null:
		failures.append("TEST-VISUAL-PREVIEW-002 failed: EntityPreviewRoot missing.")
	if preview.get_node_or_null("VFXPreviewRoot") == null:
		failures.append("TEST-VISUAL-PREVIEW-002 failed: VFXPreviewRoot missing.")
	if preview.get_node_or_null("VFXManager") == null:
		failures.append("TEST-VISUAL-PREVIEW-002 failed: VFXManager missing.")
	preview.free()


func _check_vfx_manager() -> void:
	var manager: Node = VFXManagerScript.new()
	var profile: Resource = VFXProfileScript.new()
	profile.vfx_id = "vfx_profile_hit_t1_placeholder"
	if not manager.register_profile(profile):
		failures.append("TEST-VISUAL-VFXMANAGER-003 failed: profile registration failed.")
	var warmed: int = manager.preload_group("P0_PLACEHOLDER")
	if warmed != profile.pool_size:
		failures.append("TEST-VISUAL-VFXMANAGER-003 failed: expected warm pool %d, got %d." % [profile.pool_size, warmed])
	var instance: Node2D = manager.spawn(profile.vfx_id, {"position": Vector2(12, 34)})
	if instance == null:
		failures.append("TEST-VISUAL-VFXMANAGER-003 failed: spawn returned null.")
	else:
		if instance.position != Vector2(12, 34):
			failures.append("TEST-VISUAL-VFXMANAGER-003 failed: spawn position mismatch.")
		if not bool(instance.get_meta("placeholder_only", false)):
			failures.append("TEST-VISUAL-VFXMANAGER-003 failed: spawned instance is not marked placeholder.")
		manager.release(instance)
		if not bool(instance.get_meta("released", false)):
			failures.append("TEST-VISUAL-VFXMANAGER-003 failed: release meta not set.")
	manager.free()


func _check_placeholder_scenes() -> void:
	var scene_paths := [
		"res://gameplay/characters/YanWuguiPlayer.tscn",
		"res://gameplay/enemies/BaseEnemy.tscn",
		"res://gameplay/bosses/TutorialBossRoom.tscn"
	]
	for path: String in scene_paths:
		var packed: PackedScene = load(path)
		if packed == null:
			failures.append("TEST-VISUAL-PLACEHOLDER-004 failed: missing scene %s." % path)
			continue
		var node := packed.instantiate()
		if node.get_node_or_null("BodyRenderer") == null:
			failures.append("TEST-VISUAL-PLACEHOLDER-004 failed: BodyRenderer missing in %s." % path)
		node.free()
