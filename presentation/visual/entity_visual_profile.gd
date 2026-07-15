extends Resource
class_name EntityVisualProfile

@export var profile_id: String = ""
@export var owner_id: String = ""
@export var status: String = "PLACEHOLDER"
@export var renderer_type: String = "POLYGON_PLACEHOLDER"
@export var scene_path: String = ""
@export var logical_draw_size: Vector2 = Vector2(64, 64)
@export var default_color: Color = Color(0.5, 0.8, 0.75, 1.0)
@export var animation_clips: Array[AnimationClipSpec] = []
@export var anchor_points: Dictionary = {}


func validate_profile() -> Array[String]:
	var errors: Array[String] = []
	if profile_id.is_empty():
		errors.append("profile_id is empty")
	if owner_id.is_empty():
		errors.append("owner_id is empty")
	if status != "PLACEHOLDER":
		errors.append("P0 visual profile must remain PLACEHOLDER")
	if renderer_type.is_empty():
		errors.append("renderer_type is empty")
	if logical_draw_size.x <= 0.0 or logical_draw_size.y <= 0.0:
		errors.append("logical_draw_size must be positive")
	if animation_clips.is_empty():
		errors.append("at least one animation clip is required")
	for clip: AnimationClipSpec in animation_clips:
		errors.append_array(clip.validate_clip())
	return errors


static func create_placeholder(profile_id_value: String, owner_id_value: String, color: Color) -> EntityVisualProfile:
	var profile := EntityVisualProfile.new()
	profile.profile_id = profile_id_value
	profile.owner_id = owner_id_value
	profile.default_color = color
	profile.anchor_points = {
		"feet": Vector2(0, 24),
		"center": Vector2.ZERO,
		"hit": Vector2(18, -4)
	}
	var idle := AnimationClipSpec.new()
	idle.clip_id = "idle_placeholder"
	idle.frame_count = 1
	idle.frame_duration = 0.2
	idle.loop = true
	idle.anchor_points = profile.anchor_points
	profile.animation_clips = [idle]
	return profile
