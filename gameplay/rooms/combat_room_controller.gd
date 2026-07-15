extends Node2D
class_name CombatRoomController

const DataRegistryScript := preload("res://core/registry/data_registry.gd")
const PlayerScene := preload("res://gameplay/characters/YanWuguiPlayer.tscn")
const EnemyScene := preload("res://gameplay/enemies/BaseEnemy.tscn")
const DamageCalculatorScript := preload("res://gameplay/combat/damage_calculator.gd")

const STATE_READY := "ready"
const STATE_LOCKED := "locked"
const STATE_CLEARED := "cleared"

@export var room_id := "room_p0_single_combat_001"

var room_data: Dictionary = {}
var state := STATE_READY
var spawned_enemies: Array[Node] = []
var player: Node = null

@onready var player_spawn: Marker2D = $SpawnRoot/PlayerSpawn
@onready var enemy_spawn_root: Node2D = $SpawnRoot/EnemySpawns
@onready var door_exit: Node2D = $Doors/ExitDoor


func _ready() -> void:
	load_room_data(room_id)


func load_room_data(id: String) -> bool:
	var registry: RefCounted = DataRegistryScript.new()
	if not registry.load_from_path():
		return false
	var record: Dictionary = registry.get_record(id)
	if record.is_empty() or record.get("schema", "") != "RoomData":
		return false
	room_id = id
	room_data = record
	return true


func enter_room() -> void:
	_lock_doors()
	_spawn_player_if_needed()
	_spawn_enemies()
	_update_clear_state()


func is_locked() -> bool:
	return state == STATE_LOCKED


func is_cleared() -> bool:
	return state == STATE_CLEARED


func get_alive_enemies() -> Array[Node]:
	var alive: Array[Node] = []
	for enemy in spawned_enemies:
		if is_instance_valid(enemy) and not enemy.is_dead():
			alive.append(enemy)
	return alive


func clear_alive_enemies_with_player_attack(combo_index: int = 3) -> int:
	if player == null:
		return 0
	var registry: RefCounted = DataRegistryScript.new()
	registry.load_from_path()
	var calculator: RefCounted = DamageCalculatorScript.new()
	var attacker: Dictionary = registry.get_record("char_yan_wugui")
	var attack: Dictionary = registry.get_record("atk_yan_combo_%d" % combo_index)
	var hit_count := 0
	for enemy in get_alive_enemies():
		while not enemy.is_dead():
			enemy.apply_damage_result(calculator.calculate_direct_damage(attacker, attack, enemy.enemy_data))
		hit_count += 1
	_update_clear_state()
	return hit_count


func _lock_doors() -> void:
	state = STATE_LOCKED
	door_exit.set_meta("locked", true)


func _open_doors() -> void:
	state = STATE_CLEARED
	door_exit.set_meta("locked", false)


func _spawn_player_if_needed() -> void:
	if player != null and is_instance_valid(player):
		return
	player = PlayerScene.instantiate()
	add_child(player)
	player.global_position = player_spawn.global_position


func _spawn_enemies() -> void:
	if not spawned_enemies.is_empty():
		return
	var enemy_pool: Array = room_data.get("enemy_pool", [])
	var spawn_points := enemy_spawn_root.get_children()
	for index in enemy_pool.size():
		if index >= spawn_points.size():
			break
		var enemy: Node = EnemyScene.instantiate()
		enemy.enemy_id = str(enemy_pool[index])
		add_child(enemy)
		enemy.global_position = spawn_points[index].global_position
		spawned_enemies.append(enemy)


func _update_clear_state() -> void:
	if get_alive_enemies().is_empty():
		_open_doors()
