extends Node

const ProjectRegistryScript := preload("res://core/registry/project_registry.gd")

@onready var boot_manager: Node = $BootManager


func _ready() -> void:
	var registry := get_node_or_null("/root/GlobalRegistry")
	if registry == null:
		registry = ProjectRegistryScript.new()
		add_child(registry)
	boot_manager.configure(registry)
	boot_manager.boot()
