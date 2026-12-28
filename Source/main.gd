extends Node2D

const PlayerScript = preload("res://Source/player.gd")
const EnemyScript = preload("res://Source/enemy.gd")
const BulletScript = preload("res://Source/bullet.gd")
const PickupScript = preload("res://Source/pickup.gd")

var player: CharacterBody2D
var score := 0
var kills := 0
var level := 1
var xp := 0
var xp_to_next := 5
var elapsed := 0.0
var fire_timer := 0.0
var spawn_timer := 0.0
var game_over := false
var weapon_index := 0
var weapon_timer := 12.0
var combo := 0
var combo_timer := 0.0
var boss_spawned := false
var stage_index := 0
var stage_banner_time := 3.0
var stage_cleared := false
var boss: Node2D

var weapon_names := ["Pistol", "Shotgun", "Pulse Laser"]
var stage_names := ["Neon Outskirts", "Toxic District", "Crystal Ruins", "Void Highway", "The Core"]
var stage_colors := [
	Color(0.035, 0.055, 0.09),
	Color(0.055, 0.07, 0.08),
	Color(0.08, 0.055, 0.10),
	Color(0.055, 0.045, 0.10),
	Color(0.10, 0.035, 0.055),
]

var ui: CanvasLayer
var time_label: Label
var status_label: Label
var result_label: Label
var stage_label: Label
var gameplay_ui: Control
var title_panel: Control
var tutorial_panel: Control
var settings_panel: Control
var title_start_button: Button
var title_settings_button: Button
var tutorial_start_button: Button
var tutorial_back_button: Button
var settings_back_button: Button
var difficulty_option: OptionButton
var language_option: OptionButton
var reduced_effects_check: CheckButton
var status_hud_check: CheckButton
var title_heading_label: Label
var title_subtitle_label: Label
var enter_hint_label: Label
var tutorial_heading_label: Label
var settings_heading_label: Label
var difficulty_label: Label
var language_label: Label
var tutorial_card_titles: Array[Label] = []
var tutorial_card_controls: Array[Label] = []
var tutorial_card_details: Array[Label] = []

enum GameScreen { TITLE, TUTORIAL, SETTINGS, PLAYING }
var screen := GameScreen.TITLE
var difficulty_index := 1
var reduced_effects := false
var show_status_hud := true
var language_index := 0
const SETTINGS_PATH := "user://neon_survivors_settings.cfg"


func _ready() -> void:
	z_index = -100
	queue_redraw()
	load_settings()
	create_ui()
	show_title()


func _draw() -> void:
	var size := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, size), stage_colors[stage_index])

	draw_mountains(size)

	# Subtle neon training-floor grid.
	var grid_size := 64.0
	var minor := Color(0.12, 0.18, 0.24, 0.38)
	var major := Color(0.10, 0.52, 0.58, 0.24)
	var x := 0.0
	while x <= size.x:
		draw_line(Vector2(x, 0), Vector2(x, size.y), major if int(x / grid_size) % 4 == 0 else minor, 1)
		x += grid_size
	var y := 0.0
	while y <= size.y:
		draw_line(Vector2(0, y), Vector2(size.x, y), major if int(y / grid_size) % 4 == 0 else minor, 1)
		y += grid_size

	# Decorative floor markings keep the arena readable without hiding entities.
	draw_arc(size * 0.5, 180, 0, TAU, 48, Color(0.16, 0.72, 0.76, 0.16), 3)
	draw_arc(size * 0.5, 260, 0, TAU, 64, Color(0.16, 0.72, 0.76, 0.08), 2)
	draw_rect(Rect2(Vector2(42, 42), Vector2(56, 56)), Color(0.11, 0.24, 0.31, 0.35))
	draw_rect(Rect2(Vector2(size.x - 98, size.y - 98), Vector2(56, 56)), Color(0.11, 0.24, 0.31, 0.35))


