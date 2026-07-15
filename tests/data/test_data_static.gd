extends SceneTree

const DataRegistryScript := preload("res://core/registry/data_registry.gd")

var failures: Array[String] = []


func _init() -> void:
	_check_file("res://data/schemas/data_record_header.schema.json", "TEST-DATA-SCHEMA-001")
	_check_file("res://data/schemas/data_registry_manifest.schema.json", "TEST-DATA-SCHEMA-001")
	_check_file("res://data/registry/data_registry.json", "TEST-DATA-REGISTRY-005")

	var registry: RefCounted = DataRegistryScript.new()
	if not registry.load_from_path():
		failures.append("TEST-DATA-REGISTRY-005 failed: data registry could not load.")
	else:
		var validation_errors: Array[String] = registry.validate()
		for error in validation_errors:
			failures.append(error)
		if not registry.has_record("registry_p0_data_manifest"):
			failures.append("TEST-DATA-REGISTRY-005 failed: registry_p0_data_manifest missing.")

	if failures.is_empty():
		print("TEST-DATA-SCHEMA-001 PASS")
		print("TEST-DATA-ID-002 PASS")
		print("TEST-DATA-REFERENCES-003 PASS")
		print("TEST-DATA-PHASE-004 PASS")
		print("TEST-DATA-REGISTRY-005 PASS")
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		quit(1)


func _check_file(path: String, test_id: String) -> void:
	if not FileAccess.file_exists(path):
		failures.append("%s failed: missing %s" % [test_id, path])
