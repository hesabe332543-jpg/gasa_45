extends CharacterBody2D
class_name AdventureEnemy

signal defeated(gold_reward: int, xp_reward: int, death_position: Vector2)

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

var creature_id := "goblin"
var pack_id := "voxel-dungeon"
var target: Node2D
var attack_target: Node2D
var is_village_raider := false
var max_health := 42
var health := 42
var move_speed := 54.0
var contact_damage := 8
var gold_reward := 12
var xp_reward := 24
var attack_range := 44.0
var attack_cooldown := 0.0
var attack_interval := 1.5
var attack_timer := 0.0
var attack_windup_timer := 0.0
var hurt_timer := 0.0
var death_timer := 0.0
var aggro_range := 220.0
var leash_range := 390.0
var patrol_radius := 62.0
var patrol_timer := 0.0
var home_position := Vector2.ZERO
var patrol_target := Vector2.ZERO
var is_boss := false
var is_dead := false
var is_enraged := false
var boss_phase := 1
var boss_attack_count := 0
var attack_sequence_count := 0
var special_attack_kind := ""
var special_attack_origin := Vector2.ZERO
var special_attack_position := Vector2.ZERO
var special_attack_radius := 0.0
var special_attack_damage := 0
var is_stationary := false
var is_ranged := false
var pending_attack := false
var current_state := "idle"
var current_facing := "down"
var active_attack_action := "attack"
var attack_animation_duration := 0.82
var quick_attack_duration := 0.48
var attack_hit_delay := 0.36
var quick_attack_hit_delay := 0.22
var hurt_animation_duration := 0.30
var death_animation_duration := 0.90
var _clip_anchor := Vector2(32, 58)
var _clip_size := Vector2(64, 64)
var _animation_durations: Dictionary = {}
var rng := RandomNumberGenerator.new()

