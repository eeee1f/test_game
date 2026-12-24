extends Area2D

var direction := Vector2.RIGHT
var speed := 520.0
var damage := 1
var lifetime := 2.0
var weapon_type := 0
var trail_timer := 0.0
var trail_positions: Array[Vector2] = []


func _ready() -> void:
	match weapon_type:
		0:
			speed = 520.0
			damage = 1
			lifetime = 1.8
		1:
			speed = 390.0
			damage = 1
			lifetime = 0.72
		2:
			speed = 720.0
			damage = 2
			lifetime = 1.2
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 5
	shape.shape = circle
	add_child(shape)
	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)
	queue_redraw()


func _physics_process(delta: float) -> void:
	position += direction * speed * delta
	lifetime -= delta
	trail_timer -= delta
	if trail_timer <= 0.0:
		trail_positions.append(position)
		if trail_positions.size() > 9:
			trail_positions.pop_front()
		trail_timer = 0.018
	if lifetime <= 0.0:
		queue_free()

	var viewport_size := get_viewport_rect().size
	if position.x < -30 or position.x > viewport_size.x + 30:
		queue_free()
	elif position.y < -30 or position.y > viewport_size.y + 30:
		queue_free()


func _on_area_entered(area: Area2D) -> void:
	hit(area)


func _on_body_entered(body: Node) -> void:
	hit(body)


func hit(body: Node) -> void:
	if body.is_in_group("enemies") and body.has_method("take_damage"):
		body.take_damage(damage)
		queue_free()


func _draw() -> void:
	match weapon_type:
		0:
			draw_line(Vector2(-18, 0), Vector2(2, 0), Color(1.0, 0.88, 0.2, 0.40), 5)
			draw_circle(Vector2.ZERO, 9, Color(1.0, 0.72, 0.12, 0.18))
			draw_circle(Vector2.ZERO, 5, Color(1.0, 0.96, 0.38))
			draw_circle(Vector2(2, 0), 2, Color(1.0, 1.0, 1.0))
		1:
			draw_line(Vector2(-14, 0), Vector2(3, 0), Color(1.0, 0.28, 0.08, 0.55), 7)
			draw_circle(Vector2.ZERO, 7, Color(1.0, 0.36, 0.10, 0.22))
			draw_circle(Vector2.ZERO, 4, Color(1.0, 0.58, 0.16))
			draw_circle(Vector2(1, 0), 2, Color(1.0, 1.0, 0.72))
		2:
			draw_line(Vector2(-28, 0), Vector2(12, 0), Color(0.12, 0.52, 1.0, 0.38), 8)
			draw_line(Vector2(-16, 0), Vector2(10, 0), Color(0.22, 0.78, 1.0), 4)
			draw_circle(Vector2(10, 0), 5, Color(0.48, 0.92, 1.0, 0.30))
			draw_circle(Vector2(10, 0), 3, Color(0.75, 0.96, 1.0))

	for i in range(trail_positions.size() - 1):
		var previous := to_local(trail_positions[i])
		var next_point := to_local(trail_positions[i + 1])
		var alpha := float(i + 1) / float(trail_positions.size()) * 0.28
		var trail_color := Color(1.0, 0.72, 0.12, alpha)
		if weapon_type == 1:
			trail_color = Color(1.0, 0.36, 0.10, alpha)
		elif weapon_type == 2:
			trail_color = Color(0.22, 0.78, 1.0, alpha)
		draw_line(previous, next_point, trail_color, 2)