func draw_mountains(size: Vector2) -> void:
	# Layered silhouette scenery fills the arena perimeter without obstructing play.
	draw_polygon([
		Vector2(0, 190),
		Vector2(110, 85),
		Vector2(190, 150),
		Vector2(300, 55),
		Vector2(410, 145),
		Vector2(535, 72),
		Vector2(660, 175),
		Vector2(790, 48),
		Vector2(930, 160),
		Vector2(1070, 74),
		Vector2(1280, 188),
		Vector2(size.x, 0),
		Vector2(0, 0),
	], [Color(0.055, 0.105, 0.145, 0.92)])

	draw_polygon([
		Vector2(0, 240),
		Vector2(160, 128),
		Vector2(280, 215),
		Vector2(430, 105),
		Vector2(590, 220),
		Vector2(760, 118),
		Vector2(900, 208),
		Vector2(1040, 92),
		Vector2(1180, 205),
		Vector2(size.x, 132),
		Vector2(size.x, 0),
		Vector2(0, 0),
	], [Color(0.08, 0.14, 0.19, 0.72)])

	draw_line(Vector2(300, 55), Vector2(274, 92), Color(0.38, 0.48, 0.52, 0.45), 3)
	draw_line(Vector2(790, 48), Vector2(758, 92), Color(0.38, 0.48, 0.52, 0.40), 3)
	draw_line(Vector2(1070, 74), Vector2(1035, 118), Color(0.38, 0.48, 0.52, 0.35), 3)


func create_ui() -> void:
	ui = CanvasLayer.new()
	ui.name = "UI"
	add_child(ui)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_top", 18)
	ui.add_child(margin)
	gameplay_ui = margin
	gameplay_ui.visible = false

	var box := VBoxContainer.new()
	box.name = "VBoxContainer"
	margin.add_child(box)

	time_label = Label.new()
	time_label.name = "TimeLabel"
	box.add_child(time_label)

	status_label = Label.new()
	status_label.name = "StatusLabel"
	box.add_child(status_label)

	stage_label = Label.new()
	stage_label.name = "StageLabel"
	stage_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stage_label.anchor_left = 0.25
	stage_label.anchor_right = 0.75
	stage_label.anchor_top = 0.12
	stage_label.anchor_bottom = 0.20
	stage_label.add_theme_font_size_override("font_size", 26)
	ui.add_child(stage_label)

	result_label = Label.new()
	result_label.name = "ResultLabel"
	result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	result_label.anchor_left = 0.5
	result_label.anchor_right = 0.5
	result_label.anchor_top = 0.45
	result_label.anchor_bottom = 0.55
	result_label.offset_left = -300
	result_label.offset_right = 300
	result_label.add_theme_font_size_override("font_size", 32)
	result_label.visible = false
	ui.add_child(result_label)

	create_title_page()
	create_tutorial_page()
	create_settings_page()
	update_language()
	update_ui()


func style_title_button(button: Button, primary: bool) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.055, 0.16, 0.19, 0.96) if primary else Color(0.055, 0.075, 0.105, 0.96)
	normal.border_width_left = 2
	normal.border_width_top = 2
	normal.border_width_right = 2
	normal.border_width_bottom = 2
	normal.border_color = Color(0.38, 0.88, 0.92) if primary else Color(0.24, 0.42, 0.48)
	normal.corner_radius_top_left = 8
	normal.corner_radius_top_right = 8
	normal.corner_radius_bottom_left = 8
	normal.corner_radius_bottom_right = 8
	normal.content_margin_left = 20
	normal.content_margin_right = 20
	normal.content_margin_top = 8
	normal.content_margin_bottom = 8

	var hover := normal.duplicate()
	hover.bg_color = Color(0.08, 0.24, 0.28, 1.0) if primary else Color(0.08, 0.13, 0.16, 1.0)
	hover.border_color = Color(0.62, 1.0, 1.0) if primary else Color(0.38, 0.88, 0.92)

	var pressed := normal.duplicate()
	pressed.bg_color = Color(0.025, 0.09, 0.11, 1.0)
	pressed.border_color = Color(1.0, 0.82, 0.18)

	var focus := hover.duplicate()
	focus.border_width_left = 3
	focus.border_width_top = 3
	focus.border_width_right = 3
	focus.border_width_bottom = 3
	focus.border_color = Color(1.0, 0.82, 0.18)

	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("focus", focus)
	button.add_theme_color_override("font_color", Color(0.88, 1.0, 1.0))
	button.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0))
	button.add_theme_color_override("font_pressed_color", Color(1.0, 0.82, 0.18))
	button.add_theme_color_override("font_focus_color", Color(1.0, 1.0, 1.0))


