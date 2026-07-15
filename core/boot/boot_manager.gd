extends Node
class_name BootManager

signal boot_completed

const BOOTSTRAP_TASK_ID := "TASK-P0-BOOTSTRAP-001"

var registry: Node
var boot_complete := false


func configure(project_registry: Node) -> void:
	registry = project_registry


func boot() -> void:
	if registry == null:
		push_error("BootManager requires ProjectRegistry before boot.")
		return

	if not registry.load_registry():
		push_error("ProjectRegistry failed to load production_registry.json.")
		return

	if not registry.has_task(BOOTSTRAP_TASK_ID):
		push_error("Bootstrap task is missing from production registry.")
		return

	boot_complete = true
	boot_completed.emit()
