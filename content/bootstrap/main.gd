extends Node

const ProjectRegistryScript := preload("res://core/registry/project_registry.gd")
const DungeonRuntimeScript := preload("res://gameplay/dungeon/dungeon_runtime.gd")
const RuntimeHUDScript := preload("res://presentation/ui/runtime_hud.gd")
const PlayableShellScript := preload("res://presentation/ui/playable_shell.gd")

@onready var boot_manager: Node = $BootManager

var runtime: Node2D
var runtime_hud: CanvasLayer
var playable_shell: CanvasLayer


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
	runtime = DungeonRuntimeScript.new()
	runtime.name = "P0DungeonRuntime"
	add_child(runtime)

	runtime_hud = RuntimeHUDScript.new()
	runtime_hud.name = "PlayableHUD"
	runtime.add_child(runtime_hud)
	runtime_hud.bind_runtime(runtime)
	runtime.attach_presentation(runtime_hud)

	playable_shell = PlayableShellScript.new()
	playable_shell.name = "PlayableShell"
	add_child(playable_shell)
	playable_shell.configure(runtime)


func get_playable_shell() -> CanvasLayer:
	return playable_shell


func open_preparation_for_test() -> void:
	playable_shell.show_preparation()


func start_session_for_test() -> void:
	playable_shell.begin_run()