func create_title_page() -> void:
	title_panel = Control.new()
	title_panel.name = "TitlePage"
	title_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.add_child(title_panel)

	var backdrop := ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.018, 0.025, 0.045, 0.96)
	title_panel.add_child(backdrop)

	var glow := ColorRect.new()
	glow.anchor_left = 0.5
	glow.anchor_right = 0.5
	glow.anchor_top = 0.5
	glow.anchor_bottom = 0.5
	glow.offset_left = -260
	glow.offset_right = 260
	glow.offset_top = -250
	glow.offset_bottom = 250
	glow.color = Color(0.05, 0.20, 0.25, 0.18)
	title_panel.add_child(glow)

	var accent := ColorRect.new()
	accent.anchor_left = 0.5
	accent.anchor_right = 0.5
	accent.anchor_top = 0.5
	accent.anchor_bottom = 0.5
	accent.offset_left = -72
	accent.offset_right = 72
	accent.offset_top = -224
	accent.offset_bottom = -220
	accent.color = Color(0.38, 0.88, 0.92)
	title_panel.add_child(accent)

	var title_box := VBoxContainer.new()
	title_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	title_box.position = Vector2(-280, -205)
	title_box.custom_minimum_size = Vector2(560, 410)
	title_box.add_theme_constant_override("separation", 14)
	title_panel.add_child(title_box)

	var title_label := Label.new()
	title_heading_label = title_label
	title_label.text = "NEON\nSURVIVORS"
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.add_theme_font_size_override("font_size", 68)
	title_label.add_theme_color_override("font_color", Color(0.82, 1.0, 0.96))
	title_box.add_child(title_label)

	var subtitle := Label.new()
	title_subtitle_label = subtitle
	subtitle.text = "5 STAGES  //  1 SURVIVOR"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 22)
	subtitle.add_theme_color_override("font_color", Color(0.38, 0.88, 0.92))
	title_box.add_child(subtitle)

	title_start_button = Button.new()
	title_start_button.text = "START"
	title_start_button.custom_minimum_size = Vector2(300, 68)
	title_start_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	title_start_button.add_theme_font_size_override("font_size", 28)
	style_title_button(title_start_button, true)
	title_start_button.pressed.connect(show_tutorial)
	title_box.add_child(title_start_button)

	title_settings_button = Button.new()
	title_settings_button.text = "SETTINGS"
	title_settings_button.custom_minimum_size = Vector2(300, 58)
	title_settings_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	title_settings_button.add_theme_font_size_override("font_size", 22)
	style_title_button(title_settings_button, false)
	title_settings_button.pressed.connect(show_settings)
	title_box.add_child(title_settings_button)

	var enter_hint := Label.new()
	enter_hint_label = enter_hint
	enter_hint.text = "PRESS ENTER"
	enter_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	enter_hint.add_theme_font_size_override("font_size", 14)
	enter_hint.add_theme_color_override("font_color", Color(0.55, 0.68, 0.72))
	title_box.add_child(enter_hint)


func create_tutorial_page() -> void:
	tutorial_panel = Control.new()
	tutorial_panel.name = "TutorialPage"
	tutorial_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.add_child(tutorial_panel)

	var backdrop := ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.018, 0.025, 0.045, 0.98)
	tutorial_panel.add_child(backdrop)

	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.offset_left = 110
	root.offset_right = -110
	root.offset_top = 58
	root.offset_bottom = -46
	root.add_theme_constant_override("separation", 20)
	tutorial_panel.add_child(root)

	var heading := Label.new()
	tutorial_heading_label = heading
	heading.name = "TutorialHeading"
	heading.text = "HOW TO SURVIVE"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 48)
	heading.add_theme_color_override("font_color", Color(0.82, 1.0, 0.96))
	root.add_child(heading)

	var cards := HBoxContainer.new()
	cards.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cards.add_theme_constant_override("separation", 18)
	root.add_child(cards)

	cards.add_child(create_tutorial_card(
		"MOVE",
		"W  A  S  D",
		"Move around the arena.\nStay away from enemy contact."
	))
	cards.add_child(create_tutorial_card(
		"DASH",
		"SHIFT",
		"Dash in your movement direction.\nRecharges every 2.2 seconds."
	))
	cards.add_child(create_tutorial_card(
		"FIGHT",
		"AUTO FIRE",
		"Your weapon aims and fires at\nthe nearest enemy automatically."
	))
	cards.add_child(create_tutorial_card(
		"SURVIVE",
		"5 STAGES",
		"Collect XP, level up, defeat\nbosses, and clear the final stage."
	))

	var actions := HBoxContainer.new()
	actions.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	actions.add_theme_constant_override("separation", 16)
	root.add_child(actions)

	tutorial_back_button = Button.new()
	tutorial_back_button.text = "BACK"
	tutorial_back_button.custom_minimum_size = Vector2(180, 56)
	tutorial_back_button.add_theme_font_size_override("font_size", 22)
	tutorial_back_button.pressed.connect(show_title)
	actions.add_child(tutorial_back_button)

	tutorial_start_button = Button.new()
	tutorial_start_button.text = "ENTER THE ARENA"
	tutorial_start_button.custom_minimum_size = Vector2(280, 56)
	tutorial_start_button.add_theme_font_size_override("font_size", 22)
	tutorial_start_button.pressed.connect(begin_game)
	actions.add_child(tutorial_start_button)


