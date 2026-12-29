extends Node2D

var target: Node2D
var damage := 12
var speed := 420.0
var projectile_kind := "arrow"
var splash_radius := 0.0
var flight_time := 0.0

func configure(target_node: Node2D, damage_value: int, kind: String, splash: float = 0.0) -> void:
	target = target_node
	damage = maxi(1, damage_value)
	projectile_kind = kind
	splash_radius = maxf(0.0, splash)
	speed = 430.0 if projectile_kind == "arrow" else 310.0
	queue_redraw()

func _process(delta: float) -> void:
	flight_time += delta
	if not is_instance_valid(target) or bool(target.get("is_dead")):
		queue_free()
		return
	var direction := target.global_position - global_position
	if direction.length() <= speed * delta + 10.0:
		_impact()
		return
	global_position += direction.normalized() * speed * delta
	rotation = direction.angle()
	if flight_time > 4.0:
		queue_free()

func _impact() -> void:
	if is_instance_valid(target) and not bool(target.get("is_dead")) and target.has_method("take_damage"):
		target.call("take_damage", damage)
	if splash_radius > 0.0:
		for candidate in get_tree().get_nodes_in_group("hostile"):
			if not is_instance_valid(candidate) or candidate == target or bool(candidate.get("is_dead")):
				continue
			if candidate is Node2D and candidate.global_position.distance_to(global_position) <= splash_radius and candidate.has_method("take_damage"):
				candidate.call("take_damage", maxi(1, int(round(float(damage) * 0.55))))
	queue_free()

func _draw() -> void:
	if projectile_kind == "arrow":
		draw_line(Vector2(-8, 0), Vector2(8, 0), Color(0.92, 0.76, 0.42), 3.0)
		draw_colored_polygon(PackedVector2Array([Vector2(9, 0), Vector2(2, -4), Vector2(2, 4)]), Color(0.98, 0.91, 0.70))
	else:
		draw_circle(Vector2.ZERO, 7.0, Color(0.45, 0.70, 1.0, 0.95))
		draw_arc(Vector2.ZERO, 11.0, 0.0, TAU, 20, Color(0.80, 0.63, 1.0), 2.0, true)
