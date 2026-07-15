extends CanvasLayer
class_name PlayableShell

signal state_changed(state: String)
signal session_started

const InkTheme := preload("res://presentation/ui/ink_theme.gd")
const InkBackdropScript := preload("res://presentation/ui/ink_backdrop.gd")

const STATE_MENU := "menu"
const STATE_PREPARATION := "preparation"
const STATE_PLAYING := "playing"

var state := STATE_MENU
var runtime: Node = null
var root_control: Control
var backdrop: Control
var menu_screen: Control
var preparation_screen: Control
var start_button: Button
var depart_button: Button


func _ready() -> void:
	layer = 20
	_build_shell()
	show_menu()


func configure(runtime_node: Node) -> void:
	runtime = runtime_node
	if runtime is CanvasItem:
		runtime.visible = false
	runtime.process_mode = Node.PROCESS_MODE_DISABLED


func get_state() -> String:
	return state


func show_menu() -> void:
	state = STATE_MENU
	root_control.visible = true
	menu_screen.visible = true
	preparation_screen.visible = false
	backdrop.set_scene_mode("menu")
	start_button.grab_focus.call_deferred()
	state_changed.emit(state)


func show_preparation() -> void:
	state = STATE_PREPARATION
	menu_screen.visible = false
	preparation_screen.visible = true
	backdrop.set_scene_mode("preparation")
	depart_button.grab_focus.call_deferred()
	state_changed.emit(state)


func begin_run() -> void:
	state = STATE_PLAYING
	root_control.visible = false
	if runtime != null:
		if runtime is CanvasItem:
			runtime.visible = true
		runtime.process_mode = Node.PROCESS_MODE_INHERIT
		if runtime.has_method("refresh_presentation"):
			runtime.refresh_presentation()
	state_changed.emit(state)
	session_started.emit()


func get_layout_snapshot() -> Dictionary:
	return {
		"state": state,
		"menu_panel": Rect2(430, 178, 420, 374),
		"preparation_panel": Rect2(126, 82, 1028, 558),
		"minimum_action_height": 52.0,
	}


func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if state == STATE_MENU and event.keycode in [KEY_ENTER, KEY_SPACE]:
		show_preparation()
	elif state == STATE_PREPARATION and event.keycode in [KEY_ENTER, KEY_SPACE]:
		begin_run()
	elif state == STATE_PREPARATION and event.keycode == KEY_ESCAPE:
		show_menu()


func _build_shell() -> void:
	root_control = Control.new()
	root_control.name = "ShellRoot"
	root_control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_control.theme = InkTheme.make_theme()
	add_child(root_control)

	backdrop = InkBackdropScript.new()
	backdrop.name = "InkBackdrop"
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_control.add_child(backdrop)

	menu_screen = Control.new()
	menu_screen.name = "MainMenu"
	menu_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_control.add_child(menu_screen)
	_build_main_menu()

	preparation_screen = Control.new()
	preparation_screen.name = "PreparationRoom"
	preparation_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_control.add_child(preparation_screen)
	_build_preparation_room()


func _build_main_menu() -> void:
	var chapter := _make_label("ChapterLabel", "墨渊初启 · 金域", Vector2(430, 122), Vector2(420, 30), 16)
	chapter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	chapter.add_theme_color_override("font_color", InkTheme.GOLD)
	menu_screen.add_child(chapter)

	var panel := Panel.new()
	panel.name = "MenuPanel"
	panel.position = Vector2(430, 178)
	panel.size = Vector2(420, 374)
	panel.add_theme_stylebox_override("panel", InkTheme.panel_style(Color(0.38, 0.30, 0.16, 0.78), 0.88))
	menu_screen.add_child(panel)

	var title := _make_label("GameTitle", "仙途·墨渊", Vector2(458, 214), Vector2(364, 80), 56)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu_screen.add_child(title)
	var subtitle := _make_label("Subtitle", "五行入局  ·  落墨即杀", Vector2(458, 294), Vector2(364, 30), 17)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_color_override("font_color", InkTheme.PAPER_MUTED)
	menu_screen.add_child(subtitle)

	var divider := ColorRect.new()
	divider.name = "TitleDivider"
	divider.position = Vector2(515, 344)
	divider.size = Vector2(250, 1)
	divider.color = Color(0.82, 0.64, 0.28, 0.48)
	menu_screen.add_child(divider)

	start_button = _make_button("StartButton", "开始修行", Vector2(514, 376), Vector2(252, 54))
	start_button.pressed.connect(show_preparation)
	menu_screen.add_child(start_button)
	var quit_button := _make_button("QuitButton", "退出墨渊", Vector2(514, 444), Vector2(252, 50))
	quit_button.pressed.connect(func() -> void: get_tree().quit())
	menu_screen.add_child(quit_button)

	var footer := _make_label("MenuFooter", "P0 原型 · 键盘与鼠标均可操作", Vector2(430, 576), Vector2(420, 26), 13)
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.add_theme_color_override("font_color", Color(0.66, 0.63, 0.57, 0.72))
	menu_screen.add_child(footer)