func create_tutorial_card(card_title: String, control_text: String, description: String) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.055, 0.09, 0.12, 0.92)
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 2
	style.border_color = Color(0.16, 0.58, 0.64, 0.78)
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_left = 8
	style.corner_radius_bottom_right = 8
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 24
	style.content_margin_bottom = 24
	panel.add_theme_stylebox_override("panel", style)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)

	var title := Label.new()
	tutorial_card_titles.append(title)
	title.text = card_title
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color(0.38, 0.88, 0.92))
	box.add_child(title)

	var control := Label.new()
	tutorial_card_controls.append(control)
	control.text = control_text
	control.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	control.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	control.custom_minimum_size = Vector2(0, 90)
	control.add_theme_font_size_override("font_size", 26)
	control.add_theme_color_override("font_color", Color(1.0, 0.82, 0.18))
	box.add_child(control)

	var details := Label.new()
	tutorial_card_details.append(details)
	details.text = description
	details.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details.add_theme_font_size_override("font_size", 16)
	details.add_theme_color_override("font_color", Color(0.78, 0.86, 0.86))
	box.add_child(details)

	return panel


func create_settings_page() -> void:
	settings_panel = Control.new()
	settings_panel.name = "SettingsPage"
	settings_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.add_child(settings_panel)

	var backdrop := ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.018, 0.025, 0.045, 0.98)
	settings_panel.add_child(backdrop)

	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	root.position = Vector2(-300, -250)
	root.custom_minimum_size = Vector2(600, 500)
	root.add_theme_constant_override("separation", 18)
	settings_panel.add_child(root)

	var heading := Label.new()
	settings_heading_label = heading
	heading.text = "SETTINGS"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 48)
	heading.add_theme_color_override("font_color", Color(0.82, 1.0, 0.96))
	root.add_child(heading)

	var language_row := HBoxContainer.new()
	language_row.custom_minimum_size = Vector2(600, 58)
	language_row.add_theme_constant_override("separation", 20)
	root.add_child(language_row)

	language_label = Label.new()
	language_label.text = "LANGUAGE"
	language_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	language_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	language_label.add_theme_font_size_override("font_size", 20)
	language_row.add_child(language_label)

	language_option = OptionButton.new()
	language_option.add_item("한국어")
	language_option.add_item("English")
	language_option.selected = language_index
	language_option.custom_minimum_size = Vector2(220, 48)
	language_option.item_selected.connect(func(index: int) -> void:
		language_index = index
		save_settings()
		update_language()
	)
	language_row.add_child(language_option)

	var difficulty_row := HBoxContainer.new()
	difficulty_row.custom_minimum_size = Vector2(600, 58)
	difficulty_row.add_theme_constant_override("separation", 20)
	root.add_child(difficulty_row)

	var difficulty_label_text := Label.new()
	difficulty_label = difficulty_label_text
	difficulty_label_text.text = "DIFFICULTY"
	difficulty_label_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	difficulty_label_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	difficulty_label_text.add_theme_font_size_override("font_size", 20)
	difficulty_row.add_child(difficulty_label_text)

	difficulty_option = OptionButton.new()
	difficulty_option.add_item("Relaxed")
	difficulty_option.add_item("Standard")
	difficulty_option.add_item("Hard")
	difficulty_option.selected = difficulty_index
	difficulty_option.custom_minimum_size = Vector2(220, 48)
	difficulty_option.item_selected.connect(func(index: int) -> void:
		difficulty_index = index
		save_settings()
	)
	difficulty_row.add_child(difficulty_option)

	reduced_effects_check = CheckButton.new()
	reduced_effects_check.text = "REDUCE DAMAGE FLASHES"
	reduced_effects_check.button_pressed = reduced_effects
	reduced_effects_check.custom_minimum_size = Vector2(600, 52)
	reduced_effects_check.add_theme_font_size_override("font_size", 20)
	reduced_effects_check.toggled.connect(func(enabled: bool) -> void:
		reduced_effects = enabled
		save_settings()
	)
	root.add_child(reduced_effects_check)

	status_hud_check = CheckButton.new()
	status_hud_check.text = "SHOW IN-GAME STATUS HUD"
	status_hud_check.button_pressed = show_status_hud
	status_hud_check.custom_minimum_size = Vector2(600, 52)
	status_hud_check.add_theme_font_size_override("font_size", 20)
	status_hud_check.toggled.connect(func(enabled: bool) -> void:
		show_status_hud = enabled
		save_settings()
		update_status_visibility()
	)
	root.add_child(status_hud_check)

	settings_back_button = Button.new()
	settings_back_button.text = "SAVE & BACK"
	settings_back_button.custom_minimum_size = Vector2(260, 56)
	settings_back_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	settings_back_button.add_theme_font_size_override("font_size", 22)
	settings_back_button.pressed.connect(show_title)
	root.add_child(settings_back_button)


