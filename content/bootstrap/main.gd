extends Node

const ProjectRegistryScript := preload("res://core/registry/project_registry.gd")
const DungeonRuntimeScript := preload("res://gameplay/dungeon/dungeon_runtime.gd")

@onready var boot_manager: Node = $BootManager


func _ready() -> void:
	var registry := get_node_or_null("/root/GlobalRegistry")
	if registry == null:
		registry = ProjectRegistryScript.new()
		add_child(registry)
	boot_manager.configure(registry)
	boot_manager.boot()
	if boot_manager.boot_complete:
		_start_p0_runtime()


func _start_p0_runtime() -> void:
	var runtime := DungeonRuntimeScript.new()
	runtime.name = "P0DungeonRuntime"
	add_child(runtime)
