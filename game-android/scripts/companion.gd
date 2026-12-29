extends CharacterBody2D

signal fallen(companion_index: int)

var leader: Node2D
var companion_index := 0
var attack_power := 8
var attack_cooldown := 0.0
var move_speed := 128.0
var max_health := 72
var health := 72
var is_dead := false
var sprite: AnimatedSprite2D

func configure(leader_node: Node2D, index: int, damage: int) -> void:
	leader = leader_node
	companion_index = index
	attack_power = maxi(1, damage)
	max_health = 72 + maxi(0, damage - 8) * 2
	health = max_health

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
	sprite.scale = Vector2.ONE * 1.35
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
	var enemy := _nearest_enemy()
	if enemy != null:
		var to_enemy: Vector2 = enemy.global_position - global_position
		if to_enemy.length() > 44.0:
			_move_in_direction(to_enemy.normalized(), delta)
		elif attack_cooldown <= 0.0 and enemy.has_method("take_damage"):
			enemy.call("take_damage", attack_power)
			attack_cooldown = 1.15
			velocity = Vector2.ZERO
		else:
			velocity = Vector2.ZERO
		return
	var row := int(companion_index / 3)
	var column := companion_index % 3
	var follow_offset := Vector2(-34.0 + float(column) * 34.0, 48.0 + float(row) * 25.0)
	var follow_position := leader.global_position + follow_offset
	var to_leader := follow_position - global_position
	if to_leader.length() > 18.0:
		_move_in_direction(to_leader.normalized(), delta)
	else:
		velocity = Vector2.ZERO

func _nearest_enemy() -> Node2D:
	if get_tree() == null:
		return null
	var nearest: Node2D
	var best_distance := 230.0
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

func receive_damage(amount: int) -> void:
	if is_dead or amount <= 0:
		return
	health = maxi(0, health - amount)
	queue_redraw()
	if health <= 0:
		is_dead = true
		fallen.emit(companion_index)
		queue_free()

func _move_in_direction(direction: Vector2, delta: float) -> void:
	global_position += direction * move_speed * delta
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
