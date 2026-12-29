extends Node2D

const PROJECTILE_SCRIPT = preload("res://scripts/village_defense_projectile.gd")

var tower_id := "arrow_tower"
var tower_level := 1
var tower_range := 600.0
var attack_damage := 18
var attack_interval := 1.3
var attack_cooldown := 0.35
var projectile_kind := "arrow"
var splash_radius := 0.0
var tower_texture: Texture2D

func configure(id: String, level: int) -> void:
	tower_id = id
	tower_level = clampi(level, 1, 3)
	if tower_id == "mage_tower":
		projectile_kind = "magic"
		tower_range = 625.0 + float(tower_level - 1) * 35.0
		attack_damage = 20 + tower_level * 11
		attack_interval = 1.95 - float(tower_level - 1) * 0.16
		splash_radius = 62.0 + float(tower_level - 1) * 10.0
	else:
		projectile_kind = "arrow"
		tower_range = 585.0 + float(tower_level - 1) * 40.0
		attack_damage = 14 + tower_level * 8
		attack_interval = 1.35 - float(tower_level - 1) * 0.13
		splash_radius = 0.0
	attack_cooldown = 0.35
	queue_redraw()

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var asset_name := "belltower_night.png" if tower_id == "mage_tower" else "belltower.png"
	var asset_path := "res://assets/world-packs/pixel-village-cc0/buildings/" + asset_name
	if ResourceLoader.exists(asset_path):
		tower_texture = load(asset_path) as Texture2D
	queue_redraw()

func _process(delta: float) -> void:
	attack_cooldown = maxf(0.0, attack_cooldown - delta)
	if attack_cooldown > 0.0:
		return
	var target := _nearest_hostile()
	if target == null:
		return
	var projectile: Node2D = PROJECTILE_SCRIPT.new()
	projectile.call("configure", target, attack_damage, projectile_kind, splash_radius)
	get_parent().add_child(projectile)
	projectile.global_position = global_position + Vector2(0, -48)
	attack_cooldown = attack_interval

func _nearest_hostile() -> Node2D:
	var nearest: Node2D = null
	var nearest_distance := tower_range
	for candidate in get_tree().get_nodes_in_group("hostile"):
		if not is_instance_valid(candidate) or bool(candidate.get("is_dead")):
			continue
		if not candidate.has_method("take_damage") or not candidate is Node2D:
			continue
		var distance := global_position.distance_to(candidate.global_position)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest = candidate as Node2D
	return nearest

func _draw() -> void:
	var body_color := Color(0.42, 0.47, 0.48) if tower_id == "mage_tower" else Color(0.55, 0.39, 0.22)
	var trim_color := Color(0.70, 0.64, 0.95) if tower_id == "mage_tower" else Color(0.94, 0.76, 0.40)
	if tower_texture != null:
		draw_texture_rect(tower_texture, Rect2(Vector2(-41, -104), Vector2(82, 112)), false)
	else:
		draw_rect(Rect2(-31, -54, 62, 72), body_color, true)
		draw_colored_polygon(PackedVector2Array([Vector2(-38, -52), Vector2(0, -92), Vector2(38, -52)]), body_color.darkened(0.16))
		draw_rect(Rect2(-31, -54, 62, 72), trim_color, false, 3.0)
	if tower_id == "mage_tower":
		draw_circle(Vector2(0, -88), 9.0, Color(0.45, 0.68, 1.0, 0.94))
		draw_arc(Vector2(0, -88), 15.0 + float(tower_level) * 2.0, 0.0, TAU, 24, trim_color, 2.5, true)
	else:
		draw_line(Vector2(-17, -82), Vector2(17, -82), trim_color, 3.0)
		draw_colored_polygon(PackedVector2Array([Vector2(0, -90), Vector2(13, -82), Vector2(0, -74)]), Color(0.80, 0.20, 0.16))
	if tower_level >= 2:
		draw_circle(Vector2(0, -26), 4.0, trim_color)
	if tower_level >= 3:
		draw_line(Vector2(0, -112), Vector2(0, -130), trim_color, 3.0)
		draw_colored_polygon(PackedVector2Array([Vector2(1, -129), Vector2(18, -124), Vector2(1, -118)]), Color(0.72, 0.20, 0.19) if tower_id == "arrow_tower" else trim_color)
