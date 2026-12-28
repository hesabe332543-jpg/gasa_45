extends CharacterBody2D
class_name AdventureEnemy

signal defeated(gold_reward: int, xp_reward: int, death_position: Vector2)

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

var creature_id := "goblin"
var pack_id := "voxel-dungeon"
var target: Node2D
var max_health := 28
var health := 28
var move_speed := 56.0
var contact_damage := 8
var gold_reward := 5
var xp_reward := 12
var attack_range := 42.0
var attack_cooldown := 0.0
var attack_interval := 1.1
var attack_timer := 0.0
var hurt_timer := 0.0
var death_timer := 0.0
var aggro_range := 220.0
var leash_range := 420.0
var patrol_radius := 62.0
var patrol_timer := 0.0
var home_position := Vector2.ZERO
var patrol_target := Vector2.ZERO
var is_boss := false
var is_dead := false
var current_state := "idle"
var current_facing := "down"
var _clip_anchor := Vector2(32, 58)
var _clip_size := Vector2(64, 64)
var rng := RandomNumberGenerator.new()

func configure(id: String, pack: String, player_target: Node2D, level: int = 1, boss: bool = false) -> void:
	creature_id = id
	pack_id = pack
	target = player_target
	is_boss = boss
	home_position = global_position
	patrol_target = home_position
	rng.randomize()

	max_health = (220 if boss else 30) + level * (45 if boss else 8)
	health = max_health
	gold_reward = 180 + level * 18 if boss else 9 + level * 4
	xp_reward = 260 + level * 35 if boss else 16 + level * 6
	leash_range = 520.0 if boss else 390.0

	match creature_id:
		"moss_slime", "slime_green":
			move_speed = 42.0 + level * 1.5
			contact_damage = 6 + level * 2
			attack_range = 38.0
			aggro_range = 175.0
			attack_interval = 1.45
		"canopy_spider":
			move_speed = 78.0 + level * 1.8
			contact_damage = 8 + level * 2
			attack_range = 43.0
			aggro_range = 245.0
			attack_interval = 0.92
		"oak_treant":
			move_speed = 34.0 + level
			contact_damage = 14 + level * 3
			attack_range = 54.0
			aggro_range = 190.0
			attack_interval = 1.75
		"grove_stag":
			move_speed = 88.0 + level * 1.5
			contact_damage = 10 + level * 2
			attack_range = 48.0
			aggro_range = 250.0
			attack_interval = 1.10
		"goblin":
			move_speed = 62.0 + level * 2.0
			contact_damage = 9 + level * 2
			attack_range = 44.0
			aggro_range = 220.0
			attack_interval = 1.15
		"ghost":
			move_speed = 82.0 + level * 1.5
			contact_damage = 11 + level * 2
			attack_range = 46.0
			aggro_range = 275.0
			attack_interval = 0.95
		"skeleton":
			move_speed = 54.0 + level * 1.7
			contact_damage = 12 + level * 2
			attack_range = 47.0
			aggro_range = 230.0
			attack_interval = 1.30
		"golem":
			move_speed = 36.0 + level
			contact_damage = 20 + level * 3
			attack_range = 64.0
			aggro_range = 325.0
			attack_interval = 1.85
		"ruin_golem", "golem_magma":
			move_speed = 31.0 + level
			contact_damage = 25 + level * 4
			attack_range = 72.0
			aggro_range = 350.0
			attack_interval = 2.0
		"grove_watcher":
			move_speed = 39.0 + level
			contact_damage = 13 + level * 3
			attack_range = 58.0
			aggro_range = 240.0
			attack_interval = 1.55
		"bat":
			move_speed = 96.0 + level * 2.0
			contact_damage = 7 + level * 2
			attack_range = 39.0
			aggro_range = 280.0
			attack_interval = 0.82
		"orc":
			move_speed = 57.0 + level
			contact_damage = 15 + level * 3
			attack_range = 50.0
			aggro_range = 235.0
			attack_interval = 1.35
		"knight":
			move_speed = 46.0 + level
			contact_damage = 18 + level * 3
			attack_range = 52.0
			aggro_range = 250.0
			attack_interval = 1.45
		"orc_chieftain":
			move_speed = 48.0 + level
			contact_damage = 24 + level * 4
			attack_range = 66.0
			aggro_range = 330.0
			attack_interval = 1.75
		_:
			move_speed = 52.0 + level * 2.4
			contact_damage = 7 + level * 2
			attack_range = 42.0
			aggro_range = 220.0
			attack_interval = 1.15

	if boss:
		move_speed = minf(move_speed, 43.0)
		contact_damage = 22 + level * 3
		attack_range = 62.0
		aggro_range = 340.0
		attack_interval = 1.8

	collision_layer = 4
	collision_mask = 1
	_build_creature_animations()
	queue_redraw()

