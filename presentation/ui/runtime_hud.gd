extends CanvasLayer
class_name P0RuntimeHUD

const InkTheme := preload("res://presentation/ui/ink_theme.gd")
const DataRegistryScript := preload("res://core/registry/data_registry.gd")

const LEFT_PANEL := Rect2(12, 14, 210, 692)
const TOP_PANEL := Rect2(234, 14, 784, 72)
const ARENA_FRAME := Rect2(234, 98, 784, 522)
const LOG_PANEL := Rect2(234, 632, 784, 74)
const RIGHT_PANEL := Rect2(1030, 14, 238, 692)
const MAP_RECT := Rect2(1046, 58, 206, 206)

var runtime: Node = null
var map_root: Control
var objective_label: Label
var controls_label: Label
var room_state_label: Label
var combat_log_label: Label
var exit_hint_label: Label
var room_title_label: Label
var room_detail_label: Label
var hp_label: Label
var health_bar: ProgressBar
var stone_label: Label
var weapon_label: Label
var seed_label: Label


func _ready() -> void:
	layer = 10
	_build_hud()


func bind_runtime(runtime_node: Node) -> void:
	runtime = runtime_node
	_build_world_backdrop()
	if runtime.has_signal("presentation_changed") and not runtime.presentation_changed.is_connected(refresh):
		runtime.presentation_changed.connect(refresh)
	refresh()


func get_status_snapshot() -> Dictionary:
	return {
		"objective": objective_label.text,
		"controls": controls_label.text,
		"room_state": room_state_label.text,
		"combat_log": combat_log_label.text,
		"exit_hint": exit_hint_label.text,
		"hp": hp_label.text,
		"stones": stone_label.text,
		"weapon": weapon_label.text,
	}


func get_layout_snapshot() -> Dictionary:
	return {
		"left_panel": LEFT_PANEL,
		"top_panel": TOP_PANEL,
		"arena_frame": ARENA_FRAME,
		"log_panel": LOG_PANEL,
		"right_panel": RIGHT_PANEL,
		"map_rect": MAP_RECT,
	}


func refresh() -> void:
	if runtime == null or runtime.layout.is_empty():
		return
	var node: Dictionary = runtime.get_current_node()
	var node_type := str(node.get("type", "UNKNOWN"))
	var alive_count := _alive_enemy_count()
	var can_leave: bool = bool(runtime.can_leave_current_room())
	var settlement: Dictionary = runtime.settlement_payload

	room_title_label.text = "%s · %s" % [_room_type_cn(node_type), str(runtime.current_node_id)]
	seed_label.text = "种子  %s" % str(runtime.run_seed)
	if runtime.session_state == "settlement":
		objective_label.text = "本层已破 · 金域试炼完成"
		room_state_label.text = "灵石 +%d  ·  奖励 %s" % [int(settlement.get("stone_reward", 0)), str(settlement.get("guaranteed_reward_tier", ""))]
		room_detail_label.text = "结算已保存\n下一步：返回闸口验收"
		exit_hint_label.text = "本局结算完成，等待下一轮 Playtest。"
	elif node_type in ["MONSTER", "ELITE"]:
		objective_label.text = "清除%s" % _room_type_cn(node_type)
		room_state_label.text = "敌人 %d  ·  门扉 %s" % [alive_count, "已开启" if can_leave else "封锁中"]
		room_detail_label.text = "当前目标\n击败房内敌人\n\n出口状态\n%s" % ("可通行" if can_leave else "战斗封锁")
		exit_hint_label.text = _exit_hint_text()
	elif node_type == "BOSS":
		objective_label.text = "击败教学首领 · 金甲将军"
		var phase: String = str(runtime.active_room.get_phase()) if runtime.active_room != null and runtime.active_room.has_method("get_phase") else "待战"
		room_state_label.text = "首领阶段  %s  ·  结界封锁" % phase
		room_detail_label.text = "首领试炼\n观察前摇，寻找破绽\n\n胜利后进入本层结算"
		exit_hint_label.text = "鼠标左键 / J 进行攻击，Space / K 闪避。"
	else:
		objective_label.text = "探索%s" % _room_type_cn(node_type)
		room_state_label.text = "出口 %d  ·  当前区域安全" % runtime.get_available_exits().size()
		room_detail_label.text = "当前目标\n查看残碑与前路\n\n出口状态\n可通行"
		exit_hint_label.text = _exit_hint_text()

	controls_label.text = "WASD / 方向键移动并进入对应门扉    鼠标左键 / J 普攻    Space / K 闪避    E 交互"
	combat_log_label.text = "  ".join(runtime.combat_log_lines)
	if combat_log_label.text.is_empty():
		combat_log_label.text = "墨渊无声，前路尚待落笔。"
	_refresh_player_panel(settlement)
	_rebuild_map()


