extends Node
class_name ProjectRegistry

const REGISTRY_PATH := "res://production_registry.json"

var records: Array = []


func _ready() -> void:
	if records.is_empty():
		load_registry()


func load_registry() -> bool:
	if not FileAccess.file_exists(REGISTRY_PATH):
		push_error("Missing production registry: %s" % REGISTRY_PATH)
		return false

	var file := FileAccess.open(REGISTRY_PATH, FileAccess.READ)
	if file == null:
		push_error("Unable to open production registry: %s" % REGISTRY_PATH)
		return false

	var parsed = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("production_registry.json must contain a JSON object.")
		return false

	var registry_records = parsed.get("records", [])
	if typeof(registry_records) != TYPE_ARRAY:
		push_error("production_registry.json records must be an array.")
		return false

	records = registry_records
	return true


func has_task(task_id: String) -> bool:
	for record in records:
		if typeof(record) == TYPE_DICTIONARY and record.get("task_id", "") == task_id:
			return true
	return false


func get_record(task_id: String) -> Dictionary:
	for record in records:
		if typeof(record) == TYPE_DICTIONARY and record.get("task_id", "") == task_id:
			return record
	return {}
