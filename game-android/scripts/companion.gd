extends CharacterBody2D

signal fallen(companion_index: int)

var leader: Node2D
var companion_index := 0
var barracks_level := 1
var attack_power := 8
var attack_cooldown := 0.0
var attack_interval := 1.15
var move_speed := 128.0
var detect_radius := 230.0
var max_health := 72
var health := 72
var is_dead := false
var sprite: AnimatedSprite2D

func configure(leader_node: Node2D, index: int, damage: int, unit_level: int = 1) -> void:
	leader = leader_node
	companion_index = index
	barracks_level = clampi(unit_level, 1, 3)
	attack_power = maxi(1, damage + (barracks_level - 1) * 3)
	max_health = 68 + barracks_level * 18
	health = max_health
	move_speed = 118.0 + float(barracks_level - 1) * 8.0
	attack_interval = maxf(0.78, 1.18 - float(barracks_level - 1) * 0.12)
	detect_radius = 220.0 + float(barracks_level - 1) * 35.0

func _ready() -> void:
	add_to_group("allied_units")
	add_to_group("companions")
	collision_layer = 0
	collision_mask = 0
	_build_guard_animation()
	queue_redraw()

func _build_guard_animation() -> void:
	var sheet_path := "res://assets/npcs/Fighter2_Walk_without_shadow.png"
	if not ResourceLoader.exists(sheet_path):
		return
	var sheet: Texture2D = load(sheet_path)
	var frames := SpriteFrames.new()
	if frames.has_animation("default"):
		frames.remove_animation("default")
	var directions := ["down", "left", "right", "up"]
	for row in range(directions.size()):
		var animation_name: String = "walk_" + String(directions[row])
		frames.add_animation(animation_name)
		frames.set_animation_loop(animation_name, true)
		frames.set_animation_speed(animation_name, 9.0)
		for frame_index in range(6):
			var atlas := AtlasTexture.new()
			atlas.atlas = sheet
			atlas.region = Rect2(frame_index * 32, row * 32, 32, 32)
			frames.add_frame(animation_name, atlas, 0.10)
	sprite = AnimatedSprite2D.new()
	sprite.sprite_frames = frames
	sprite.position = Vector2(0, -8)
	sprite.scale = Vector2.ONE * (1.28 + float(barracks_level - 1) * 0.06)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.play("walk_down")
	add_child(sprite)

func _physics_process(delta: float) -> void:
	if is_dead:
		velocity = Vector2.ZERO
		return
	attack_cooldown = maxf(0.0, attack_cooldown - delta)
	if leader == null or not is_instance_valid(leader):
		velocity = Vector2.ZERO
		return

	# A trained guard tries to leave marked boss impact zones before they resolve.
	var escape_direction := _incoming_danger_direction()
	if escape_direction.length_squared() > 0.01:
		_move_in_direction(escape_direction.normalized(), delta, 1.35)
		return

	var enemy := _nearest_enemy()
	if enemy != null:
		var to_enemy: Vector2 = enemy.global_position - global_position
		if to_enemy.length() > 44.0:
			_move_in_direction(to_enemy.normalized(), delta)
		elif attack_cooldown <= 0.0 and enemy.has_method("take_damage"):
			enemy.call("take_damage", attack_power)
			attack_cooldown = attack_interval
			velocity = Vector2.ZERO
		else:
			velocity = Vector2.ZERO
		return

	# Keep a loose formation around the hero rather than piling onto one point.
	var row := int(companion_index / 3)
	var column := companion_index % 3
	var follow_offset := Vector2(-34.0 + float(column) * 34.0, 48.0 + float(row) * 25.0)
	var follow_position := leader.global_position + follow_offset
	var to_leader := follow_position - global_position
	if to_leader.length() > 18.0:
		_move_in_direction(to_leader.normalized(), delta)
	else:
		velocity = Vector2.ZERO

