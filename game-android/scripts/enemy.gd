extends CharacterBody2D
class_name AdventureEnemy

signal defeated(gold_reward: int, xp_reward: int)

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
var attack_timer := 0.0
var hurt_timer := 0.0
var death_timer := 0.0
var is_boss := false
var is_dead := false
var current_state := "idle"
var current_facing := "down"
var _clip_anchor := Vector2(32, 58)
var _clip_size := Vector2(64, 64)

func configure(id: String, pack: String, player_target: Node2D, level: int = 1, boss: bool = false) -> void:
	creature_id = id
	pack_id = pack
	target = player_target
	is_boss = boss
	max_health = (220 if boss else 30) + level * (45 if boss else 8)
	health = max_health
	move_speed = (36.0 if boss else 52.0) + level * (1.8 if boss else 2.4)
	contact_damage = (22 if boss else 7) + level * (3 if boss else 2)
	gold_reward = 90 if boss else 5 + level * 2
	xp_reward = 180 if boss else 12 + level * 4
	attack_range = 58.0 if boss else 42.0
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
			defeated.emit(gold_reward, xp_reward)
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
	if absf(to_player.x) > absf(to_player.y):
		current_facing = "side"
		sprite.flip_h = to_player.x < 0.0
	else:
		current_facing = "down" if to_player.y > 0.0 else "up"
		sprite.flip_h = false

	if hurt_timer > 0.0:
		velocity = Vector2.ZERO
		_play_state("hurt")
	elif attack_timer > 0.0:
		velocity = Vector2.ZERO
		_play_state("attack")
	elif distance > attack_range:
		var direction := to_player.normalized()
		velocity = direction * move_speed
		move_and_slide()
		_play_state("walk")
	elif attack_cooldown <= 0.0:
		velocity = Vector2.ZERO
		attack_timer = 0.42 if is_boss else 0.32
		attack_cooldown = 1.25 if is_boss else 1.05
		_play_state("attack")
		if target.has_method("receive_damage"):
			target.receive_damage(contact_damage)
	else:
		velocity = Vector2.ZERO
		_play_state("idle")

	queue_redraw()

func _play_state(action: String) -> void:
	if sprite.sprite_frames == null:
		return
	var animation_name := current_facing + "_" + action
	if not sprite.sprite_frames.has_animation(animation_name):
		if action == "walk":
			animation_name = current_facing + "_idle"
		elif action == "attack":
			animation_name = current_facing + "_attack"
		elif action == "hurt":
			animation_name = current_facing + "_hurt"
		else:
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
