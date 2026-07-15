extends RefCounted
class_name DataRegistry

const DATA_REGISTRY_PATH := "res://data/registry/data_registry.json"
const CURRENT_ENABLED_PHASE := "P0"
const VALID_PHASES := ["P0", "P1", "P2"]
const VALID_BALANCE_STATUS := ["DRAFT", "TESTING", "LOCKED", "DEPRECATED"]

var records: Array[Dictionary] = []
var records_by_id: Dictionary = {}


func load_from_path(path: String = DATA_REGISTRY_PATH) -> bool:
	var parsed := _read_json(path)
	if parsed.is_empty():
		return false

	var loaded_records: Array = parsed.get("records", [])
	if typeof(loaded_records) != TYPE_ARRAY:
		push_error("Data registry records must be an array.")
		return false

	records.clear()
	records_by_id.clear()
	for record in loaded_records:
		if typeof(record) != TYPE_DICTIONARY:
			push_error("Data registry contains a non-object record.")
			return false
		records.append(record)
		records_by_id[record.get("id", "")] = record
	return true


func validate() -> Array[String]:
	var errors: Array[String] = []
	var seen_ids: Dictionary = {}

	for record in records:
		var id := str(record.get("id", ""))
		if id.is_empty():
			errors.append("Record is missing id.")
			continue
		if not id.is_valid_identifier() or id.to_lower() != id:
			errors.append("Invalid data id: %s" % id)
		if seen_ids.has(id):
			errors.append("Duplicate data id: %s" % id)
		seen_ids[id] = true

		_validate_header(record, id, errors)
		_validate_references(record, id, errors)
		_validate_phase_gate(record, id, errors)

	return errors


func get_record(id: String) -> Dictionary:
	return records_by_id.get(id, {})


func has_record(id: String) -> bool:
	return records_by_id.has(id)


func _validate_header(record: Dictionary, id: String, errors: Array[String]) -> void:
	var required_fields := [
		"id",
		"schema",
		"schema_version",
		"content_version",
		"phase",
		"enabled",
		"balance_status",
		"requirement_ids",
		"design_sections",
		"prompt_ids",
		"asset_ids",
		"code_modules",
		"test_ids",
		"last_updated"
	]
	for field in required_fields:
		if not record.has(field):
			errors.append("%s missing required field: %s" % [id, field])

	if not VALID_PHASES.has(record.get("phase", "")):
		errors.append("%s has invalid phase: %s" % [id, record.get("phase", "")])
	if typeof(record.get("enabled", null)) != TYPE_BOOL:
		errors.append("%s enabled must be bool." % id)
	if not VALID_BALANCE_STATUS.has(record.get("balance_status", "")):
		errors.append("%s has invalid balance_status: %s" % [id, record.get("balance_status", "")])

	for array_field in ["requirement_ids", "design_sections", "prompt_ids", "asset_ids", "code_modules", "test_ids"]:
		if typeof(record.get(array_field, [])) != TYPE_ARRAY:
			errors.append("%s %s must be an array." % [id, array_field])


func _validate_references(record: Dictionary, id: String, errors: Array[String]) -> void:
	for field in ["requires_data_ids", "content_pool_ids"]:
		for referenced_id in record.get(field, []):
			if not records_by_id.has(referenced_id):
				errors.append("%s references missing data id %s in %s." % [id, referenced_id, field])


func _validate_phase_gate(record: Dictionary, id: String, errors: Array[String]) -> void:
	var phase := str(record.get("phase", ""))
	var enabled := bool(record.get("enabled", false))
	if enabled and VALID_PHASES.find(phase) > VALID_PHASES.find(CURRENT_ENABLED_PHASE):
		errors.append("%s enables future phase %s while current phase is %s." % [id, phase, CURRENT_ENABLED_PHASE])


func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		push_error("Missing JSON file: %s" % path)
		return {}

	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("Unable to open JSON file: %s" % path)
		return {}

	var parsed = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("JSON root must be an object: %s" % path)
		return {}
	return parsed