func _build_hud() -> void:
	var theme := InkTheme.make_theme()

	var left := _make_panel("SidePanel", LEFT_PANEL, theme)
	add_child(left)
	var top := _make_panel("TopPanel", TOP_PANEL, theme)
	add_child(top)
	var right := _make_panel("RightPanel", RIGHT_PANEL, theme)
	add_child(right)
	var log_panel := _make_panel("CombatLogPanel", LOG_PANEL, theme)
	add_child(log_panel)

	add_child(_make_label("PlayerName", "燕无归", Vector2(28, 30), Vector2(178, 30), 22))
	var role := _make_label("PlayerRole", "孤行剑客", Vector2(28, 58), Vector2(178, 20), 13)
	role.add_theme_color_override("font_color", InkTheme.GOLD)
	add_child(role)

	health_bar = ProgressBar.new()
	health_bar.name = "HealthBar"
	health_bar.position = Vector2(28, 92)
	health_bar.size = Vector2(178, 18)
	health_bar.max_value = 100.0
	health_bar.value = 100.0
	health_bar.show_percentage = false
	health_bar.add_theme_stylebox_override("background", InkTheme.progress_background())
	health_bar.add_theme_stylebox_override("fill", InkTheme.progress_fill())
	add_child(health_bar)
	hp_label = _make_label("HealthLabel", "气血  100 / 100", Vector2(28, 116), Vector2(178, 22), 13)
	add_child(hp_label)
	stone_label = _make_label("StoneLabel", "灵石  0", Vector2(28, 158), Vector2(178, 26), 16)
	stone_label.add_theme_color_override("font_color", InkTheme.GOLD)
	add_child(stone_label)

	var divider := ColorRect.new()
	divider.position = Vector2(28, 196)
	divider.size = Vector2(178, 1)
	divider.color = Color(0.82, 0.64, 0.28, 0.28)
	add_child(divider)
	add_child(_make_label("WeaponTitle", "当前武器", Vector2(28, 214), Vector2(178, 22), 13))
	weapon_label = _make_label("WeaponLabel", "白板剑", Vector2(28, 242), Vector2(178, 30), 19)
	add_child(weapon_label)
	var weapon_detail := _make_label("WeaponDetail", "三段剑式\n副技  未解锁\n连击  0 / 3\n闪避  可用", Vector2(28, 286), Vector2(178, 116), 14)
	weapon_detail.add_theme_color_override("font_color", InkTheme.PAPER_MUTED)
	add_child(weapon_detail)

	add_child(_make_label("BuildTitle", "五行格局", Vector2(28, 432), Vector2(178, 22), 13))
	var build_state := _make_label("BuildState", "未成格局\n暂无遗物\n暂无标签组合", Vector2(28, 462), Vector2(178, 92), 14)
	build_state.add_theme_color_override("font_color", InkTheme.PAPER_MUTED)
	add_child(build_state)
	var phase_badge := _make_label("PhaseBadge", "P0 · 金域", Vector2(28, 648), Vector2(178, 28), 14)
	phase_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	phase_badge.add_theme_color_override("font_color", InkTheme.GOLD)
	add_child(phase_badge)

	objective_label = _make_label("ObjectiveLabel", "", Vector2(254, 26), Vector2(500, 28), 20)
	add_child(objective_label)
	room_state_label = _make_label("RoomStateLabel", "", Vector2(254, 54), Vector2(500, 22), 13)
	room_state_label.add_theme_color_override("font_color", InkTheme.PAPER_MUTED)
	add_child(room_state_label)
	seed_label = _make_label("SeedLabel", "", Vector2(790, 30), Vector2(210, 20), 11)
	seed_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	seed_label.add_theme_color_override("font_color", Color(0.66, 0.63, 0.57, 0.72))
	add_child(seed_label)

	controls_label = _make_label("ControlsLabel", "", Vector2(250, 646), Vector2(752, 22), 13)
	controls_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(controls_label)
	exit_hint_label = _make_label("ExitHintLabel", "", Vector2(250, 674), Vector2(752, 20), 12)
	exit_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	exit_hint_label.add_theme_color_override("font_color", InkTheme.GOLD)
	add_child(exit_hint_label)
	combat_log_label = _make_label("CombatLogLabel", "", Vector2(252, 606), Vector2(748, 22), 12)
	combat_log_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	combat_log_label.add_theme_color_override("font_color", InkTheme.PAPER_MUTED)
	add_child(combat_log_label)

	var map_title := _make_label("MapTitle", "秘境图卷", Vector2(1048, 28), Vector2(202, 24), 16)
	map_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(map_title)
	map_root = Control.new()
	map_root.name = "DungeonMap"
	map_root.position = MAP_RECT.position
	map_root.size = MAP_RECT.size
	add_child(map_root)
	room_title_label = _make_label("RoomTitle", "", Vector2(1048, 286), Vector2(202, 54), 20)
	room_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(room_title_label)
	room_detail_label = _make_label("RoomDetail", "", Vector2(1048, 360), Vector2(202, 180), 14)
	room_detail_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	room_detail_label.add_theme_color_override("font_color", InkTheme.PAPER_MUTED)
	add_child(room_detail_label)
	var guide := _make_label("GuideLabel", "门扉开启后，走近与图卷方向一致的门，再按对应方向键。", Vector2(1048, 596), Vector2(202, 62), 13)
	guide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	guide.add_theme_color_override("font_color", InkTheme.GOLD)
	add_child(guide)


