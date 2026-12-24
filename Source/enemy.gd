extends CharacterBody2D

var target: Node2D
var speed := 90.0
var health := 2
var max_health := 2
var attack_timer := 0.0
var variant := 0


func _ready() -> void:
	add_to_group("enemies")
	max_health = health
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 34 if variant == 3 else 15
	shape.shape = circle
	add_child(shape)
	queue_redraw()


func _physics_process(delta: float) -> void:
	attack_timer = max(0.0, attack_timer - delta)
	if not is_instance_valid(target):
		return

	var direction := (target.position - position).normalized()
	velocity = direction * speed
	move_and_slide()

	if position.distance_to(target.position) < 34.0 and attack_timer <= 0.0:
		if target.has_method("take_damage"):
			target.take_damage(10)
		attack_timer = 1.0


func take_damage(amount: int) -> void:
	health -= amount
	queue_redraw()
	modulate = Color(1.8, 0.5, 0.5)
	var tree := get_tree()
	if tree:
		await tree.create_timer(0.05).timeout
	if health <= 0:
		var main := get_parent()
		if main and main.has_method("enemy_defeated"):
			main.enemy_defeated(self)
		queue_free()
	elif is_instance_valid(self):
		modulate = Color.WHITE


func _draw() -> void:
	match variant:
		0:
			draw_mutant()
		1:
			draw_hunter()
		2:
			draw_drone()
		3:
			draw_boss()


func draw_mutant() -> void:
	# Pixel mutant with stepped outline and 2x block shading.
	draw_rect(Rect2(-12, -14, 24, 4), Color(0.22, 0.04, 0.10))
	draw_rect(Rect2(-16, -10, 32, 20), Color(0.58, 0.08, 0.20))
	draw_rect(Rect2(-12, 10, 24, 8), Color(0.22, 0.04, 0.10))
	draw_rect(Rect2(-20, -4, 4, 12), Color(0.58, 0.08, 0.20))
	draw_rect(Rect2(16, -4, 4, 12), Color(0.58, 0.08, 0.20))
	draw_rect(Rect2(-8, -6, 4, 4), Color(1.0, 0.62, 0.72))
	draw_rect(Rect2(4, -6, 4, 4), Color(1.0, 0.62, 0.72))
	draw_rect(Rect2(-4, 6, 8, 4), Color(1.0, 0.34, 0.18))


func draw_hunter() -> void:
	# Pixel hunter with stepped armor and high-contrast weapon blades.
	draw_rect(Rect2(-10, -16, 20, 32), Color(0.72, 0.12, 0.22))
	draw_rect(Rect2(-14, -10, 28, 20), Color(0.72, 0.12, 0.22))
	draw_rect(Rect2(-6, -20, 12, 4), Color(0.22, 0.04, 0.08))
	draw_rect(Rect2(-18, 2, 36, 4), Color(0.22, 0.04, 0.08))
	draw_rect(Rect2(-20, 6, 10, 4), Color(0.95, 0.74, 0.48))
	draw_rect(Rect2(10, 6, 10, 4), Color(0.95, 0.74, 0.48))
	draw_rect(Rect2(-6, -8, 4, 4), Color(1.0, 0.82, 0.26))
	draw_rect(Rect2(2, -8, 4, 4), Color(1.0, 0.82, 0.26))


func draw_drone() -> void:
	# Pixel drone with stepped wings and a square targeting eye.
	draw_rect(Rect2(-8, -8, 16, 16), Color(0.24, 0.10, 0.31))
	draw_rect(Rect2(-20, -2, 12, 4), Color(0.45, 0.18, 0.52))
	draw_rect(Rect2(8, -2, 12, 4), Color(0.45, 0.18, 0.52))
	draw_rect(Rect2(-16, -8, 6, 4), Color(0.92, 0.24, 0.48))
	draw_rect(Rect2(10, -8, 6, 4), Color(0.92, 0.24, 0.48))
	draw_rect(Rect2(-4, -4, 8, 8), Color(0.12, 0.04, 0.18))
	draw_rect(Rect2(-2, -2, 4, 4), Color(1.0, 0.86, 0.20))


func draw_boss() -> void:
	draw_circle(Vector2.ZERO, 34, Color(0.22, 0.08, 0.27))
	draw_circle(Vector2.ZERO, 26, Color(0.72, 0.12, 0.30))
	draw_arc(Vector2.ZERO, 39, 0, TAU, 32, Color(1.0, 0.35, 0.18), 5)
	draw_circle(Vector2(-10, -6), 5, Color(1.0, 0.82, 0.24))
	draw_circle(Vector2(10, -6), 5, Color(1.0, 0.82, 0.24))
	draw_polygon([
		Vector2(-24, 8), Vector2(-38, 24), Vector2(-18, 20)
	], [Color(0.88, 0.32, 0.46)])
	draw_polygon([
		Vector2(24, 8), Vector2(38, 24), Vector2(18, 20)
	], [Color(0.88, 0.32, 0.46)])

	var bar_width := 84.0
	var bar_height := 8.0
	var bar_position := Vector2(-bar_width * 0.5, -52.0)
	draw_rect(Rect2(bar_position - Vector2(2, 2), Vector2(bar_width + 4, bar_height + 4)), Color(0.025, 0.02, 0.06))
	var health_ratio: float = 1.0
	if max_health > 0:
		health_ratio = float(health) / float(max_health)
	health_ratio = max(0.0, min(1.0, health_ratio))
	draw_rect(Rect2(bar_position, Vector2(bar_width * health_ratio, bar_height)), Color(1.0, 0.32, 0.22))
	draw_rect(Rect2(bar_position, Vector2(bar_width * health_ratio, 2)), Color(1.0, 0.78, 0.48))