func _incoming_danger_direction() -> Vector2:
	for candidate in get_tree().get_nodes_in_group("hostile"):
		if not is_instance_valid(candidate) or not bool(candidate.get("pending_attack")):
			continue
		var kind := String(candidate.get("special_attack_kind"))
		if kind == "":
			continue
		var danger_center: Variant = candidate.get("special_attack_position")
		if not danger_center is Vector2:
			continue
		var danger_position: Vector2 = danger_center
		var radius := float(candidate.get("special_attack_radius"))
		var closest_danger_point := danger_position
		if kind in ["stag_charge", "bat_dive"]:
			var start_point: Variant = candidate.get("special_attack_origin")
			if start_point is Vector2:
				var start_position: Vector2 = start_point
				var danger_segment := danger_position - start_position
				var segment_length_squared := danger_segment.length_squared()
				if segment_length_squared > 0.001:
					var segment_weight := clampf((global_position - start_position).dot(danger_segment) / segment_length_squared, 0.0, 1.0)
					closest_danger_point = start_position + danger_segment * segment_weight
		var danger_distance := global_position.distance_to(closest_danger_point)
		var danger_width := 18.0 if kind in ["stag_charge", "bat_dive"] else radius + 12.0
		if danger_distance <= danger_width:
			var away: Vector2 = global_position - closest_danger_point
			if away.length_squared() <= 0.001:
				away = global_position - candidate.global_position
			if away.length_squared() <= 0.001:
				away = Vector2.RIGHT.rotated(float(companion_index) * 1.7)
			return away.normalized()
	return Vector2.ZERO

func _nearest_enemy() -> Node2D:
	var nearest: Node2D = null
	var best_score := detect_radius
	for candidate in get_tree().get_nodes_in_group("hostile"):
		if not is_instance_valid(candidate) or bool(candidate.get("is_dead")):
			continue
		if not candidate.has_method("take_damage"):
			continue
		var distance := global_position.distance_to(candidate.global_position)
		if distance > detect_radius:
			continue
		var leader_distance := leader.global_position.distance_to(candidate.global_position)
		# Prefer helping when an enemy is close to the player under attack.
		var score := distance
		if leader_distance <= 155.0:
			score -= 58.0
		if bool(candidate.get("is_boss")) and barracks_level >= 2:
			score -= 12.0
		if score < best_score:
			best_score = score
			nearest = candidate as Node2D
	return nearest

func _distance_to_segment(point: Vector2, segment_start: Vector2, segment_end: Vector2) -> float:
	var segment := segment_end - segment_start
	var length_squared := segment.length_squared()
	if length_squared <= 0.001:
		return point.distance_to(segment_start)
	var weight := clampf((point - segment_start).dot(segment) / length_squared, 0.0, 1.0)
	return point.distance_to(segment_start + segment * weight)

func receive_damage(amount: int) -> void:
	if is_dead or amount <= 0:
		return
	var reduced_damage := maxi(1, amount - (barracks_level - 1) * 2)
	health = maxi(0, health - reduced_damage)
	queue_redraw()
	if health <= 0:
		is_dead = true
		fallen.emit(companion_index)
		queue_free()

func _move_in_direction(direction: Vector2, delta: float, speed_scale: float = 1.0) -> void:
	global_position += direction * move_speed * speed_scale * delta
	if sprite == null:
		return
	if absf(direction.x) > absf(direction.y):
		sprite.play("walk_right")
		sprite.flip_h = direction.x < 0.0
	else:
		sprite.flip_h = false
		sprite.play("walk_down" if direction.y > 0.0 else "walk_up")

func _draw() -> void:
	if health >= max_health or is_dead:
		return
	var width := 25.0
	draw_rect(Rect2(-width * 0.5, -38.0, width, 4.0), Color(0.08, 0.08, 0.08, 0.9), true)
	draw_rect(Rect2(-width * 0.5 + 1.0, -37.0, (width - 2.0) * float(health) / float(max_health), 2.0), Color(0.26, 0.82, 0.42), true)