func _build_world_backdrop() -> void:
	if runtime == null or runtime.get_node_or_null("WorldBackdrop") != null:
		return
	var backdrop := Node2D.new()
	backdrop.name = "WorldBackdrop"
	backdrop.z_index = -100
	runtime.add_child(backdrop)
	var page := ColorRect.new()
	page.position = Vector2(-640, -360)
	page.size = Vector2(1280, 720)
	page.color = Color(0.035, 0.038, 0.035, 1.0)
	backdrop.add_child(page)
	var arena_backing := Panel.new()
	arena_backing.position = Vector2(ARENA_FRAME.position.x - 640, ARENA_FRAME.position.y - 360)
	arena_backing.size = ARENA_FRAME.size
	arena_backing.add_theme_stylebox_override("panel", InkTheme.panel_style(Color(0.38, 0.30, 0.16, 0.62), 0.82))
	backdrop.add_child(arena_backing)


func _rebuild_map() -> void:
	for child in map_root.get_children():
		child.free()
	var backing := ColorRect.new()
	backing.name = "MapBacking"
	backing.position = Vector2.ZERO
	backing.size = MAP_RECT.size
	backing.color = Color(0.012, 0.012, 0.011, 0.72)
	map_root.add_child(backing)
	var nodes: Dictionary = runtime.layout.get("nodes", {})
	var edges: Dictionary = runtime.layout.get("edges", {})
	var origin := Vector2(18, 20)
	var cell := Vector2(34, 28)
	var ids := nodes.keys()
	ids.sort()
	var links := Node2D.new()
	links.name = "MapLinks"
	map_root.add_child(links)
	for id in ids:
		var from_node: Dictionary = nodes[id]
		var from_pos := origin + Vector2(float(from_node.get("x", 0)) * cell.x, float(from_node.get("y", 0)) * cell.y) + Vector2(10, 9)
		for target_id in edges.get(id, []):
			if str(target_id) == str(id) or str(target_id) < str(id):
				continue
			var to_node: Dictionary = nodes.get(target_id, {})
			var to_pos := origin + Vector2(float(to_node.get("x", 0)) * cell.x, float(to_node.get("y", 0)) * cell.y) + Vector2(10, 9)
			var line := Line2D.new()
			line.width = 2.0
			line.default_color = Color(0.82, 0.64, 0.28, 0.24)
			line.points = PackedVector2Array([from_pos, to_pos])
			links.add_child(line)
	for id in ids:
		var node: Dictionary = nodes[id]
		var tile := ColorRect.new()
		tile.name = "MapTile_%s" % id
		tile.position = origin + Vector2(float(node.get("x", 0)) * cell.x, float(node.get("y", 0)) * cell.y)
		tile.size = Vector2(22, 18)
		tile.color = _type_color(str(node.get("type", "MONSTER")))
		if str(id) == runtime.current_node_id:
			tile.color = InkTheme.GOLD
		elif not runtime.visited_node_ids.has(str(id)):
			tile.modulate = Color(1.0, 1.0, 1.0, 0.32)
		map_root.add_child(tile)
		var label := Label.new()
		label.text = _map_glyph(str(node.get("type", "MONSTER")))
		label.position = tile.position + Vector2(5, -1)
		label.size = tile.size
		label.add_theme_font_size_override("font_size", 11)
		label.add_theme_color_override("font_color", Color(0.95, 0.93, 0.86, 1.0))
		map_root.add_child(label)


