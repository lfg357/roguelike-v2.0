extends RefCounted
class_name BuildEconomyEvaluator

const DataRegistryScript := preload("res://core/registry/data_registry.gd")

const P0_WEAPON_COUNT := 5
const P0_RELIC_COUNT := 14
const P0_PATTERN_COUNT := 10

var registry: RefCounted


func load_registry() -> bool:
	registry = DataRegistryScript.new()
	return registry.load_from_path()


func get_records_by_schema(schema: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for record in registry.records:
		if record.get("schema", "") == schema and record.get("phase", "") == "P0" and bool(record.get("enabled", false)):
			result.append(record)
	return result


func evaluate_patterns(relic_ids: Array[String]) -> Array[String]:
	var relic_tags: Dictionary = {}
	var relic_elements: Dictionary = {}
	for relic_id in relic_ids:
		var relic: Dictionary = registry.get_record(relic_id)
		if relic.is_empty():
			continue
		relic_elements[relic.get("element", "none")] = int(relic_elements.get(relic.get("element", "none"), 0)) + 1
		for tag in relic.get("tags", []):
			relic_tags[tag] = int(relic_tags.get(tag, 0)) + 1

	var active: Array[String] = []
	for pattern in get_records_by_schema("FormationData"):
		if _requirements_met(pattern, relic_tags, relic_elements):
			active.append(pattern["id"])
	active.sort()
	return active


func simulate_floor_economy(seed: String, room_count: int = 10) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = _stable_hash(seed)
	var stone_income := 0
	for _room in room_count:
		var enemy_count := 2 + int(rng.randi() % 3)
		for _enemy in enemy_count:
			stone_income += 3 + int(rng.randi() % 3)
	stone_income += int(registry.get_record("boss_jinjia_general_p0").get("stone_drop", 80))

	var economy: Dictionary = registry.get_record("economy_p0_floor_001")
	var shop_offer_cost := int(economy.get("meaningful_purchase_cost", 60))
	var spend_min := int(economy.get("necessary_spend_min", 80))
	var spend_max := int(economy.get("necessary_spend_max", 140))
	var spend := mini(stone_income, clampi(int(round(stone_income * 0.6)), spend_min, spend_max))
	return {
		"seed": seed,
		"income": stone_income,
		"spend": spend,
		"remainder": stone_income - spend,
		"has_meaningful_purchase": stone_income >= shop_offer_cost,
	}


func has_trigger_loop_risk() -> bool:
	for relic in get_records_by_schema("RelicData"):
		if bool(relic.get("can_trigger_self", false)):
			return true
		if relic.get("trigger_conditions", []).has("on_heal") and relic.get("effects", []).has("heal"):
			return true
	for pattern in get_records_by_schema("FormationData"):
		if bool(pattern.get("can_trigger_self", false)):
			return true
	return false


func get_pool_summary() -> Dictionary:
	return {
		"weapons": get_records_by_schema("WeaponData").size(),
		"relics": get_records_by_schema("RelicData").size(),
		"patterns": get_records_by_schema("FormationData").size(),
	}


func _requirements_met(pattern: Dictionary, relic_tags: Dictionary, relic_elements: Dictionary) -> bool:
	for tag in pattern.get("required_tags", []):
		if int(relic_tags.get(tag, 0)) <= 0:
			return false
	for element in pattern.get("required_elements", []):
		if int(relic_elements.get(element, 0)) <= 0:
			return false
	if int(pattern.get("min_unique_elements", 0)) > 0:
		var unique_count := 0
		for element_key in relic_elements.keys():
			if element_key != "none":
				unique_count += 1
		if unique_count < int(pattern.get("min_unique_elements", 0)):
			return false
	return true


func _stable_hash(text: String) -> int:
	var value := 2166136261
	for index in text.length():
		value = int((value ^ text.unicode_at(index)) * 16777619) & 0x7fffffff
	return max(1, value)
