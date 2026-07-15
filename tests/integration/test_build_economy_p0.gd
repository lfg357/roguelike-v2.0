extends SceneTree

const DataRegistryScript := preload("res://core/registry/data_registry.gd")
const BuildEvaluatorScript := preload("res://gameplay/build/build_economy_evaluator.gd")

var failures: Array[String] = []
var registry: RefCounted
var evaluator: RefCounted


func _init() -> void:
	registry = DataRegistryScript.new()
	if not registry.load_from_path():
		failures.append("TEST-BUILD-WEAPON-001 failed: registry could not load.")
	else:
		evaluator = BuildEvaluatorScript.new()
		if not evaluator.load_registry():
			failures.append("TEST-BUILD-WEAPON-001 failed: evaluator could not load registry.")
		else:
			_check_weapons()
			_check_relics()
			_check_patterns()
			_check_economy_simulation()
			_check_loop_risk()

	if failures.is_empty():
		print("TEST-BUILD-WEAPON-001 PASS")
		print("TEST-BUILD-RELIC-002 PASS")
		print("TEST-BUILD-PATTERN-003 PASS")
		print("TEST-ECONOMY-SIM-004 PASS")
		print("TEST-BUILD-LOOP-005 PASS")
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		quit(1)


func _check_weapons() -> void:
	var weapons: Array[Dictionary] = evaluator.get_records_by_schema("WeaponData")
	var formal_count := 0
	for weapon in weapons:
		if weapon["id"] != "weapon_yan_blank_sword":
			formal_count += 1
		if weapon.get("owner_id", "") != "char_yan_wugui":
			failures.append("TEST-BUILD-WEAPON-001 failed: weapon owner mismatch %s." % weapon["id"])
		if weapon.get("basic_attack_set", []).is_empty():
			failures.append("TEST-BUILD-WEAPON-001 failed: missing basic attack set %s." % weapon["id"])
	if formal_count != 5:
		failures.append("TEST-BUILD-WEAPON-001 failed: expected 5 formal P0 weapons, got %d." % formal_count)
	if not registry.has_record("weapon_yan_blank_sword"):
		failures.append("TEST-BUILD-WEAPON-001 failed: starter whiteboard weapon missing.")


func _check_relics() -> void:
	var relics: Array[Dictionary] = evaluator.get_records_by_schema("RelicData")
	if relics.size() != 14:
		failures.append("TEST-BUILD-RELIC-002 failed: expected 14 P0 relics, got %d." % relics.size())
	var rarity_seen := {}
	for relic in relics:
		rarity_seen[relic.get("rarity", "")] = true
		if relic.get("shop_price", -1) < 0 or relic.get("drop_weight", -1) < 0:
			failures.append("TEST-BUILD-RELIC-002 failed: invalid price/drop weight %s." % relic["id"])
	for rarity in ["WHITE", "BLUE", "PURPLE", "GOLD"]:
		if not rarity_seen.has(rarity):
			failures.append("TEST-BUILD-RELIC-002 failed: missing rarity %s." % rarity)


func _check_patterns() -> void:
	var patterns: Array[Dictionary] = evaluator.get_records_by_schema("FormationData")
	if patterns.size() != 10:
		failures.append("TEST-BUILD-PATTERN-003 failed: expected 10 P0 patterns, got %d." % patterns.size())
	var active: Array[String] = evaluator.evaluate_patterns(["gold_ring", "black_ink", "wood_heart", "fire_pearl", "earth_stone"])
	for expected in ["pattern_gen_metal_water", "pattern_gen_water_wood", "pattern_gen_wood_fire", "pattern_gen_fire_earth", "pattern_all_five"]:
		if not active.has(expected):
			failures.append("TEST-BUILD-PATTERN-003 failed: expected active pattern %s." % expected)


func _check_economy_simulation() -> void:
	var total_income := 0
	var total_remainder := 0
	var meaningful_purchase_count := 0
	for index in 1000:
		var result: Dictionary = evaluator.simulate_floor_economy("P0_ECON_%04d" % index)
		total_income += int(result["income"])
		total_remainder += int(result["remainder"])
		if bool(result["has_meaningful_purchase"]):
			meaningful_purchase_count += 1
	var avg_income := float(total_income) / 1000.0
	var avg_remainder := float(total_remainder) / 1000.0
	if avg_income < 180.0 or avg_income > 230.0:
		failures.append("TEST-ECONOMY-SIM-004 failed: average income %.2f outside 180-230." % avg_income)
	if avg_remainder < 40.0 or avg_remainder > 120.0:
		failures.append("TEST-ECONOMY-SIM-004 failed: average remainder %.2f outside 40-120." % avg_remainder)
	if meaningful_purchase_count < 1000:
		failures.append("TEST-ECONOMY-SIM-004 failed: not every simulated floor can make a meaningful purchase.")


func _check_loop_risk() -> void:
	if evaluator.has_trigger_loop_risk():
		failures.append("TEST-BUILD-LOOP-005 failed: trigger loop risk detected.")
