extends SceneTree

const MAIN_SCENE := "res://content/bootstrap/Main.tscn"

var failures: Array[String] = []


func _init() -> void:
	await _check_playable_shell()
	_finish()


func _check_playable_shell() -> void:
	var packed: PackedScene = load(MAIN_SCENE)
	if packed == null:
		failures.append("TEST-SHELL-MENU-001 failed: Main scene missing.")
		return
	var instance: Node = packed.instantiate()
	root.add_child(instance)
	await process_frame

	var runtime: Node = instance.get_node_or_null("P0DungeonRuntime")
	var shell: Node = instance.get_node_or_null("PlayableShell")
	if runtime == null or shell == null:
		failures.append("TEST-SHELL-BOOTSTRAP-006 failed: runtime or playable shell missing.")
		instance.queue_free()
		return

	var menu: Node = shell.get_node_or_null("ShellRoot/MainMenu")
	var start_button: Button = shell.get_node_or_null("ShellRoot/MainMenu/StartButton")
	if shell.get_state() != "menu" or menu == null or not menu.visible:
		failures.append("TEST-SHELL-MENU-001 failed: main menu is not the first visible state.")
	if start_button == null or start_button.size.y < 48.0:
		failures.append("TEST-SHELL-MENU-001 failed: start action is missing or below the 48 px minimum.")
	if runtime.process_mode != Node.PROCESS_MODE_DISABLED:
		failures.append("TEST-SHELL-MENU-001 failed: gameplay remains active behind the menu.")

	shell.show_preparation()
	await process_frame
	var preparation: Node = shell.get_node_or_null("ShellRoot/PreparationRoom")
	var character_name: Label = shell.get_node_or_null("ShellRoot/PreparationRoom/CharacterName")
	var depart_button: Button = shell.get_node_or_null("ShellRoot/PreparationRoom/DepartButton")
	if shell.get_state() != "preparation" or preparation == null or not preparation.visible:
		failures.append("TEST-SHELL-PREPARATION-002 failed: preparation state is not visible.")
	if character_name == null or character_name.text != "燕无归":
		failures.append("TEST-SHELL-PREPARATION-002 failed: Yan selection is not present.")
	if depart_button == null or depart_button.size.y < 48.0:
		failures.append("TEST-SHELL-PREPARATION-002 failed: depart action is missing or below the 48 px minimum.")

	shell.begin_run()
	await process_frame
	if shell.get_state() != "playing" or runtime.process_mode != Node.PROCESS_MODE_INHERIT:
		failures.append("TEST-SHELL-SESSION-005 failed: depart did not activate gameplay.")
	var hud: Node = runtime.get_node_or_null("PlayableHUD")
	if hud == null:
		failures.append("TEST-SHELL-HUD-003 failed: runtime HUD missing.")
	else:
		for node_name in ["HealthBar", "StoneLabel", "WeaponLabel", "ObjectiveLabel", "ControlsLabel", "DungeonMap"]:
			if hud.get_node_or_null(node_name) == null:
				failures.append("TEST-SHELL-HUD-003 failed: %s missing." % node_name)

	var layout: Dictionary = hud.get_layout_snapshot() if hud != null and hud.has_method("get_layout_snapshot") else {}
	_check_layout(layout)
	if runtime.get_current_node().get("type", "") != "START" or runtime.get_available_exits().is_empty():
		failures.append("TEST-SHELL-SESSION-005 failed: session did not start at a navigable START room.")
	instance.queue_free()


func _check_layout(layout: Dictionary) -> void:
	var required := ["left_panel", "top_panel", "arena_frame", "log_panel", "right_panel", "map_rect"]
	for key in required:
		if not layout.has(key) or not layout[key] is Rect2:
			failures.append("TEST-SHELL-LAYOUT-004 failed: %s layout rect missing." % key)
			return
	var viewport := Rect2(Vector2.ZERO, Vector2(1280, 720))
	for key in required:
		var rect: Rect2 = layout[key]
		if not viewport.encloses(rect):
			failures.append("TEST-SHELL-LAYOUT-004 failed: %s lies outside 1280x720." % key)
	var left: Rect2 = layout["left_panel"]
	var top: Rect2 = layout["top_panel"]
	var arena: Rect2 = layout["arena_frame"]
	var log_panel: Rect2 = layout["log_panel"]
	var right: Rect2 = layout["right_panel"]
	if left.intersects(arena) or right.intersects(arena) or top.intersects(arena) or log_panel.intersects(arena):
		failures.append("TEST-SHELL-LAYOUT-004 failed: HUD regions overlap the arena.")


func _finish() -> void:
	if failures.is_empty():
		print("TEST-SHELL-MENU-001 PASS")
		print("TEST-SHELL-PREPARATION-002 PASS")
		print("TEST-SHELL-HUD-003 PASS")
		print("TEST-SHELL-LAYOUT-004 PASS")
		print("TEST-SHELL-SESSION-005 PASS")
		print("TEST-SHELL-BOOTSTRAP-006 PASS")
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		quit(1)
