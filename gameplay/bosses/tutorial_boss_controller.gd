extends Node2D
class_name TutorialBossController

signal boss_defeated(settlement: Dictionary)

const DataRegistryScript := preload("res://core/registry/data_registry.gd")

const STATE_INTRO := "intro"
const STATE_PHASE_1 := "phase_1"
const STATE_PHASE_2 := "phase_2"
const STATE_DEFEATED := "defeated"

@export var boss_id := "boss_jinjia_general_p0"

var boss_data: Dictionary = {}
var current_hp := 0.0
var current_shield := 0.0
var state := STATE_INTRO
var settlement: Dictionary = {}

@onready var body: Polygon2D = $BodyRenderer/Body
@onready var phase_label: Label = $UILayer/PhaseLabel
@onready var settlement_panel: Control = $UILayer/SettlementPanel
@onready var settlement_label: Label = $UILayer/SettlementPanel/SettlementLabel


func _ready() -> void:
	load_boss_data(boss_id)
	start_encounter()


func load_boss_data(id: String) -> bool:
	var registry: RefCounted = DataRegistryScript.new()
	if not registry.load_from_path():
		return false
	var record: Dictionary = registry.get_record(id)
	if record.is_empty() or record.get("schema", "") != "EnemyData" or record.get("tier", "") != "Boss":
		return false
	boss_id = id
	boss_data = record
	current_hp = float(record.get("max_hp", 0.0))
	current_shield = float(record.get("shield_hp", 0.0))
	return true


func start_encounter() -> void:
	state = STATE_PHASE_1
	settlement_panel.visible = false
	_refresh_visuals()


func apply_player_damage(amount: float) -> void:
	if state == STATE_DEFEATED:
		return
	var remaining := maxf(amount, 0.0)
	if current_shield > 0.0:
		var shield_damage := minf(current_shield, remaining)
		current_shield -= shield_damage
		remaining -= shield_damage
	current_hp = maxf(current_hp - remaining, 0.0)

	if current_hp <= 0.0:
		_defeat()
	elif current_hp <= float(boss_data.get("max_hp", 0.0)) * 0.5:
		state = STATE_PHASE_2
	_refresh_visuals()


func force_defeat_for_test() -> Dictionary:
	apply_player_damage(current_hp + current_shield + 9999.0)
	return settlement


func get_phase() -> String:
	return state


func get_total_effective_hp() -> float:
	return current_hp + current_shield


func _defeat() -> void:
	state = STATE_DEFEATED
	settlement = {
		"cleared": true,
		"boss_id": boss_id,
		"floor": int(boss_data.get("floor", 1)),
		"stone_reward": int(boss_data.get("stone_drop", 0)),
		"guaranteed_reward_tier": str(boss_data.get("guaranteed_reward_tier", "PURPLE")),
		"next_floor_preview": "floor_%02d_start_placeholder" % (int(boss_data.get("floor", 1)) + 1),
	}
	settlement_panel.visible = true
	settlement_label.text = "P0 FLOOR CLEAR\nStone +%d\nReward %s\nNext %s" % [
		settlement["stone_reward"],
		settlement["guaranteed_reward_tier"],
		settlement["next_floor_preview"],
	]
	boss_defeated.emit(settlement)


func _refresh_visuals() -> void:
	phase_label.text = "Jinjia General | %s | HP %.0f | Shield %.0f" % [state, current_hp, current_shield]
	match state:
		STATE_PHASE_2:
			body.color = Color(0.52, 0.68, 0.42, 1.0)
		STATE_DEFEATED:
			body.color = Color(0.18, 0.18, 0.18, 0.72)
		_:
			body.color = Color(0.78, 0.68, 0.36, 1.0)
