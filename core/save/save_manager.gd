extends RefCounted
class_name SaveManager

const PROJECT_ID := "xiantu_moyuan"
const SAVE_SCHEMA := "P0SessionSave"
const SAVE_SCHEMA_VERSION := "1.0"
const DATA_VERSION := "0.1.0"
const DEFAULT_SAVE_PATH := "user://p0_session_save.json"


func build_session_payload(session_summary: Dictionary) -> Dictionary:
	return {
		"project_id": PROJECT_ID,
		"schema": SAVE_SCHEMA,
		"schema_version": SAVE_SCHEMA_VERSION,
		"data_version": DATA_VERSION,
		"saved_at_unix": Time.get_unix_time_from_system(),
		"session": session_summary.duplicate(true),
	}


func save_session(session_summary: Dictionary, save_path := DEFAULT_SAVE_PATH) -> Dictionary:
	return save_payload(build_session_payload(session_summary), save_path)


func save_payload(payload: Dictionary, save_path := DEFAULT_SAVE_PATH) -> Dictionary:
	var validation_error := validate_payload(payload)
	if not validation_error.is_empty():
		return _result("FAIL", {}, "", validation_error)

	var dir_path := save_path.get_base_dir()
	var absolute_dir_path := ProjectSettings.globalize_path(dir_path)
	if not DirAccess.dir_exists_absolute(absolute_dir_path):
		var mkdir_error := DirAccess.make_dir_recursive_absolute(absolute_dir_path)
		if mkdir_error != OK:
			return _result("FAIL", {}, "", "Could not create save directory: %s" % dir_path)

	var temp_path := "%s.tmp" % save_path
	var backup_path := "%s.bak" % save_path
	var file := FileAccess.open(temp_path, FileAccess.WRITE)
	if file == null:
		return _result("FAIL", {}, "", "Could not open temp save for writing: %s" % temp_path)
	file.store_string(JSON.stringify(payload, "\t"))
	file.close()

	if FileAccess.file_exists(save_path):
		var copy_error := DirAccess.copy_absolute(_absolute(save_path), _absolute(backup_path))
		if copy_error != OK:
			DirAccess.remove_absolute(_absolute(temp_path))
			return _result("FAIL", {}, "", "Could not create save backup: %s" % backup_path)

	var rename_error := DirAccess.rename_absolute(_absolute(temp_path), _absolute(save_path))
	if rename_error != OK:
		DirAccess.remove_absolute(_absolute(temp_path))
		return _result("FAIL", {}, "", "Could not promote temp save to active save.")
	return _result("PASS", payload, save_path, "")


func load_session(save_path := DEFAULT_SAVE_PATH) -> Dictionary:
	var current := _load_payload_from_path(save_path)
	if current.get("status", "") == "PASS":
		return current

	var backup_path := "%s.bak" % save_path
	var backup := _load_payload_from_path(backup_path)
	if backup.get("status", "") == "PASS":
		backup["status"] = "RECOVERED"
		backup["error"] = current.get("error", "")
		return backup
	return current


func validate_payload(payload: Dictionary) -> String:
	if payload.get("project_id", "") != PROJECT_ID:
		return "Wrong project_id."
	if payload.get("schema", "") != SAVE_SCHEMA:
		return "Wrong save schema."
	if payload.get("schema_version", "") != SAVE_SCHEMA_VERSION:
		return "Unsupported save schema version."
	if payload.get("data_version", "") != DATA_VERSION:
		return "Unsupported data version."
	var session: Dictionary = payload.get("session", {})
	if session.is_empty():
		return "Missing session payload."
	if str(session.get("seed", "")).is_empty():
		return "Missing session seed."
	if str(session.get("current_node_id", "")).is_empty():
		return "Missing current node id."
	if str(session.get("state", "")).is_empty():
		return "Missing session state."
	return ""


func _load_payload_from_path(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return _result("EMPTY", {}, path, "Save file does not exist.")
	var text := FileAccess.get_file_as_string(path)
	var json := JSON.new()
	var parse_error := json.parse(text)
	if parse_error != OK:
		return _result("FAIL", {}, path, "Save file is not valid JSON.")
	var parsed = json.data
	if typeof(parsed) != TYPE_DICTIONARY:
		return _result("FAIL", {}, path, "Save file is not valid JSON.")
	var payload: Dictionary = parsed
	var validation_error := validate_payload(payload)
	if not validation_error.is_empty():
		return _result("FAIL", {}, path, validation_error)
	return _result("PASS", payload, path, "")


func _result(status: String, payload: Dictionary, source_path: String, error: String) -> Dictionary:
	return {
		"status": status,
		"payload": payload,
		"source_path": source_path,
		"error": error,
	}


func _absolute(path: String) -> String:
	return ProjectSettings.globalize_path(path)