func configure(id: String, pack: String, player_target: Node2D, level: int = 1, boss: bool = false) -> void:
	creature_id = id
	pack_id = pack
	target = player_target
	is_boss = boss
	is_enraged = false
	boss_phase = 1
	boss_attack_count = 0
	attack_sequence_count = 0
	attack_target = null
	special_attack_kind = ""
	special_attack_origin = global_position
	home_position = global_position
	patrol_target = home_position
	rng.randomize()

	max_health = 38 + level * 8
	move_speed = 54.0 + level * 1.5
	contact_damage = 8 + level
	attack_range = 44.0
	aggro_range = 220.0
	attack_interval = 1.5
	is_stationary = false
	is_ranged = false

	match creature_id:
		"moss_slime", "slime_green":
			max_health = 26 + level * 8
			move_speed = 42.0 + level * 1.5
			contact_damage = 7 + level
			attack_range = 42.0
			aggro_range = 175.0
			attack_interval = 1.65
		"slime_blue":
			max_health = 48 + level * 10
			move_speed = 38.0 + level
			contact_damage = 10 + level
			attack_range = 46.0
			aggro_range = 215.0
			attack_interval = 1.75
		"canopy_spider":
			max_health = 30 + level * 8
			move_speed = 64.0 + level * 1.6
			contact_damage = 7 + level
			attack_range = 158.0
			aggro_range = 245.0
			attack_interval = 1.85
			is_ranged = true
		"oak_treant":
			max_health = 64 + level * 12
			move_speed = 31.0 + level
			contact_damage = 10 + level * 2
			attack_range = 54.0
			aggro_range = 185.0
			attack_interval = 2.05
		"grove_stag":
			max_health = 42 + level * 9
			move_speed = 84.0 + level * 1.5
			contact_damage = 9 + level
			attack_range = 112.0
			aggro_range = 255.0
			attack_interval = 1.55
		"goblin":
			max_health = 36 + level * 8
			move_speed = 54.0 + level * 2.0
			contact_damage = 8 + level
			attack_range = 44.0
			aggro_range = 210.0
			attack_interval = 1.45
		"ghost":
			max_health = 38 + level * 8
			move_speed = 70.0 + level * 1.5
			contact_damage = 9 + level
			attack_range = 46.0
			aggro_range = 245.0
			attack_interval = 1.55
		"skeleton":
			max_health = 44 + level * 9
			move_speed = 42.0 + level * 1.5
			contact_damage = 8 + level
			attack_range = 172.0
			aggro_range = 255.0
			attack_interval = 2.05
			is_ranged = true
		"mage_frost":
			max_health = 62 + level * 11
			move_speed = 36.0 + level
			contact_damage = 12 + level
			attack_range = 218.0
			aggro_range = 350.0
			attack_interval = 2.15
			is_ranged = true
		"scorpion_red":
			max_health = 58 + level * 10
			move_speed = 70.0 + level * 1.5
			contact_damage = 11 + level
			attack_range = 48.0
			aggro_range = 265.0
			attack_interval = 1.28
		"mushroom_blue":
			max_health = 50 + level * 9
			move_speed = 36.0 + level
			contact_damage = 10 + level
			attack_range = 46.0
			aggro_range = 220.0
			attack_interval = 1.7
		"hobgoblin":
			max_health = 68 + level * 11
			move_speed = 58.0 + level * 1.4
			contact_damage = 12 + level
			attack_range = 48.0
			aggro_range = 255.0
			attack_interval = 1.48
		"mimic_gold":
			max_health = 86 + level * 13
			move_speed = 28.0 + level
			contact_damage = 14 + level
			attack_range = 58.0
			aggro_range = 230.0
			attack_interval = 1.9
		"golem":
			max_health = 84 + level * 14
			move_speed = 32.0 + level
			contact_damage = 13 + level
			attack_range = 62.0
			aggro_range = 275.0
			attack_interval = 2.30
		"ruin_golem":
			max_health = 210 + level * 18
			move_speed = 29.0 + level
			contact_damage = 16 + level
			attack_range = 70.0
			aggro_range = 320.0
			attack_interval = 2.45
		"grove_watcher":
			max_health = 58 + level * 10
			move_speed = 0.0
			contact_damage = 11 + level
			attack_range = 170.0
			aggro_range = 255.0
			attack_interval = 1.85
			is_stationary = true
			is_ranged = true
		"bat":
			max_health = 28 + level * 7
			move_speed = 86.0 + level * 2.0
			contact_damage = 6 + level
			attack_range = 39.0
			aggro_range = 265.0
			attack_interval = 1.05
		"orc":
			max_health = 50 + level * 10
			move_speed = 50.0 + level
			contact_damage = 11 + level
			attack_range = 49.0
			aggro_range = 230.0
			attack_interval = 1.55
		"knight":
			max_health = 64 + level * 12
			move_speed = 43.0 + level
			contact_damage = 13 + level
			attack_range = 52.0
			aggro_range = 240.0
			attack_interval = 1.80
		"dark_knight":
			max_health = 102 + level * 14
			move_speed = 40.0 + level
			contact_damage = 16 + level
			attack_range = 58.0
			aggro_range = 275.0
			attack_interval = 1.95
		"orc_chieftain":
			max_health = 210 + level * 18
			move_speed = 43.0 + level
			contact_damage = 17 + level
			attack_range = 64.0
			aggro_range = 330.0
			attack_interval = 2.10
		"golem_magma":
			max_health = 235 + level * 20
			move_speed = 29.0 + level
			contact_damage = 18 + level
			attack_range = 72.0
			aggro_range = 350.0
			attack_interval = 2.55
		_:
			max_health = 38 + level * 8

	if boss:
		max_health = maxi(max_health, 230 + level * 16)
		gold_reward = 110 + level * 25
		xp_reward = 180 + level * 35
		leash_range = 540.0
		aggro_range = maxf(aggro_range, 300.0)
		attack_interval = maxf(attack_interval, 1.95)
	else:
		gold_reward = 8 + level * 4
		xp_reward = 18 + level * 6
		leash_range = 390.0

	health = max_health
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
	_animation_durations.clear()

	for clip_key in parsed.get("animations", {}).keys():
		var meta: Dictionary = parsed.animations[clip_key]
		# Compare the atlas asset identifier exactly. Prefix matching would mix
		# "orc" with "orc_chieftain", and "golem" with "golem_magma".
		if String(meta.get("asset", "")) != creature_id:
			continue
		var facing: String = String(meta.get("facing", "down"))
		var action: String = String(meta.get("animation", "idle"))
		if action in ["fly", "hop"]:
			action = "walk"
		elif action in ["slam", "roar", "cast"]:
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
		var clip_duration := 0.0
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
			clip_duration += duration
			frames.add_frame(animation_name, frame_texture, duration)

		if facing == "down":
			_animation_durations[action] = float(_animation_durations.get(action, 0.0)) + clip_duration
			if action in ["attack", "attack_quick"]:
				var hit_frame := int(meta.get("hitFrame", -1))
				if hit_frame >= 0:
					var hit_delay := 0.0
					for frame_index in range(mini(hit_frame, durations.size())):
						hit_delay += float(durations[frame_index]) / 1000.0
					var hit_key := "hit_delay_quick" if action == "attack_quick" else "hit_delay"
					_animation_durations[hit_key] = hit_delay

		if not clip_found and rects.size() > 0:
			_clip_size = Vector2(float(meta.get("w", 64)), float(meta.get("h", 64)))
			var anchors: Array = meta.get("anchors", [])
			if anchors.size() > 0:
				_clip_anchor = Vector2(float(anchors[0][0]), float(anchors[0][1]))
			clip_found = true

	if frames.get_animation_names().is_empty():
		push_error("No animations found for creature: " + creature_id)
		return

	attack_animation_duration = maxf(0.42, float(_animation_durations.get("attack", 0.82)))
	quick_attack_duration = maxf(0.30, float(_animation_durations.get("attack_quick", 0.48)))
	attack_hit_delay = maxf(0.14, float(_animation_durations.get("hit_delay", attack_animation_duration * 0.42)))
	quick_attack_hit_delay = maxf(0.12, float(_animation_durations.get("hit_delay_quick", quick_attack_duration * 0.42)))
	hurt_animation_duration = maxf(0.18, float(_animation_durations.get("hurt", 0.30)))
	death_animation_duration = maxf(0.60, float(_animation_durations.get("death", 0.90)))

	sprite.sprite_frames = frames
	sprite.position = Vector2(_clip_size.x * 0.5 - _clip_anchor.x, _clip_size.y * 0.5 - _clip_anchor.y)
	var scale_factor := 0.92
	if is_boss:
		scale_factor = 0.86
	elif _clip_size.x < 56:
		scale_factor = 1.22
	sprite.scale = Vector2.ONE * scale_factor
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	active_attack_action = "attack"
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

	_retarget_ally()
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

	if pending_attack:
		attack_windup_timer -= delta
		if attack_windup_timer <= 0.0:
			pending_attack = false
			_resolve_attack()

	if hurt_timer > 0.0:
		velocity = Vector2.ZERO
		_play_state("hurt")
		return
	if attack_timer > 0.0:
		velocity = Vector2.ZERO
		_play_state("attack")
		return
	active_attack_action = "attack"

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
		if is_ranged and not is_stationary and distance < attack_range * 0.58:
			current_state = "reposition"
			velocity = -to_player.normalized() * move_speed * 0.78
			move_and_slide()
			_face_direction(-to_player)
			_play_state("walk")
		elif distance > attack_range:
			if is_stationary:
				velocity = Vector2.ZERO
				current_state = "idle"
				_play_state("idle")
			else:
				current_state = "chase"
				var chase_direction := to_player.normalized()
				if creature_id == "goblin" and distance < aggro_range * 0.72:
					var flank_side := Vector2(-chase_direction.y, chase_direction.x)
					var flank_sign := 1.0 if get_instance_id() % 2 == 0 else -1.0
					var flank_point := target.global_position + flank_side * flank_sign * 44.0
					chase_direction = (flank_point - global_position).normalized()
				velocity = chase_direction * move_speed
				move_and_slide()
				_face_direction(chase_direction)
				_play_state("walk")
		elif attack_cooldown <= 0.0:
			_begin_attack()
		else:
			velocity = Vector2.ZERO
			current_state = "idle"
			_play_state("idle")
	else:
		if current_state == "chase" or current_state == "attack":
			current_state = "return" if distance_from_home > 105.0 else "patrol"
		if is_stationary:
			velocity = Vector2.ZERO
			_play_state("idle")
		elif current_state == "idle" or current_state == "patrol":
			_patrol(delta)