func _build_preparation_room() -> void:
	var header := _make_label("PreparationHeader", "备战 · 金域初探", Vector2(126, 30), Vector2(1028, 42), 28)
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	preparation_screen.add_child(header)

	var panel := Panel.new()
	panel.name = "PreparationPanel"
	panel.position = Vector2(126, 82)
	panel.size = Vector2(1028, 558)
	panel.add_theme_stylebox_override("panel", InkTheme.panel_style(Color(0.38, 0.30, 0.16, 0.72), 0.84))
	preparation_screen.add_child(panel)

	var seal := _make_label("CharacterSeal", "燕", Vector2(188, 154), Vector2(286, 224), 116)
	seal.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	seal.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	seal.add_theme_color_override("font_color", Color(0.91, 0.875, 0.80, 0.88))
	preparation_screen.add_child(seal)
	var character_name := _make_label("CharacterName", "燕无归", Vector2(188, 388), Vector2(286, 40), 30)
	character_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	preparation_screen.add_child(character_name)
	var character_role := _make_label("CharacterRole", "孤行剑客 · 近战连击", Vector2(188, 434), Vector2(286, 28), 15)
	character_role.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	character_role.add_theme_color_override("font_color", InkTheme.GOLD)
	preparation_screen.add_child(character_role)

	var divider_left := ColorRect.new()
	divider_left.position = Vector2(506, 132)
	divider_left.size = Vector2(1, 436)
	divider_left.color = Color(0.82, 0.64, 0.28, 0.24)
	preparation_screen.add_child(divider_left)

	preparation_screen.add_child(_make_label("LoadoutTitle", "本次行装", Vector2(552, 142), Vector2(230, 34), 22))
	preparation_screen.add_child(_make_label("LoadoutWeapon", "武器    白板剑", Vector2(552, 200), Vector2(250, 28), 16))
	preparation_screen.add_child(_make_label("LoadoutHealth", "气血    100 / 100", Vector2(552, 244), Vector2(250, 28), 16))
	preparation_screen.add_child(_make_label("LoadoutStone", "灵石    0", Vector2(552, 288), Vector2(250, 28), 16))
	preparation_screen.add_child(_make_label("LoadoutStyle", "路数    三段剑式", Vector2(552, 332), Vector2(250, 28), 16))
	var note := _make_label("PreparationNote", "金域前庭已开启。\n清除房间后方可择路，最终击败金甲将军。", Vector2(552, 400), Vector2(300, 76), 14)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_color_override("font_color", InkTheme.PAPER_MUTED)
	preparation_screen.add_child(note)

	var divider_right := ColorRect.new()
	divider_right.position = Vector2(866, 132)
	divider_right.size = Vector2(1, 436)
	divider_right.color = Color(0.82, 0.64, 0.28, 0.24)
	preparation_screen.add_child(divider_right)

	var route_title := _make_label("RouteTitle", "修行目标", Vector2(910, 142), Vector2(190, 34), 22)
	route_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	preparation_screen.add_child(route_title)
	var route := _make_label("RouteSummary", "残碑前庭\n    ↓\n战斗房间\n    ↓\n金甲将军", Vector2(910, 202), Vector2(190, 178), 17)
	route.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	route.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	route.add_theme_color_override("font_color", InkTheme.PAPER_MUTED)
	preparation_screen.add_child(route)

	depart_button = _make_button("DepartButton", "出发", Vector2(914, 450), Vector2(182, 56))
	depart_button.pressed.connect(begin_run)
	preparation_screen.add_child(depart_button)
	var back_button := _make_button("BackButton", "返回", Vector2(914, 518), Vector2(182, 48))
	back_button.pressed.connect(show_menu)
	preparation_screen.add_child(back_button)


func _make_label(label_name: String, text_value: String, label_position: Vector2, label_size: Vector2, font_size: int) -> Label:
	var label := Label.new()
	label.name = label_name
	label.text = text_value
	label.position = label_position
	label.size = label_size
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", InkTheme.PAPER)
	return label


func _make_button(button_name: String, text_value: String, button_position: Vector2, button_size: Vector2) -> Button:
	var button := Button.new()
	button.name = button_name
	button.text = text_value
	button.position = button_position
	button.size = button_size
	button.custom_minimum_size = button_size
	button.focus_mode = Control.FOCUS_ALL
	return button