func _build_creature_animations() -> void:
	var atlas_path := "res://assets/world-packs/" + pack_id + "/creatures/atlas.json"
	if not FileAccess.file_exists(atlas_path):
		push_error("Creature atlas missing: " + atlas_path)
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(atlas_path))
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("Creature atlas JSON is invalid: " + atlas_path)
		return

	var frames := SpriteFrames.new()
	if frames.has_animation("default"):
		frames.remove_animation("default")
	var page_cache: Dictionary = {}
	var clip_found := false

	for clip_key in parsed.get("animations", {}).keys():
		if not String(clip_key).begins_with(creature_id + "_"):
			continue
		var meta: Dictionary = parsed.animations[clip_key]
		var facing: String = String(meta.get("facing", "down"))
		var action: String = String(meta.get("animation", "idle"))
		if action in ["fly", "hop"]:
			action = "walk"
		elif action in ["slam", "roar", "cast", "attack_quick"]:
			action = "attack"

		var animation_name := facing + "_" + action
		if not frames.has_animation(animation_name):
			frames.add_animation(animation_name)
			frames.set_animation_loop(animation_name, bool(meta.get("loop", false)))
			frames.set_animation_speed(animation_name, 1.0)

		var page_name: String = String(meta.get("page", ""))
		if not page_cache.has(page_name):
			var page_path := "res://assets/world-packs/" + pack_id + "/creatures/" + page_name
			page_cache[page_name] = load(page_path)
		var page_texture: Texture2D = page_cache[page_name]
		if page_texture == null:
			continue

		var rects: Array = meta.get("rects", [])
		var durations: Array = meta.get("frameDurationsMs", [])
		for index in range(rects.size()):
			var rect_values: Array = rects[index]
			var frame_texture := AtlasTexture.new()
			frame_texture.atlas = page_texture
			frame_texture.region = Rect2(
				float(rect_values[0]),
				float(rect_values[1]),
				float(rect_values[2]),
				float(rect_values[3])
			)
			var duration := 0.12
			if index < durations.size():
				duration = maxf(0.04, float(durations[index]) / 1000.0)
			frames.add_frame(animation_name, frame_texture, duration)

		if not clip_found and rects.size() > 0:
			_clip_size = Vector2(float(meta.get("w", 64)), float(meta.get("h", 64)))
			var anchors: Array = meta.get("anchors", [])
			if anchors.size() > 0:
				_clip_anchor = Vector2(float(anchors[0][0]), float(anchors[0][1]))
			clip_found = true

	if frames.get_animation_names().is_empty():
		push_error("No animations found for creature: " + creature_id)
		return

	sprite.sprite_frames = frames
	sprite.position = Vector2(_clip_size.x * 0.5 - _clip_anchor.x, _clip_size.y * 0.5 - _clip_anchor.y)
	var scale_factor := 0.92
	if is_boss:
		scale_factor = 0.86
	elif _clip_size.x < 56:
		scale_factor = 1.22
	sprite.scale = Vector2.ONE * scale_factor
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_play_state("idle")