func load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) != OK:
		return
	difficulty_index = clampi(config.get_value("game", "difficulty", 1), 0, 2)
	reduced_effects = config.get_value("game", "reduced_effects", false)
	show_status_hud = config.get_value("game", "show_status_hud", true)
	language_index = clampi(config.get_value("game", "language", 0), 0, 1)


func save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value("game", "difficulty", difficulty_index)
	config.set_value("game", "reduced_effects", reduced_effects)
	config.set_value("game", "show_status_hud", show_status_hud)
	config.set_value("game", "language", language_index)
	config.save(SETTINGS_PATH)


func update_language() -> void:
	var korean := language_index == 0
	if title_start_button:
		title_start_button.text = "시작" if korean else "START"
	if title_settings_button:
		title_settings_button.text = "세팅" if korean else "SETTINGS"
	if title_subtitle_label:
		title_subtitle_label.text = "5개 스테이지  //  1명의 생존자" if korean else "5 STAGES  //  1 SURVIVOR"
	if enter_hint_label:
		enter_hint_label.text = "ENTER 키를 누르세요" if korean else "PRESS ENTER"
	if tutorial_heading_label:
		tutorial_heading_label.text = "생존 방법" if korean else "HOW TO SURVIVE"
	if tutorial_back_button:
		tutorial_back_button.text = "뒤로" if korean else "BACK"
	if tutorial_start_button:
		tutorial_start_button.text = "아레나 입장" if korean else "ENTER THE ARENA"
	if settings_heading_label:
		settings_heading_label.text = "세팅" if korean else "SETTINGS"
	if language_label:
		language_label.text = "언어" if korean else "LANGUAGE"
	if difficulty_label:
		difficulty_label.text = "난이도" if korean else "DIFFICULTY"
	if reduced_effects_check:
		reduced_effects_check.text = "피격 플래시 줄이기" if korean else "REDUCE DAMAGE FLASHES"
	if status_hud_check:
		status_hud_check.text = "게임 상태 HUD 표시" if korean else "SHOW IN-GAME STATUS HUD"
	if settings_back_button:
		settings_back_button.text = "저장하고 뒤로" if korean else "SAVE & BACK"
	if difficulty_option:
		difficulty_option.clear()
		if korean:
			difficulty_option.add_item("편안함")
			difficulty_option.add_item("표준")
			difficulty_option.add_item("어려움")
		else:
			difficulty_option.add_item("Relaxed")
			difficulty_option.add_item("Standard")
			difficulty_option.add_item("Hard")
		difficulty_option.selected = difficulty_index
	if language_option:
		language_option.selected = language_index

	if tutorial_card_titles.size() >= 4:
		if korean:
			tutorial_card_titles[0].text = "이동"
			tutorial_card_controls[0].text = "W  A  S  D"
			tutorial_card_details[0].text = "아레나를 돌아다니세요.\n적과 접촉하지 마세요."
			tutorial_card_titles[1].text = "대시"
			tutorial_card_controls[1].text = "SHIFT"
			tutorial_card_details[1].text = "이동 방향으로 빠르게 돌진하세요.\n2.2초마다 재충전됩니다."
			tutorial_card_titles[2].text = "전투"
			tutorial_card_controls[2].text = "자동 사격"
			tutorial_card_details[2].text = "가장 가까운 적을 자동으로 조준해\n발사합니다."
			tutorial_card_titles[3].text = "생존"
			tutorial_card_controls[3].text = "5개 스테이지"
			tutorial_card_details[3].text = "XP를 수집해 레벨업하고,\n보스를 처치해 최종 스테이지를 클리어하세요."
		else:
			tutorial_card_titles[0].text = "MOVE"
			tutorial_card_controls[0].text = "W  A  S  D"
			tutorial_card_details[0].text = "Move around the arena.\nStay away from enemy contact."
			tutorial_card_titles[1].text = "DASH"
			tutorial_card_controls[1].text = "SHIFT"
			tutorial_card_details[1].text = "Dash in your movement direction.\nRecharges every 2.2 seconds."
			tutorial_card_titles[2].text = "FIGHT"
			tutorial_card_controls[2].text = "AUTO FIRE"
			tutorial_card_details[2].text = "Your weapon aims and fires at\nthe nearest enemy automatically."
			tutorial_card_titles[3].text = "SURVIVE"
			tutorial_card_controls[3].text = "5 STAGES"
			tutorial_card_details[3].text = "Collect XP, level up, defeat\nbosses, and clear the final stage."
	update_ui()