func _begin_attack() -> void:
	current_state = "attack"
	velocity = Vector2.ZERO
	queue_redraw()
	attack_target = target
	attack_sequence_count += 1
	active_attack_action = "attack"
	special_attack_kind = ""
	if creature_id == "knight" and sprite.sprite_frames != null:
		var quick_name := current_facing + "_attack_quick"
		if sprite.sprite_frames.has_animation(quick_name) and rng.randf() < 0.28:
			active_attack_action = "attack_quick"

	var duration := quick_attack_duration if active_attack_action == "attack_quick" else attack_animation_duration
	attack_timer = duration
	var frame_hit_delay := quick_attack_hit_delay if active_attack_action == "attack_quick" else attack_hit_delay
	attack_windup_timer = clampf(frame_hit_delay, 0.14, maxf(0.20, duration - 0.08))
	special_attack_origin = global_position

	# Distinct creature tactics: slimes splash, spiders and skeletons fire from range,
	# stags charge through a marked lane, and treants strike the ground with roots.
	if creature_id in ["moss_slime", "slime_green", "slime_blue"] and attack_sequence_count % 3 == 0:
		special_attack_kind = "slime_splash"
		special_attack_position = attack_target.global_position
		special_attack_radius = 62.0
		special_attack_damage = contact_damage + 3
		attack_timer = maxf(attack_timer, 1.05)
		attack_windup_timer = maxf(attack_windup_timer, 0.52)
	elif creature_id == "oak_treant" and attack_sequence_count % 2 == 0:
		special_attack_kind = "root_burst"
		special_attack_position = attack_target.global_position
		special_attack_radius = 86.0
		special_attack_damage = contact_damage + 5
		attack_timer = maxf(attack_timer, 1.15)
		attack_windup_timer = maxf(attack_windup_timer, 0.62)
	elif creature_id == "grove_stag" and attack_sequence_count % 2 == 0:
		special_attack_kind = "stag_charge"
		special_attack_position = attack_target.global_position
		special_attack_radius = 34.0
		special_attack_damage = contact_damage + 5
		attack_timer = maxf(attack_timer, 1.10)
		attack_windup_timer = maxf(attack_windup_timer, 0.58)
	elif creature_id == "ghost" and attack_sequence_count % 2 == 0:
		special_attack_kind = "ghost_blink"
		special_attack_position = attack_target.global_position
		special_attack_radius = 48.0
		special_attack_damage = contact_damage + 7
		attack_timer = maxf(attack_timer, 1.18)
		attack_windup_timer = maxf(attack_windup_timer, 0.64)
	elif creature_id == "bat" and attack_sequence_count % 2 == 0:
		special_attack_kind = "bat_dive"
		special_attack_position = attack_target.global_position
		special_attack_radius = 42.0
		special_attack_damage = contact_damage + 4
		attack_timer = maxf(attack_timer, 1.02)
		attack_windup_timer = maxf(attack_windup_timer, 0.48)
	elif creature_id == "orc" and attack_sequence_count % 3 == 0:
		special_attack_kind = "orc_sweep"
		special_attack_position = attack_target.global_position
		special_attack_radius = 62.0
		special_attack_damage = contact_damage + 6
		attack_timer = maxf(attack_timer, 1.20)
		attack_windup_timer = maxf(attack_windup_timer, 0.70)
	elif creature_id == "mage_frost" and attack_sequence_count % 2 == 0:
		special_attack_kind = "frost_burst"
		special_attack_position = attack_target.global_position
		special_attack_radius = 88.0
		special_attack_damage = contact_damage + 5
		attack_timer = maxf(attack_timer, 1.18)
		attack_windup_timer = maxf(attack_windup_timer, 0.72)

	if is_boss:
		boss_attack_count += 1
		var special_interval := 3 if boss_phase == 1 else 2
		if boss_attack_count % special_interval == 0:
			special_attack_position = attack_target.global_position
			match creature_id:
				"ruin_golem", "golem":
					special_attack_kind = "stone_slam"
					special_attack_radius = 98.0 + float(boss_phase - 1) * 18.0
					special_attack_damage = contact_damage + 5 + (boss_phase - 1) * 5
				"golem_magma":
					special_attack_kind = "magma_burst"
					special_attack_radius = 116.0 + float(boss_phase - 1) * 20.0
					special_attack_damage = contact_damage + 7 + (boss_phase - 1) * 5
				"orc_chieftain":
					special_attack_kind = "chieftain_cleave"
					special_attack_radius = 78.0 + float(boss_phase - 1) * 14.0
					special_attack_damage = contact_damage + 4 + (boss_phase - 1) * 5
				"mage_frost", "dark_knight":
					special_attack_kind = "frost_burst"
					special_attack_radius = 112.0 + float(boss_phase - 1) * 16.0
					special_attack_damage = contact_damage + 8 + (boss_phase - 1) * 6
			if special_attack_kind != "":
				attack_timer = maxf(attack_timer, 1.24)
				attack_windup_timer = maxf(attack_windup_timer, 0.72 if boss_phase < 3 else 0.66)

	attack_cooldown = maxf(attack_interval, attack_timer + 0.20)
	pending_attack = true
	_play_state("attack")

