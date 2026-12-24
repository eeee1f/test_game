extends Area2D

var target: Node2D
var value := 1
var lifetime := 12.0


func _ready() -> void:
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 8
	shape.shape = circle
	add_child(shape)
	body_entered.connect(_on_body_entered)
	queue_redraw()


func _physics_process(delta: float) -> void:
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()
	if not is_instance_valid(target):
		return
	var distance := position.distance_to(target.position)
	if distance < 170.0:
		position = position.move_toward(target.position, (220.0 + (170.0 - distance) * 5.0) * delta)


func _on_body_entered(body: Node) -> void:
	if not body.is_in_group("player"):
		return
	var main := get_parent()
	if main and main.has_method("collect_xp"):
		main.collect_xp(value)
	queue_free()


func _draw() -> void:
	draw_circle(Vector2.ZERO, 7, Color(0.35, 1.0, 0.72))
	draw_circle(Vector2.ZERO, 3, Color(1.0, 1.0, 1.0))