func update_status_visibility() -> void:
	if gameplay_ui:
		gameplay_ui.visible = show_status_hud if screen == GameScreen.PLAYING else false


func show_title() -> void:
	screen = GameScreen.TITLE
	title_panel.visible = true
	tutorial_panel.visible = false
	settings_panel.visible = false
	gameplay_ui.visible = false
	result_label.visible = false
	stage_label.visible = false
	title_start_button.grab_focus()


func show_tutorial() -> void:
	screen = GameScreen.TUTORIAL
	title_panel.visible = false
	tutorial_panel.visible = true
	settings_panel.visible = false
	gameplay_ui.visible = false
	tutorial_start_button.grab_focus()


func show_settings() -> void:
	screen = GameScreen.SETTINGS
	title_panel.visible = false
	tutorial_panel.visible = false
	settings_panel.visible = true
	gameplay_ui.visible = false
	update_language()
	difficulty_option.selected = difficulty_index
	language_option.selected = language_index
	reduced_effects_check.button_pressed = reduced_effects
	status_hud_check.button_pressed = show_status_hud
	settings_back_button.grab_focus()


func begin_game() -> void:
	screen = GameScreen.PLAYING
	title_panel.visible = false
	tutorial_panel.visible = false
	settings_panel.visible = false
	gameplay_ui.visible = show_status_hud
	result_label.visible = false
	stage_label.visible = true
	create_player()
	update_ui()


func create_player() -> void:
	player = CharacterBody2D.new()
	player.set_script(PlayerScript)
	player.position = get_viewport_rect().size * 0.5
	player.reduced_effects = reduced_effects
	player.damage_multiplier = [0.75, 1.0, 1.35][difficulty_index]
	add_child(player)