func _resolve_attack() -> void:
	queue_redraw()
	var victim := attack_target
	if victim == null or not is_instance_valid(victim) or not victim.has_method("receive_damage"):
		special_attack_kind = ""
		return
	if special_attack_kind != "":
		if special_attack_kind == "ghost_blink":
			var blink_direction := (special_attack_position - global_position).normalized()
			if blink_direction.length_squared() > 0.001:
				global_position = special_attack_position + blink_direction * 30.0
		for ally in get_tree().get_nodes_in_group("allied_units"):
			if not is_instance_valid(ally) or not ally.has_method("receive_damage") or bool(ally.get("is_dead")):
				continue
			var distance := 0.0
			if special_attack_kind in ["stag_charge", "bat_dive"]:
				distance = _distance_to_segment(ally.global_position, special_attack_origin, special_attack_position)
			else:
				distance = ally.global_position.distance_to(special_attack_position)
			if distance <= special_attack_radius:
				ally.receive_damage(special_attack_damage)
		_spawn_boss_impact()
		special_attack_kind = ""
		queue_redraw()
		return
	if is_ranged:
		_launch_creature_bolt(victim)
		return
	var distance := global_position.distance_to(victim.global_position)
	if distance <= attack_range + 16.0:
		victim.receive_damage(contact_damage)