func _physics_process(delta: float) -> void:
	if is_dead:
		death_timer -= delta
		if death_timer <= 0.0:
			defeated.emit(gold_reward, xp_reward, global_position)
			queue_free()
		return

	attack_cooldown = maxf(0.0, attack_cooldown - delta)
	attack_timer = maxf(0.0, attack_timer - delta)
	hurt_timer = maxf(0.0, hurt_timer - delta)

	if target == null or not is_instance_valid(target):
		velocity = Vector2.ZERO
		_play_state("idle")
		return

	var to_player: Vector2 = target.global_position - global_position
	var distance := to_player.length()
	_face_direction(to_player)

	var distance_from_home := global_position.distance_to(home_position)
	if distance_from_home > leash_range:
		current_state = "return"

	if hurt_timer > 0.0:
		velocity = Vector2.ZERO
		_play_state("hurt")
		return
	if attack_timer > 0.0:
		velocity = Vector2.ZERO
		_play_state("attack")
		return

	if current_state == "return":
		if distance_from_home <= 22.0:
			current_state = "idle"
			velocity = Vector2.ZERO
			_play_state("idle")
		else:
			var home_direction := (home_position - global_position).normalized()
			velocity = home_direction * move_speed
			move_and_slide()
			_face_direction(home_direction)
			_play_state("walk")
		return

	if distance <= aggro_range:
		if distance > attack_range:
			current_state = "chase"
			velocity = to_player.normalized() * move_speed
			move_and_slide()
			_face_direction(to_player)
			_play_state("walk")
		elif attack_cooldown <= 0.0:
			current_state = "attack"
			velocity = Vector2.ZERO
			attack_timer = 0.42 if is_boss else 0.32
			attack_cooldown = attack_interval
			_play_state("attack")
			if target.has_method("receive_damage"):
				target.receive_damage(contact_damage)
		else:
			velocity = Vector2.ZERO
			current_state = "idle"
			_play_state("idle")
	else:
		if current_state == "chase" or current_state == "attack":
			current_state = "return" if distance_from_home > 105.0 else "patrol"
		if current_state == "idle" or current_state == "patrol":
			_patrol(delta)

func _patrol(delta: float) -> void:
	if patrol_timer <= 0.0 or global_position.distance_to(patrol_target) < 9.0:
		var angle := rng.randf_range(0.0, TAU)
		var radius := rng.randf_range(patrol_radius * 0.25, patrol_radius)
		patrol_target = home_position + Vector2(cos(angle), sin(angle)) * radius
		patrol_timer = rng.randf_range(1.6, 3.0)

	patrol_timer -= delta
	var offset := patrol_target - global_position
	if offset.length() <= 9.0:
		velocity = Vector2.ZERO
		_play_state("idle")
	else:
		velocity = offset.normalized() * move_speed * 0.34
		move_and_slide()
		_face_direction(offset)
		_play_state("walk")

func _face_direction(direction: Vector2) -> void:
	if absf(direction.x) > absf(direction.y):
		current_facing = "side"
		sprite.flip_h = direction.x < 0.0
	else:
		current_facing = "down" if direction.y > 0.0 else "up"
		sprite.flip_h = false

func _play_state(action: String) -> void:
	if sprite.sprite_frames == null:
		return
	var animation_name := current_facing + "_" + action
	if not sprite.sprite_frames.has_animation(animation_name):
		animation_name = "down_" + action
	if not sprite.sprite_frames.has_animation(animation_name):
		animation_name = current_facing + "_idle"
	if not sprite.sprite_frames.has_animation(animation_name):
		animation_name = "down_idle"
	if sprite.sprite_frames.has_animation(animation_name):
		if sprite.animation != animation_name or not sprite.is_playing():
			sprite.play(animation_name)

func take_damage(amount: int) -> void:
	if is_dead:
		return
	health = maxi(0, health - amount)
	if health <= 0:
		is_dead = true
		current_state = "dead"
		death_timer = 0.9
		velocity = Vector2.ZERO
		_play_state("death")
	else:
		hurt_timer = 0.22
		_play_state("hurt")
	queue_redraw()

func _draw() -> void:
	if is_dead:
		return
	var width := 42.0 if not is_boss else 72.0
	var y_offset := -_clip_size.y * 0.78
	draw_rect(Rect2(-width * 0.5, y_offset, width, 5), Color(0.10, 0.12, 0.11, 0.95))
	draw_rect(Rect2(-width * 0.5 + 1, y_offset + 1, (width - 2) * float(health) / float(max_health), 3), Color(0.78, 0.22, 0.16))
