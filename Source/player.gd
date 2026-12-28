extends CharacterBody2D

var max_health := 100
var current_health := 100
var move_speed := 220.0
var invulnerable_time := 0.0
var dash_timer := 0.0
var dash_cooldown := 0.0
var dash_direction := Vector2.ZERO
var damage_multiplier := 1.0
var reduced_effects := false


func _ready() -> void:
	add_to_group("player")
	if not InputMap.has_action("ui_shift"):
		InputMap.add_action("ui_shift")
		var shift_event := InputEventKey.new()
		shift_event.keycode = KEY_SHIFT
		InputMap.action_add_event("ui_shift", shift_event)
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 18
	shape.shape = circle
	add_child(shape)
	queue_redraw()


func _physics_process(delta: float) -> void:
	invulnerable_time = max(0.0, invulnerable_time - delta)
	dash_cooldown = max(0.0, dash_cooldown - delta)
	dash_timer = max(0.0, dash_timer - delta)
	var input := Vector2(
		Input.get_axis("ui_left", "ui_right"),
		Input.get_axis("ui_up", "ui_down")
	)
	if input != Vector2.ZERO:
		dash_direction = input.normalized()
	if Input.is_action_just_pressed("ui_shift") and dash_cooldown <= 0.0:
		dash_timer = 0.16
		dash_cooldown = 2.2
		dash_direction = input.normalized() if input != Vector2.ZERO else Vector2.RIGHT
	if dash_timer > 0.0:
		velocity = dash_direction * move_speed * 3.2
	else:
		velocity = input.normalized() * move_speed
	move_and_slide()

	var viewport_size := get_viewport_rect().size
	position.x = clamp(position.x, 20, viewport_size.x - 20)
	position.y = clamp(position.y, 20, viewport_size.y - 20)


func take_damage(amount: int) -> void:
	if invulnerable_time > 0.0:
		return
	current_health -= maxi(1, int(float(amount) * damage_multiplier))
	invulnerable_time = 0.8
	queue_redraw()


func _draw() -> void:
	# 2-pixel-grid chibi sprite: dark outline, limited palette, strong silhouette.
	draw_rect(Rect2(-10, -20, 20, 4), Color(0.10, 0.14, 0.20))
	draw_rect(Rect2(-8, -22, 16, 8), Color(0.82, 0.88, 0.94))
	draw_rect(Rect2(-12, -14, 24, 4), Color(0.10, 0.14, 0.20))
	draw_rect(Rect2(-10, -12, 20, 14), Color(0.80, 0.86, 0.92))
	draw_rect(Rect2(-12, -4, 24, 12), Color(0.10, 0.14, 0.20))
	draw_rect(Rect2(-10, -2, 20, 12), Color(0.08, 0.58, 0.68))
	draw_rect(Rect2(-6, 10, 12, 4), Color(0.05, 0.18, 0.24))
	draw_rect(Rect2(-14, 2, 4, 10), Color(0.10, 0.14, 0.20))
	draw_rect(Rect2(10, 2, 4, 10), Color(0.10, 0.14, 0.20))
	draw_rect(Rect2(-13, 4, 4, 6), Color(0.08, 0.58, 0.68))
	draw_rect(Rect2(14, 4, 14, 6), Color(0.10, 0.14, 0.20))
	draw_rect(Rect2(16, 6, 10, 4), Color(0.68, 0.72, 0.74))
	draw_rect(Rect2(26, 6, 4, 4), Color(1.0, 0.82, 0.18))
	draw_rect(Rect2(-5, -9, 3, 3), Color(0.08, 0.12, 0.18))
	draw_rect(Rect2(3, -9, 3, 3), Color(0.08, 0.12, 0.18))
	draw_rect(Rect2(-2, -3, 4, 2), Color(0.42, 1.0, 0.86))
	if invulnerable_time > 0.0 and not reduced_effects:
		draw_rect(Rect2(-18, -24, 36, 2), Color(1, 1, 1, 0.7))
		draw_rect(Rect2(-18, 14, 36, 2), Color(1, 1, 1, 0.7))
