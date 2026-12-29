extends Node2D

var tower_id := "arrow_tower"
var tower_level := 1
var attack_range := 620.0
var attack_interval := 1.10
var attack_damage := 11
var splash_radius := 0.0
var attack_timer := 0.6
var scan_timer := 0.0

func configure(id: String, level: int) -> void:
	tower_id = id
	tower_level = clampi(level, 1, 3)
	if tower_id == "mage_tower":
		attack_range = 580.0 + float(tower_level - 1) * 24.0
		attack_interval = 2.05 - float(tower_level - 1) * 0.18
		attack_damage = 19 + (tower_level - 1) * 7
		splash_radius = 52.0 + float(tower_level - 1) * 10.0
	else:
		attack_range = 620.0 + float(tower_level - 1) * 24.0
		attack_interval = 1.10 - float(tower_level - 1) * 0.12
		attack_damage = 11 + (tower_level - 1) * 4
		splash_radius = 0.0
	queue_redraw()

func _ready() -> void:
	add_to_group("village_defense_towers")
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	queue_redraw()

func _process(delta: float) -> void:
	attack_timer = maxf(0.0, attack_timer - delta)
	scan_timer -= delta
	if attack_timer > 0.0 or scan_timer > 0.0:
		return
	scan_timer = 0.22
	var target := _nearest_hostile()
	if target == null:
		return
	attack_timer = attack_interval
	_fire_projectile(target)

func _nearest_hostile() -> Node2D:
	var nearest: Node2D = null
	var best_distance := attack_range
	for candidate in get_tree().get_nodes_in_group("hostile"):
		if not is_instance_valid(candidate) or bool(candidate.get("is_dead")):
			continue
		if not candidate.has_method("take_damage"):
			continue
		var distance := global_position.distance_to(candidate.global_position)
		if distance < best_distance:
			best_distance = distance
			nearest = candidate as Node2D
	return nearest

func _fire_projectile(target: Node2D) -> void:
	if not is_instance_valid(target) or get_parent() == null:
		return
	var projectile := Node2D.new()
	projectile.name = "ArrowTowerBolt" if tower_id == "arrow_tower" else "MageTowerOrb"
	projectile.z_index = 11
	get_parent().add_child(projectile)
	projectile.global_position = global_position + Vector2(0, -42)
	var shape := Polygon2D.new()
	if tower_id == "arrow_tower":
		shape.polygon = PackedVector2Array([Vector2(0, -7), Vector2(13, 0), Vector2(0, 7), Vector2(-9, 0)])
		shape.color = Color(1.0, 0.82, 0.39)
	else:
		shape.polygon = PackedVector2Array([Vector2(0, -11), Vector2(8, -4), Vector2(11, 0), Vector2(8, 4), Vector2(0, 11), Vector2(-8, 4), Vector2(-11, 0), Vector2(-8, -4)])
		shape.color = Color(0.44, 0.78, 1.0) if tower_level < 3 else Color(0.73, 0.55, 1.0)
	projectile.add_child(shape)
	var destination := target.global_position + Vector2(0, -16)
	var travel_time := clampf(projectile.global_position.distance_to(destination) / 640.0, 0.16, 0.55)
	var tween := projectile.create_tween()
	tween.tween_property(projectile, "global_position", destination, travel_time)
	tween.finished.connect(func() -> void:
		if is_instance_valid(target) and not bool(target.get("is_dead")) and target.has_method("take_damage"):
			target.call("take_damage", attack_damage)
			if splash_radius > 0.0:
				for nearby in get_tree().get_nodes_in_group("hostile"):
					if nearby == target or not is_instance_valid(nearby) or bool(nearby.get("is_dead")):
						continue
					if nearby.global_position.distance_to(destination) <= splash_radius and nearby.has_method("take_damage"):
						nearby.call("take_damage", maxi(1, int(attack_damage * 0.55)))
		if is_instance_valid(projectile):
			projectile.queue_free()
	)

func _draw() -> void:
	var stone := Color(0.42, 0.48, 0.47) if tower_id == "mage_tower" else Color(0.48, 0.37, 0.23)
	var trim := Color(0.76, 0.84, 0.87) if tower_id == "mage_tower" else Color(0.90, 0.70, 0.38)
	draw_colored_polygon(PackedVector2Array([Vector2(-42, 18), Vector2(34, 18), Vector2(46, 29), Vector2(-34, 29)]), Color(0.04, 0.05, 0.04, 0.42))
	draw_rect(Rect2(-31, -3, 62, 28), stone, true)
	draw_rect(Rect2(-31, -3, 62, 28), trim.darkened(0.28), false, 3.0)
	if tower_id == "arrow_tower":
		draw_colored_polygon(PackedVector2Array([Vector2(-27, 0), Vector2(-19, -48), Vector2(19, -48), Vector2(27, 0)]), Color(0.43, 0.27, 0.15))
		draw_colored_polygon(PackedVector2Array([Vector2(-23, -46), Vector2(0, -66), Vector2(23, -46)]), Color(0.27, 0.34, 0.29))
		draw_line(Vector2(0, -61), Vector2(0, -22), trim, 4.0)
		draw_arc(Vector2(0, -43), 18.0, -1.15, 1.15, 20, Color(0.92, 0.82, 0.58), 3.0, true)
		draw_line(Vector2(-12, -43), Vector2(12, -43), Color(0.96, 0.88, 0.67), 2.0)
		for level_mark in range(tower_level):
			draw_circle(Vector2(-18.0 + float(level_mark) * 18.0, 12), 3.0, trim)
	else:
		draw_colored_polygon(PackedVector2Array([Vector2(-29, 0), Vector2(-21, -50), Vector2(0, -67), Vector2(21, -50), Vector2(29, 0)]), Color(0.29, 0.30, 0.43))
		draw_rect(Rect2(-13, -48, 26, 44), Color(0.38, 0.42, 0.58), true)
		draw_colored_polygon(PackedVector2Array([Vector2(-19, -48), Vector2(0, -72), Vector2(19, -48)]), Color(0.24, 0.20, 0.43))
		draw_circle(Vector2(0, -40), 10.0 + float(tower_level), Color(0.45, 0.81, 1.0, 0.34))
		draw_circle(Vector2(0, -40), 5.5 + float(tower_level) * 0.6, Color(0.73, 0.91, 1.0))
		draw_arc(Vector2(0, -40), 19.0 + float(tower_level) * 2.0, 0.0, TAU, 28, trim, 2.0, true)
		for level_mark in range(tower_level):
			draw_circle(Vector2(-18.0 + float(level_mark) * 18.0, 12), 3.0, Color(0.72, 0.64, 1.0))