func _spawn_boss_impact() -> void:
	if get_parent() == null:
		return
	var burst := Node2D.new()
	burst.name = "BossImpact"
	burst.z_index = 9
	get_parent().add_child(burst)
	burst.global_position = special_attack_position
	var points := PackedVector2Array()
	for index in range(40):
		var angle := TAU * float(index) / 40.0
		points.append(Vector2(cos(angle), sin(angle)) * special_attack_radius)
	var disc := Polygon2D.new()
	disc.polygon = points
	disc.color = Color(0.34, 0.78, 1.0, 0.30) if special_attack_kind == "frost_burst" else (Color(1.0, 0.23, 0.08, 0.30) if special_attack_kind == "magma_burst" else (Color(0.34, 0.82, 0.34, 0.27) if special_attack_kind == "root_burst" else (Color(0.60, 0.48, 1.0, 0.28) if special_attack_kind == "ghost_blink" else (Color(0.68, 0.78, 1.0, 0.28) if special_attack_kind == "bat_dive" else (Color(0.88, 0.54, 0.24, 0.30) if special_attack_kind == "orc_sweep" else (Color(0.52, 0.82, 0.94, 0.27) if special_attack_kind == "slime_splash" else Color(0.92, 0.67, 0.29, 0.26)))))))
	burst.add_child(disc)
	var tween := burst.create_tween()
	burst.scale = Vector2.ONE * 0.72
	tween.tween_property(burst, "scale", Vector2.ONE * 1.18, 0.42)
	tween.parallel().tween_property(disc, "modulate:a", 0.0, 0.42)
	tween.finished.connect(burst.queue_free)

