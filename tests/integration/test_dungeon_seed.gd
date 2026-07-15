extends SceneTree

const DataRegistryScript := preload("res://core/registry/data_registry.gd")
const DungeonGeneratorScript := preload("res://gameplay/dungeon/dungeon_generator.gd")
const MAIN_SCENE := "res://content/bootstrap/Main.tscn"

var failures: Array[String] = []


func _init() -> void:
	_check_data_record()
	_check_connectivity()
	_check_determinism()
	_check_rng_isolation()
	await process_frame
	await _check_runtime_entry()

	if failures.is_empty():
		print("TEST-DUNGEON-DATA-001 PASS")
		print("TEST-DUNGEON-CONNECTIVITY-002 PASS")
		print("TEST-DUNGEON-DETERMINISM-003 PASS")
		print("TEST-DUNGEON-RNG-ISOLATION-004 PASS")
		print("TEST-DUNGEON-RUNTIME-ENTRY-005 PASS")
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		quit(1)


func _check_data_record() -> void:
	var registry: RefCounted = DataRegistryScript.new()
	if not registry.load_from_path():
		failures.append("TEST-DUNGEON-DATA-001 failed: registry could not load.")
		return
	var record: Dictionary = registry.get_record("dungeon_p0_floor_001")
	if record.is_empty() or record.get("schema", "") != "DungeonData":
		failures.append("TEST-DUNGEON-DATA-001 failed: dungeon_p0_floor_001 missing or wrong schema.")
		return
	if record.get("width", 0) != 5 or record.get("height", 0) != 6:
		failures.append("TEST-DUNGEON-DATA-001 failed: expected 5x6 grid.")
	if record.get("generation_seed", "") == "" or record.get("layout_seed", "") == "":
		failures.append("TEST-DUNGEON-DATA-001 failed: seed metadata missing.")


func _check_connectivity() -> void:
	var generator: RefCounted = DungeonGeneratorScript.new()
	for index in 1000:
		var layout: Dictionary = generator.generate("P0_CONNECT_%04d" % index)
		if not generator.is_start_to_boss_connected(layout):
			failures.append("TEST-DUNGEON-CONNECTIVITY-002 failed: disconnected seed %d." % index)
			return
		if not _has_only_cardinal_edges(layout):
			failures.append("TEST-DUNGEON-CONNECTIVITY-002 failed: seed %d contains an edge without a matching cardinal door." % index)
			return
		if layout["nodes"].size() < 15 or layout["nodes"].size() > 20:
			failures.append("TEST-DUNGEON-CONNECTIVITY-002 failed: room count out of range.")
			return
		var boss: Dictionary = layout["nodes"][layout["boss_id"]]
		if boss["type"] != "BOSS" or boss["y"] != 5:
			failures.append("TEST-DUNGEON-CONNECTIVITY-002 failed: boss is not on final row.")
			return


func _has_only_cardinal_edges(layout: Dictionary) -> bool:
	for node_id in layout["nodes"]:
		var node: Dictionary = layout["nodes"][node_id]
		for target_id in layout["edges"].get(node_id, []):
			var target: Dictionary = layout["nodes"][target_id]
			var distance := absi(int(node["x"]) - int(target["x"])) + absi(int(node["y"]) - int(target["y"]))
			if distance != 1:
				return false
	return true


func _check_determinism() -> void:
	var generator: RefCounted = DungeonGeneratorScript.new()
	for seed_index in 100:
		var seed := "P0_HASH_%03d" % seed_index
		var hash_value: String = generator.generate(seed)["hash"]
		for repeat in 3:
			if generator.generate(seed)["hash"] != hash_value:
				failures.append("TEST-DUNGEON-DETERMINISM-003 failed: hash drift for %s repeat %d." % [seed, repeat])
				return


func _check_rng_isolation() -> void:
	var generator: RefCounted = DungeonGeneratorScript.new()
	for seed_index in 100:
		var seed := "P0_ISOLATE_%03d" % seed_index
		var clean_hash: String = generator.generate(seed)["hash"]
		var noisy_hash: String = generator.generate_with_cosmetic_noise(seed, seed_index + 1)["hash"]
		if clean_hash != noisy_hash:
			failures.append("TEST-DUNGEON-RNG-ISOLATION-004 failed: cosmetic stream changed layout hash.")
			return


func _check_runtime_entry() -> void:
	var packed: PackedScene = load(MAIN_SCENE)
	if packed == null:
		failures.append("TEST-DUNGEON-RUNTIME-ENTRY-005 failed: Main scene missing.")
		return
	var instance: Node = packed.instantiate()
	root.add_child(instance)
	await process_frame
	var runtime := instance.get_node_or_null("P0DungeonRuntime")
	if runtime == null:
		failures.append("TEST-DUNGEON-RUNTIME-ENTRY-005 failed: Main did not create P0DungeonRuntime.")
	else:
		if runtime.layout.is_empty():
			failures.append("TEST-DUNGEON-RUNTIME-ENTRY-005 failed: runtime layout is empty.")
		if runtime.get_node_or_null("RuntimeCamera") == null:
			failures.append("TEST-DUNGEON-RUNTIME-ENTRY-005 failed: runtime camera missing.")
		if runtime.get_node_or_null("DungeonMap") == null:
			failures.append("TEST-DUNGEON-RUNTIME-ENTRY-005 failed: runtime map missing.")
	instance.queue_free()