func _process(delta: float) -> void:
	if screen == GameScreen.TITLE:
		if Input.is_action_just_pressed("ui_accept"):
			show_tutorial()
		return

	if screen == GameScreen.TUTORIAL:
		if Input.is_action_just_pressed("ui_accept"):
			begin_game()
		elif Input.is_action_just_pressed("ui_cancel"):
			show_title()
		return

	if screen == GameScreen.SETTINGS:
		if Input.is_action_just_pressed("ui_cancel"):
			save_settings()
			show_title()
		return

	if game_over:
		if Input.is_action_just_pressed("ui_accept"):
			get_tree().reload_current_scene()
		return

	elapsed += delta
	stage_banner_time = max(0.0, stage_banner_time - delta)
	var new_stage_index := mini(int(elapsed / 30.0), 4)
	if new_stage_index != stage_index:
		stage_index = new_stage_index
		stage_banner_time = 4.0
		if is_instance_valid(boss):
			boss.queue_free()
		boss = null
		boss_spawned = false
		player.max_health += 5
		player.current_health = min(player.max_health, player.current_health + 20)
		player.move_speed += 6
		score += 250
		fire_timer = 0.0
		queue_redraw()
	fire_timer -= delta
	spawn_timer -= delta
	weapon_timer -= delta
	combo_timer -= delta
	if combo_timer <= 0.0:
		combo = 0
	if weapon_timer <= 0.0:
		weapon_index = (weapon_index + 1) % weapon_names.size()
		weapon_timer = 12.0

	if fire_timer <= 0.0:
		var weapon_interval: float = [0.38, 0.60, 0.32][weapon_index]
		fire_timer = max(0.18, weapon_interval - level * 0.018)
		fire_nearest_enemy()

	if spawn_timer <= 0.0:
		var stage_spawn_limit: float = [0.72, 0.58, 0.46, 0.38, 0.30][stage_index]
		spawn_timer = max(stage_spawn_limit, 1.08 - elapsed * 0.006)
		spawn_enemy()
	if stage_index > 0 and not boss_spawned:
		spawn_boss()

	if player.current_health <= 0:
		end_game()
	elif stage_cleared:
		end_victory()

	update_ui()


func fire_nearest_enemy() -> void:
	var target: Node2D = null
	var nearest_distance := INF
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(enemy):
			continue
		var distance := player.position.distance_squared_to(enemy.position)
		if distance < nearest_distance:
			nearest_distance = distance
			target = enemy

	if target == null:
		return

	var aim_direction := (target.position - player.position).normalized()

	match weapon_index:
		0:
			for angle in [-0.18, -0.09, 0.0, 0.09, 0.18]:
				var pistol_bullet := Area2D.new()
				pistol_bullet.set_script(BulletScript)
				pistol_bullet.position = player.position
				pistol_bullet.direction = aim_direction.rotated(angle)
				pistol_bullet.weapon_type = 0
				add_child(pistol_bullet)
		1:
			for angle in [-0.42, -0.30, -0.18, -0.06, 0.06, 0.18, 0.30, 0.42]:
				var shotgun_bullet := Area2D.new()
				shotgun_bullet.set_script(BulletScript)
				shotgun_bullet.position = player.position
				shotgun_bullet.direction = aim_direction.rotated(angle)
				shotgun_bullet.weapon_type = 1
				add_child(shotgun_bullet)
		2:
			var side := Vector2(-aim_direction.y, aim_direction.x)
			for offset in [-24.0, -12.0, 0.0, 12.0, 24.0]:
				var pulse := Area2D.new()
				pulse.set_script(BulletScript)
				pulse.position = player.position + side * offset
				pulse.direction = aim_direction
				pulse.weapon_type = 2
				add_child(pulse)


func spawn_enemy() -> void:
	var viewport_size := get_viewport_rect().size
	var margin := 70.0
	var side := randi_range(0, 3)
	var enemy_position := Vector2.ZERO
	match side:
		0:
			enemy_position = Vector2(randf_range(0, viewport_size.x), -margin)
		1:
			enemy_position = Vector2(viewport_size.x + margin, randf_range(0, viewport_size.y))
		2:
			enemy_position = Vector2(randf_range(0, viewport_size.x), viewport_size.y + margin)
		3:
			enemy_position = Vector2(-margin, randf_range(0, viewport_size.y))

	spawn_enemy_at(enemy_position)
	if stage_index >= 1 and randf() < 0.35 + stage_index * 0.10:
		var offset := Vector2.from_angle(randf_range(0.0, TAU)) * randf_range(35.0, 70.0)
		spawn_enemy_at(enemy_position + offset)