func _launch_creature_bolt(victim: Node2D) -> void:
	if get_parent() == null:
		return
	var destination := victim.global_position + Vector2(0, -18)
	var bolt := Node2D.new()
	bolt.name = "FrostBolt" if creature_id == "mage_frost" else ("WebBolt" if creature_id == "canopy_spider" else ("BoneBolt" if creature_id == "skeleton" else "LeafBolt"))
	bolt.z_index = 8
	get_parent().add_child(bolt)
	bolt.global_position = global_position + Vector2(0, -_clip_size.y * 0.35)

	var projectile := Polygon2D.new()
	if creature_id == "skeleton":
		projectile.polygon = PackedVector2Array([Vector2(-9, -2), Vector2(9, 0), Vector2(-9, 2), Vector2(-5, 0)])
		projectile.color = Color(0.88, 0.86, 0.73)
	elif creature_id == "mage_frost":
		projectile.polygon = PackedVector2Array([Vector2(0, -10), Vector2(7, -4), Vector2(10, 0), Vector2(7, 4), Vector2(0, 10), Vector2(-7, 4), Vector2(-10, 0), Vector2(-7, -4)])
		projectile.color = Color(0.45, 0.84, 1.0, 1.0)
	elif creature_id == "canopy_spider":
		projectile.polygon = PackedVector2Array([Vector2(0, -9), Vector2(4, -3), Vector2(9, 0), Vector2(4, 3), Vector2(0, 9), Vector2(-4, 3), Vector2(-9, 0), Vector2(-4, -3)])
		projectile.color = Color(0.66, 0.82, 0.94)
	else:
		projectile.polygon = PackedVector2Array([Vector2(0, -8), Vector2(5, -1), Vector2(0, 8), Vector2(-5, 1)])
		projectile.color = Color(0.53, 0.91, 0.34)
	bolt.add_child(projectile)

	if creature_id == "canopy_spider":
		var web_line := Line2D.new()
		web_line.points = PackedVector2Array([Vector2(-7, -7), Vector2(7, 7), Vector2(-7, 7), Vector2(7, -7)])
		web_line.width = 1.3
		web_line.default_color = Color(0.88, 0.95, 1.0, 0.9)
		bolt.add_child(web_line)

	var tween := bolt.create_tween()
	tween.tween_property(bolt, "global_position", destination, 0.48 if creature_id == "skeleton" else 0.42)
	tween.finished.connect(func() -> void:
		if is_instance_valid(victim) and victim.global_position.distance_to(destination) <= 42.0 and victim.has_method("receive_damage"):
			victim.receive_damage(contact_damage)
		if is_instance_valid(bolt):
			bolt.queue_free()
	)

