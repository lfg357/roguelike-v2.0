extends CharacterBody2D
class_name YanWuguiPlayer

const PlayerMovementScript := preload("res://gameplay/characters/player_movement.gd")
const PlayerStateScript := preload("res://gameplay/characters/player_state.gd")
const DataRegistryScript := preload("res://core/registry/data_registry.gd")

@export var character_id := "char_yan_wugui"
@export var placeholder_asset_id := "placeholder_yan_wugui_body"

var movement: RefCounted = PlayerMovementScript.new()
var state_machine: RefCounted = PlayerStateScript.new()
var last_input_vector := Vector2.ZERO

@onready var body_renderer: Node2D = $BodyRenderer


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	_load_registered_stats()
	add_to_group("player")


func _physics_process(_delta: float) -> void:
	apply_movement_input(_read_input_vector())
	move_and_slide()


func apply_movement_input(input_vector: Vector2) -> void:
	last_input_vector = input_vector
	velocity = movement.get_velocity(input_vector)
	state_machine.sync_from_movement(input_vector)
	_update_placeholder_facing()


func get_state() -> String:
	return state_machine.current_state


func get_facing_vector() -> Vector2:
	return movement.facing_vector


func _read_input_vector() -> Vector2:
	return Input.get_vector("move_left", "move_right", "move_up", "move_down")


func _update_placeholder_facing() -> void:
	var facing := get_facing_vector()
	if facing.x < -0.01:
		body_renderer.scale.x = -1.0
	elif facing.x > 0.01:
		body_renderer.scale.x = 1.0


func _load_registered_stats() -> void:
	var registry: RefCounted = DataRegistryScript.new()
	if registry.load_from_path():
		var character_record: Dictionary = registry.get_record(character_id)
		if character_record.has("move_speed"):
			movement.move_speed = float(character_record["move_speed"])
