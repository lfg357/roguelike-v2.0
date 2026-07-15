extends SceneTree

const MAIN_SCENE := "res://content/bootstrap/Main.tscn"
const SaveManagerScript := preload("res://core/save/save_manager.gd")
const PERF_SAVE_PATH := "user://test_p0_performance_save.json"

var failures: Array[String] = []
var metrics: Dictionary = {
	"startup_ms": 0.0,
	"session_path_ms": 0.0,
	"avg_process_frame_ms": 0.0,
	"p95_process_frame_ms": 0.0,
	"peak_node_count": 0,
	"save_load_loop_ms": 0.0,
	"save_load_iterations": 30,
}


func _init() -> void:
	await _check_runtime_performance()
	_write_metrics()
	_cleanup()
	_finish()


func _check_runtime_performance() -> void:
	_cleanup()
	var startup_begin := Time.get_ticks_usec()
	var packed: PackedScene = load(MAIN_SCENE)
	if packed == null:
		failures.append("TEST-PERF-STARTUP-001 failed: Main scene missing.")
		return
	var instance: Node = packed.instantiate()
	root.add_child(instance)
	await process_frame
	metrics["startup_ms"] = _elapsed_ms(startup_begin)

	var runtime := instance.get_node_or_null("P0DungeonRuntime")
	if runtime == null:
		failures.append("TEST-PERF-STARTUP-001 failed: runtime missing.")
		instance.queue_free()
		return
	runtime.set_save_path(PERF_SAVE_PATH)
	metrics["peak_node_count"] = _count_nodes(instance)

	var path := _find_path(runtime.layout, runtime.layout["start_id"], runtime.layout["boss_id"])
	if path.is_empty():
		failures.append("TEST-PERF-SESSION-002 failed: no path to Boss.")
	else:
		var session_begin := Time.get_ticks_usec()
		for index in range(1, path.size()):
			runtime.confirm_current_room()
			await process_frame
			if not runtime.move_to_node(path[index]):
				failures.append("TEST-PERF-SESSION-002 failed: could not move to %s." % path[index])
				break
			await process_frame
			metrics["peak_node_count"] = max(int(metrics["peak_node_count"]), _count_nodes(instance))
		metrics["session_path_ms"] = _elapsed_ms(session_begin)

	var frame_times: Array[float] = []
	for _i in range(60):
		var frame_begin := Time.get_ticks_usec()
		await process_frame
		frame_times.append(_elapsed_ms(frame_begin))
	metrics["avg_process_frame_ms"] = _average(frame_times)
	metrics["p95_process_frame_ms"] = _percentile(frame_times, 0.95)

	var manager: RefCounted = SaveManagerScript.new()
	var save_begin := Time.get_ticks_usec()
	for iteration in range(int(metrics["save_load_iterations"])):
		var summary: Dictionary = runtime.get_session_summary()
		summary["perf_iteration"] = iteration
		var save_result: Dictionary = manager.save_session(summary, PERF_SAVE_PATH)
		if save_result.get("status", "") != "PASS":
			failures.append("TEST-PERF-SAVE-003 failed: save loop write failed.")
			break
		var load_result: Dictionary = manager.load_session(PERF_SAVE_PATH)
		if not (load_result.get("status", "") in ["PASS", "RECOVERED"]):
			failures.append("TEST-PERF-SAVE-003 failed: save loop read failed.")
			break
	metrics["save_load_loop_ms"] = _elapsed_ms(save_begin)

	if float(metrics["startup_ms"]) > 1500.0:
		failures.append("TEST-PERF-STARTUP-001 failed: startup exceeded 1500ms.")
	if float(metrics["session_path_ms"]) > 2500.0:
		failures.append("TEST-PERF-SESSION-002 failed: session path exceeded 2500ms.")
	if float(metrics["p95_process_frame_ms"]) > 120.0:
		failures.append("TEST-PERF-METRICS-005 failed: p95 process frame exceeded 120ms.")
	if int(metrics["peak_node_count"]) > 320:
		failures.append("TEST-PERF-NODECOUNT-004 failed: peak node count exceeded 320.")
	if float(metrics["save_load_loop_ms"]) > 2000.0:
		failures.append("TEST-PERF-SAVE-003 failed: save/load loop exceeded 2000ms.")

	instance.queue_free()


func _find_path(layout: Dictionary, start_id: String, boss_id: String) -> Array[String]:
	var queue: Array[String] = [start_id]
	var previous := {start_id: ""}
	while not queue.is_empty():
		var id: String = queue.pop_front()
		if id == boss_id:
			break
		for next_id in layout["edges"].get(id, []):
			if not previous.has(next_id):
				previous[next_id] = id
				queue.append(next_id)
	if not previous.has(boss_id):
		return []
	var path: Array[String] = []
	var cursor := boss_id
	while cursor != "":
		path.push_front(cursor)
		cursor = previous[cursor]
	return path


func _count_nodes(node: Node) -> int:
	var total := 1
	for child in node.get_children():
		total += _count_nodes(child)
	return total


func _elapsed_ms(start_usec: int) -> float:
	return float(Time.get_ticks_usec() - start_usec) / 1000.0


func _average(values: Array[float]) -> float:
	if values.is_empty():
		return 0.0
	var total := 0.0
	for value in values:
		total += value
	return total / float(values.size())


func _percentile(values: Array[float], ratio: float) -> float:
	if values.is_empty():
		return 0.0
	values.sort()
	var index := clampi(int(ceil(float(values.size()) * ratio)) - 1, 0, values.size() - 1)
	return values[index]


func _write_metrics() -> void:
	print("PERF_METRICS_JSON %s" % JSON.stringify(metrics))


func _cleanup() -> void:
	for path in [PERF_SAVE_PATH, "%s.tmp" % PERF_SAVE_PATH, "%s.bak" % PERF_SAVE_PATH]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _finish() -> void:
	if failures.is_empty():
		print("TEST-PERF-STARTUP-001 PASS")
		print("TEST-PERF-SESSION-002 PASS")
		print("TEST-PERF-SAVE-003 PASS")
		print("TEST-PERF-NODECOUNT-004 PASS")
		print("TEST-PERF-METRICS-005 PASS")
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		quit(1)