func _retarget_ally() -> void:
	if is_village_raider:
		var nearest_defense: Node2D = null
		var nearest_defense_distance := INF
		for defense in get_tree().get_nodes_in_group("village_defense_targets"):
			if not is_instance_valid(defense) or not defense is Node2D:
				continue
			if bool(defense.get("is_dead")) or not defense.has_method("receive_damage"):
				continue
			var defense_distance := global_position.distance_to(defense.global_position)
			if defense_distance < nearest_defense_distance:
				nearest_defense_distance = defense_distance
				nearest_defense = defense as Node2D
		if nearest_defense != null:
			target = nearest_defense
			return

	var best_candidate: Node2D = null
	var best_score := INF
	var current_distance := INF
	if target != null and is_instance_valid(target):
		current_distance = global_position.distance_to(target.global_position)

	for ally in get_tree().get_nodes_in_group("allied_units"):
		if not is_instance_valid(ally) or not ally is Node2D:
			continue
		if bool(ally.get("is_dead")) or not ally.has_method("receive_damage"):
			continue
		var distance := global_position.distance_to(ally.global_position)
		var score := distance
		if ally.is_in_group("companions"):
			if creature_id in ["goblin", "wolf", "bat", "canopy_spider"]:
				score -= 12.0
			else:
				score += 24.0
		if score < best_score:
			best_score = score
			best_candidate = ally as Node2D

	if best_candidate == null:
		return
	var current_target_dead := target != null and is_instance_valid(target) and bool(target.get("is_dead"))
	if target == null or not is_instance_valid(target) or current_target_dead or current_distance > aggro_range + 60.0:
		target = best_candidate
	elif best_candidate != target and best_score + 28.0 < current_distance:
		target = best_candidate
func _distance_to_segment(point: Vector2, segment_start: Vector2, segment_end: Vector2) -> float:
	var segment := segment_end - segment_start
	var length_squared := segment.length_squared()
	if length_squared <= 0.001:
		return point.distance_to(segment_start)
	var weight := clampf((point - segment_start).dot(segment) / length_squared, 0.0, 1.0)
	return point.distance_to(segment_start + segment * weight)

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
	var resolved_action := action
	if action == "attack":
		resolved_action = active_attack_action
	var animation_name := current_facing + "_" + resolved_action
	if not sprite.sprite_frames.has_animation(animation_name):
		if action == "walk" and sprite.sprite_frames.has_animation(current_facing + "_idle"):
			animation_name = current_facing + "_idle"
		elif action == "idle" and sprite.sprite_frames.has_animation(current_facing + "_walk"):
			animation_name = current_facing + "_walk"
		elif action == "attack" and sprite.sprite_frames.has_animation(current_facing + "_attack"):
			animation_name = current_facing + "_attack"
		elif sprite.sprite_frames.has_animation("down_" + resolved_action):
			animation_name = "down_" + resolved_action
		elif sprite.sprite_frames.has_animation("down_idle"):
			animation_name = "down_idle"
		else:
			return
	if sprite.animation != animation_name or not sprite.is_playing():
		sprite.play(animation_name)

func take_damage(amount: int) -> void:
	if is_dead:
		return
	_spawn_damage_number(amount)
	health = maxi(0, health - amount)
	if is_boss and health > 0:
		var health_ratio := float(health) / float(max_health)
		var next_phase := 1
		if health_ratio <= 0.33:
			next_phase = 3
		elif health_ratio <= 0.66:
			next_phase = 2
		if next_phase > boss_phase:
			var phase_steps := next_phase - boss_phase
			boss_phase = next_phase
			is_enraged = true
			for _step in range(phase_steps):
				move_speed *= 1.10
				contact_damage += 3
				attack_interval = maxf(1.35, attack_interval * 0.90)
			if sprite.sprite_frames != null:
				sprite.modulate = Color(1.0, 0.78, 0.60) if boss_phase == 2 else Color(1.0, 0.58, 0.48)
			var phase_notice := Label.new()
			phase_notice.text = "المرحلة %d" % boss_phase
			phase_notice.position = Vector2(-34, -_clip_size.y * 0.9)
			phase_notice.size = Vector2(68, 20)
			phase_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			phase_notice.add_theme_font_size_override("font_size", 16)
			phase_notice.add_theme_color_override("font_color", Color(1.0, 0.75, 0.36))
			phase_notice.z_index = 13
			add_child(phase_notice)
			var notice_tween := create_tween()
			notice_tween.tween_property(phase_notice, "position:y", phase_notice.position.y - 22.0, 0.75)
			notice_tween.parallel().tween_property(phase_notice, "modulate:a", 0.0, 0.75)
			notice_tween.finished.connect(phase_notice.queue_free)
			queue_redraw()
	if health <= 0:
		is_dead = true
		pending_attack = false
		current_state = "dead"
		death_timer = death_animation_duration
		velocity = Vector2.ZERO
		_play_state("death")
	else:
		pending_attack = false
		attack_timer = 0.0
		active_attack_action = "attack"
		hurt_timer = hurt_animation_duration
		_play_state("hurt")
	queue_redraw()

