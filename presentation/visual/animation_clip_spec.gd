extends Resource
class_name AnimationClipSpec

@export var clip_id: String = ""
@export var frame_count: int = 1
@export var frame_duration: float = 0.1
@export var loop: bool = false
@export var anchor_points: Dictionary = {}


func validate_clip() -> Array[String]:
	var errors: Array[String] = []
	if clip_id.is_empty():
		errors.append("clip_id is empty")
	if frame_count <= 0:
		errors.append("frame_count must be positive")
	if frame_duration <= 0.0:
		errors.append("frame_duration must be positive")
	return errors
