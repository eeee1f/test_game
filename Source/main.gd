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
var title_start_button: Button
var tutorial_start_button: Button
var tutorial_back_button: Button

enum GameScreen { TITLE, TUTORIAL, PLAYING }
var screen := GameScreen.TITLE


func _ready() -> void:
	z_index = -100
	queue_redraw()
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
	update_ui()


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
	glow.offset_left = -250
	glow.offset_right = 250
	glow.offset_top = -210
	glow.offset_bottom = 210
	glow.color = Color(0.05, 0.20, 0.25, 0.20)
	title_panel.add_child(glow)

	var title_box := VBoxContainer.new()
	title_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	title_box.position = Vector2(-280, -180)
	title_box.custom_minimum_size = Vector2(560, 360)
	title_box.add_theme_constant_override("separation", 18)
	title_panel.add_child(title_box)

	var title_label := Label.new()
	title_label.text = "NEON\nSURVIVORS"
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.add_theme_font_size_override("font_size", 72)
	title_label.add_theme_color_override("font_color", Color(0.82, 1.0, 0.96))
	title_box.add_child(title_label)

	var subtitle := Label.new()
	subtitle.text = "5 STAGES  //  1 SURVIVOR"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 22)
	subtitle.add_theme_color_override("font_color", Color(0.38, 0.88, 0.92))
	title_box.add_child(subtitle)

	title_start_button = Button.new()
	title_start_button.text = "START"
	title_start_button.custom_minimum_size = Vector2(260, 64)
	title_start_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	title_start_button.add_theme_font_size_override("font_size", 28)
	title_start_button.pressed.connect(show_tutorial)
	title_box.add_child(title_start_button)

	var enter_hint := Label.new()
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
	title.text = card_title
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color(0.38, 0.88, 0.92))
	box.add_child(title)

	var control := Label.new()
	control.text = control_text
	control.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	control.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	control.custom_minimum_size = Vector2(0, 90)
	control.add_theme_font_size_override("font_size", 26)
	control.add_theme_color_override("font_color", Color(1.0, 0.82, 0.18))
	box.add_child(control)

	var details := Label.new()
	details.text = description
	details.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details.add_theme_font_size_override("font_size", 16)
	details.add_theme_color_override("font_color", Color(0.78, 0.86, 0.86))
	box.add_child(details)

	return panel


func show_title() -> void:
	screen = GameScreen.TITLE
	title_panel.visible = true
	tutorial_panel.visible = false
	gameplay_ui.visible = false
	result_label.visible = false
	stage_label.visible = false
	title_start_button.grab_focus()


func show_tutorial() -> void:
	screen = GameScreen.TUTORIAL
	title_panel.visible = false
	tutorial_panel.visible = true
	gameplay_ui.visible = false
	tutorial_start_button.grab_focus()


func begin_game() -> void:
	screen = GameScreen.PLAYING
	title_panel.visible = false
	tutorial_panel.visible = false
	gameplay_ui.visible = true
	result_label.visible = false
	stage_label.visible = true
	create_player()
	update_ui()


func create_player() -> void:
	player = CharacterBody2D.new()
	player.set_script(PlayerScript)
	player.position = get_viewport_rect().size * 0.5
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
	enemy.speed = randf_range(72.0, 105.0) + elapsed * 0.18 + stage_index * 8.0
	enemy.health = 2 + int(elapsed / 30.0) + stage_index
	enemy.variant = randi_range(0, 2)
	add_child(enemy)


func spawn_boss() -> void:
	boss_spawned = true
	var enemy := CharacterBody2D.new()
	enemy.set_script(EnemyScript)
	enemy.position = Vector2(get_viewport_rect().size.x * 0.5, -80)
	enemy.target = player
	enemy.speed = 58.0 + stage_index * 5.0
	enemy.health = 24 + stage_index * 12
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
	time_label.text = "TIME  %02d:%02d" % [seconds / 60, seconds % 60]
	if stage_label:
		stage_label.text = "STAGE %d/5 — %s" % [stage_index + 1, stage_names[stage_index]]
		stage_label.modulate.a = 1.0 if stage_banner_time > 0.0 else 0.0
	status_label.text = "STAGE %d/5  %s  LV %d  HP %d/%d  XP %d/%d  KILLS %d" % [
		stage_index + 1,
		stage_names[stage_index],
		level,
		int(player.current_health) if player else 0,
		int(player.max_health) if player else 100,
		xp,
		xp_to_next,
		kills,
	]
	status_label.text += "  WEAPON " + weapon_names[weapon_index]
	status_label.text += "  SCORE %d" % score
	if combo > 1:
		status_label.text += "  COMBO x%d" % combo


func end_game() -> void:
	game_over = true
	result_label.visible = true
	result_label.text = "GAME OVER\nScore: %d\nPress Enter to retry" % score


func end_victory() -> void:
	game_over = true
	result_label.visible = true
	result_label.text = "STAGE 5 CLEARED!\nScore: %d\nPress Enter to retry" % score
