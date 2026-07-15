extends Resource
class_name VFXProfile

@export var vfx_id: String = ""
@export var status: String = "PLACEHOLDER"
@export var renderer_type: String = "POLYGON_PLACEHOLDER"
@export var duration: float = 0.18
@export var impact_time: float = 0.05
@export var pool_size: int = 8
@export var color: Color = Color(0.9, 0.72, 0.35, 0.78)
@export var draw_radius: float = 22.0
@export var quality_group: String = "P0_PLACEHOLDER"


func validate_profile() -> Array[String]:
	var errors: Array[String] = []
	if vfx_id.is_empty():
		errors.append("vfx_id is empty")
	if status != "PLACEHOLDER":
		errors.append("P0 VFX profile must remain PLACEHOLDER")
	if duration <= 0.0:
		errors.append("duration must be positive")
	if impact_time < 0.0 or impact_time > duration:
		errors.append("impact_time must be inside duration")
	if pool_size <= 0:
		errors.append("pool_size must be positive")
	if draw_radius <= 0.0:
		errors.append("draw_radius must be positive")
	return errors