func spawn_enemy_at(enemy_position: Vector2) -> void:
	var enemy := CharacterBody2D.new()
	enemy.set_script(EnemyScript)
	enemy.position = enemy_position
	enemy.target = player
	var difficulty_speed_multiplier: float = [0.90, 1.0, 1.18][difficulty_index]
	var difficulty_health_bonus: int = [0, 0, 1][difficulty_index]
	enemy.speed = (randf_range(72.0, 105.0) + elapsed * 0.18 + stage_index * 8.0) * difficulty_speed_multiplier
	enemy.health = 2 + int(elapsed / 30.0) + stage_index + difficulty_health_bonus
	enemy.variant = randi_range(0, 2)
	add_child(enemy)


func spawn_boss() -> void:
	boss_spawned = true
	var enemy := CharacterBody2D.new()
	enemy.set_script(EnemyScript)
	enemy.position = Vector2(get_viewport_rect().size.x * 0.5, -80)
	enemy.target = player
	enemy.speed = (58.0 + stage_index * 5.0) * [0.90, 1.0, 1.18][difficulty_index]
	enemy.health = 24 + stage_index * 12 + [0, 0, 10][difficulty_index]
	enemy.variant = 3
	add_child(enemy)
	boss = enemy


func enemy_defeated(enemy: Node2D) -> void:
	kills += 1
	combo = combo + 1 if combo_timer > 0.0 else 1
	combo_timer = 3.0
	score += 10 + (combo - 1) * 2
	if enemy.variant == 3 and enemy == boss:
		boss = null
		score += 500
	if enemy.variant == 3 and stage_index == 4:
		stage_cleared = true
	var pickup := Area2D.new()
	pickup.set_script(PickupScript)
	pickup.position = enemy.position
	pickup.target = player
	pickup.value = 1
	add_child(pickup)
	if enemy.variant == 3:
		for i in range(8):
			var bonus := Area2D.new()
			bonus.set_script(PickupScript)
			bonus.position = enemy.position + Vector2.from_angle(TAU * i / 8.0) * 28
			bonus.target = player
			bonus.value = 2
			add_child(bonus)
	update_ui()


func collect_xp(amount: int) -> void:
	xp += amount
	if xp >= xp_to_next:
		level_up()
	update_ui()


func level_up() -> void:
	level += 1
	xp = 0
	xp_to_next = 5 + level * 2
	player.max_health += 10
	player.current_health = min(player.max_health, player.current_health + 20)
	player.move_speed += 12
	fire_timer = min(fire_timer, 0.18)


func update_ui() -> void:
	if time_label == null or status_label == null:
		return
	var seconds := int(elapsed)
	var korean := language_index == 0
	var display_stage_names := ["네온 외곽", "독성 구역", "크리스탈 유적", "보이드 하이웨이", "코어"] if korean else stage_names
	time_label.text = ("시간 " if korean else "TIME  ") + "%02d:%02d" % [seconds / 60, seconds % 60]
	if stage_label:
		stage_label.text = ("스테이지 " if korean else "STAGE ") + "%d/5 — %s" % [stage_index + 1, display_stage_names[stage_index]]
		stage_label.modulate.a = 1.0 if stage_banner_time > 0.0 else 0.0
	status_label.text = ("스테이지 " if korean else "STAGE ") + "%d/5  %s  LV %d  HP %d/%d  XP %d/%d  %s %d" % [
		stage_index + 1,
		display_stage_names[stage_index],
		level,
		int(player.current_health) if player else 0,
		int(player.max_health) if player else 100,
		xp,
		xp_to_next,
		"처치" if korean else "KILLS",
		kills,
	]
	status_label.text += ("  무기 " if korean else "  WEAPON ") + weapon_names[weapon_index]
	status_label.text += ("  점수 %d" if korean else "  SCORE %d") % score
	if combo > 1:
		status_label.text += ("  콤보 x%d" if korean else "  COMBO x%d") % combo


func end_game() -> void:
	game_over = true
	result_label.visible = true
	result_label.text = ("게임 오버\n점수: %d\nEnter를 눌러 다시 시작" if language_index == 0 else "GAME OVER\nScore: %d\nPress Enter to retry") % score


func end_victory() -> void:
	game_over = true
	result_label.visible = true
	result_label.text = ("스테이지 5 클리어!\n점수: %d\nEnter를 눌러 다시 시작" if language_index == 0 else "STAGE 5 CLEARED!\nScore: %d\nPress Enter to retry") % score