func _spawn_damage_number(amount: int) -> void:
	var damage_label := Label.new()
	damage_label.text = str(amount)
	damage_label.position = Vector2(-20, -_clip_size.y * 0.78)
	damage_label.size = Vector2(40, 24)
	damage_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	damage_label.add_theme_font_size_override("font_size", 19 if is_boss else 16)
	damage_label.add_theme_color_override("font_color", Color(1.0, 0.82, 0.35) if is_boss else Color(1.0, 0.96, 0.78))
	damage_label.add_theme_color_override("font_outline_color", Color(0.12, 0.06, 0.03, 0.95))
	damage_label.add_theme_constant_override("outline_size", 3)
	damage_label.z_index = 12
	add_child(damage_label)
	var tween := create_tween()
	tween.tween_property(damage_label, "position", damage_label.position + Vector2(0, -30), 0.62).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(damage_label, "modulate:a", 0.0, 0.62)
	tween.finished.connect(damage_label.queue_free)

func _draw() -> void:
	if is_dead:
		return
	var width := 42.0 if not is_boss else 72.0
	var y_offset := -_clip_size.y * 0.78
	draw_rect(Rect2(-width * 0.5, y_offset, width, 5), Color(0.10, 0.12, 0.11, 0.95))
	draw_rect(Rect2(-width * 0.5 + 1, y_offset + 1, (width - 2) * float(health) / float(max_health), 3), Color(0.78, 0.22, 0.16))
	if pending_attack and not is_ranged and target != null and is_instance_valid(target):
		var warning_position := target.global_position - global_position
		draw_arc(warning_position, 17.0, 0.0, TAU, 24, Color(1.0, 0.24, 0.16, 0.58), 2.0, true)
	if pending_attack and special_attack_kind != "":
		var special_local := to_local(special_attack_position)
		var warning_color := Color(0.32, 0.76, 1.0, 0.24) if special_attack_kind == "frost_burst" else (Color(1.0, 0.20, 0.08, 0.20) if special_attack_kind == "magma_burst" else (Color(0.34, 0.88, 0.34, 0.20) if special_attack_kind == "root_burst" else (Color(0.60, 0.48, 1.0, 0.20) if special_attack_kind == "ghost_blink" else (Color(0.68, 0.78, 1.0, 0.20) if special_attack_kind == "bat_dive" else Color(1.0, 0.62, 0.18, 0.18)))))
		if special_attack_kind in ["stag_charge", "bat_dive"]:
			var line_color := Color(0.72, 0.62, 1.0, 0.88) if special_attack_kind == "bat_dive" else Color(1.0, 0.83, 0.30, 0.88)
			draw_line(to_local(special_attack_origin), special_local, line_color, 8.0, true)
			draw_arc(special_local, special_attack_radius, 0.0, TAU, 24, Color(1.0, 0.30, 0.12, 0.92), 3.0, true)
		else:
			draw_circle(special_local, special_attack_radius, warning_color)
			draw_arc(special_local, special_attack_radius, 0.0, TAU, 48, Color(1.0, 0.28, 0.12, 0.90), 4.0, true)
	if is_enraged:
		draw_arc(Vector2.ZERO, 34.0, 0.0, TAU, 28, Color(1.0, 0.22, 0.12, 0.60), 2.0, true)