func _refresh_player_panel(settlement: Dictionary) -> void:
	var registry: RefCounted = DataRegistryScript.new()
	var max_hp := 100.0
	var weapon_name := "白板剑"
	if registry.load_from_path():
		max_hp = float(registry.get_record("char_yan_wugui").get("max_hp", 100.0))
		weapon_name = str(registry.get_record("weapon_yan_blank_sword").get("display_name", "白板剑"))
	health_bar.max_value = max_hp
	health_bar.value = max_hp
	hp_label.text = "气血  %d / %d" % [roundi(max_hp), roundi(max_hp)]
	stone_label.text = "灵石  %d" % int(settlement.get("stone_reward", 0))
	weapon_label.text = weapon_name


func _alive_enemy_count() -> int:
	if runtime.active_room != null and runtime.active_room.has_method("get_alive_enemies"):
		return runtime.active_room.get_alive_enemies().size()
	return 0


func _exit_hint_text() -> String:
	if not runtime.can_leave_current_room():
		return "门扉封锁：先完成当前房间。"
	var exits: Array = runtime.get_available_exits()
	if exits.is_empty():
		return "此处没有可用出口。"
	var current: Dictionary = runtime.get_current_node()
	var labels: Array[String] = []
	for node_id in exits:
		var node: Dictionary = runtime.layout["nodes"].get(node_id, {})
		var delta := Vector2i(int(node.get("x", 0)) - int(current.get("x", 0)), int(node.get("y", 0)) - int(current.get("y", 0)))
		labels.append("%s %s" % [_direction_cn(delta), _room_type_cn(str(node.get("type", "ROOM")))])
	return "可用出口：%s" % "  ·  ".join(labels)


func _direction_cn(delta: Vector2i) -> String:
	if delta == Vector2i.LEFT:
		return "左"
	if delta == Vector2i.RIGHT:
		return "右"
	if delta == Vector2i.UP:
		return "上"
	if delta == Vector2i.DOWN:
		return "下"
	return "相邻"


func _room_type_cn(node_type: String) -> String:
	match node_type:
		"START": return "残碑前庭"
		"MONSTER": return "妖祟房"
		"ELITE": return "精英房"
		"SHOP": return "卦摊"
		"BOSS": return "金甲殿"
		_: return node_type


func _map_glyph(node_type: String) -> String:
	match node_type:
		"START": return "始"
		"ELITE": return "精"
		"SHOP": return "商"
		"BOSS": return "将"
		_: return "战"


func _type_color(node_type: String) -> Color:
	match node_type:
		"START": return Color(0.22, 0.48, 0.42, 0.96)
		"BOSS": return Color(0.60, 0.18, 0.14, 0.96)
		"ELITE": return Color(0.58, 0.42, 0.12, 0.96)
		"SHOP": return Color(0.18, 0.42, 0.28, 0.96)
		_: return Color(0.28, 0.29, 0.27, 0.96)


func _make_panel(panel_name: String, rect: Rect2, theme: Theme) -> Panel:
	var panel := Panel.new()
	panel.name = panel_name
	panel.position = rect.position
	panel.size = rect.size
	panel.theme = theme
	return panel


func _make_label(label_name: String, text_value: String, label_position: Vector2, label_size: Vector2, font_size: int) -> Label:
	var label := Label.new()
	label.name = label_name
	label.text = text_value
	label.position = label_position
	label.size = label_size
	label.clip_text = true
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", InkTheme.PAPER)
	return label
