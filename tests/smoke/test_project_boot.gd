extends SceneTree

const MAIN_SCENE := "res://content/bootstrap/Main.tscn"

var failures: Array[String] = []


func _init() -> void:
	_check_file("project.godot")
	_check_file("production_registry.json")
	_check_file("core/registry/project_registry.gd")
	_check_file("core/boot/boot_manager.gd")
	_check_file("content/bootstrap/Main.tscn")

	var packed := load(MAIN_SCENE)
	if packed == null:
		failures.append("Unable to load main scene: %s" % MAIN_SCENE)
	elif not packed is PackedScene:
		failures.append("Main scene is not a PackedScene.")
	else:
		var instance: Node = packed.instantiate()
		root.add_child(instance)
		await process_frame
		var boot_manager := instance.get_node_or_null("BootManager")
		if boot_manager == null:
			failures.append("Main scene is missing BootManager.")
		elif not boot_manager.boot_complete:
			failures.append("BootManager did not complete boot.")
		instance.queue_free()

	if failures.is_empty():
		print("TEST-BOOT-MAIN-002 PASS")
		print("TEST-BOOT-EXIT-003 PASS")
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		quit(1)


func _check_file(path: String) -> void:
	if not FileAccess.file_exists(path):
		failures.append("Missing file: %s" % path)
