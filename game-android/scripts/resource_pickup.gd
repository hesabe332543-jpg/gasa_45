extends Area2D
class_name AdventurePickup

signal collected(resource_id: String, quantity: int, pickup_position: Vector2)

var resource_id := "gold"
var quantity := 1
var respawn_seconds := 0.0
var visual_root: Node2D
var bob_time := 0.0
var is_taken := false

func configure(id: String, amount: int, respawn_delay: float = 0.0) -> void:
	resource_id = id
	quantity = maxi(1, amount)
	respawn_seconds = maxf(0.0, respawn_delay)

func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	monitoring = true
	monitorable = false
	z_index = 5

	var collision := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 19.0
	collision.shape = circle
	add_child(collision)

	visual_root = Node2D.new()
	visual_root.position = Vector2(0, -4)
	add_child(visual_root)
	_build_visual()
	body_entered.connect(_on_body_entered)

func _process(delta: float) -> void:
	bob_time += delta
	if visual_root != null:
		visual_root.position.y = -4.0 + sin(bob_time * 3.0) * 2.0

func _circle_points(radius: float, count: int = 18) -> PackedVector2Array:
	var points := PackedVector2Array()
	for index in range(count):
		var angle := TAU * float(index) / float(count)
		points.append(Vector2(cos(angle), sin(angle)) * radius)
	return points

func _make_polygon(points: PackedVector2Array, color: Color, target: Node = null) -> Polygon2D:
	var polygon := Polygon2D.new()
	polygon.polygon = points
	polygon.color = color
	if target == null:
		visual_root.add_child(polygon)
	else:
		target.add_child(polygon)
	return polygon

func _build_visual() -> void:
	var icon_path := "res://assets/ui/resource_icons.svg"
	if ResourceLoader.exists(icon_path):
		var icon_texture: Texture2D = load(icon_path)
		var icon_index: int = int({"gold": 0, "wood": 1, "herbs": 2, "ore": 3, "crystals": 4, "chest": 5, "health_potion": 6, "mana_potion": 7}.get(resource_id, -1))
		if icon_index >= 0:
			var atlas := AtlasTexture.new()
			atlas.atlas = icon_texture
			atlas.region = Rect2(icon_index * 48, 0, 48, 48)
			var icon := Sprite2D.new()
			icon.texture = atlas
			icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			icon.scale = Vector2(0.82, 0.82)
			visual_root.add_child(icon)
			var caption := Label.new()
			caption.text = _display_name() + ("×%d" % quantity if resource_id not in ["chest", "health_potion", "mana_potion"] else "")
			caption.position = Vector2(-42, 18)
			caption.size = Vector2(84, 20)
			caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			caption.add_theme_font_size_override("font_size", 10)
			caption.add_theme_color_override("font_color", Color(1.0, 0.96, 0.78))
			caption.add_theme_color_override("font_shadow_color", Color(0.02, 0.03, 0.02, 0.95))
			caption.add_theme_constant_override("shadow_offset_x", 1)
			caption.add_theme_constant_override("shadow_offset_y", 1)
			visual_root.add_child(caption)
			return
	_make_polygon(_circle_points(17.0), Color(0.12, 0.16, 0.12, 0.28))
	match resource_id:
		"gold":
			_make_polygon(_circle_points(10.0), Color(1.0, 0.72, 0.12))
			_make_polygon(PackedVector2Array([Vector2(0, -6), Vector2(4, 0), Vector2(0, 6), Vector2(-4, 0)]), Color(1.0, 0.93, 0.55))
		"wood":
			_make_polygon(PackedVector2Array([Vector2(-13, -6), Vector2(10, -6), Vector2(13, 1), Vector2(-10, 1)]), Color(0.47, 0.27, 0.12))
			_make_polygon(PackedVector2Array([Vector2(-10, 2), Vector2(13, 2), Vector2(10, 8), Vector2(-13, 8)]), Color(0.68, 0.42, 0.19))
		"herbs":
			_make_polygon(PackedVector2Array([Vector2(0, 10), Vector2(1, -8), Vector2(3, -12), Vector2(4, 7)]), Color(0.33, 0.56, 0.25))
			_make_polygon(PackedVector2Array([Vector2(0, 0), Vector2(-13, -10), Vector2(-5, -12), Vector2(3, -2)]), Color(0.38, 0.78, 0.34))
			_make_polygon(PackedVector2Array([Vector2(2, 3), Vector2(7, -12), Vector2(14, -8), Vector2(5, 5)]), Color(0.26, 0.66, 0.31))
		"ore":
			_make_polygon(PackedVector2Array([Vector2(-13, 7), Vector2(-11, -5), Vector2(-3, -12), Vector2(9, -9), Vector2(14, 2), Vector2(8, 10), Vector2(-5, 12)]), Color(0.45, 0.49, 0.51))
			_make_polygon(PackedVector2Array([Vector2(-3, -8), Vector2(7, -6), Vector2(10, -1), Vector2(0, -2)]), Color(0.72, 0.78, 0.79))
		"stone":
			_make_polygon(PackedVector2Array([Vector2(-14, 8), Vector2(-12, -4), Vector2(-5, -13), Vector2(8, -12), Vector2(14, -2), Vector2(11, 9), Vector2(-3, 13)]), Color(0.48, 0.47, 0.43))
			_make_polygon(PackedVector2Array([Vector2(-6, -8), Vector2(3, -10), Vector2(8, -4), Vector2(-1, -2)]), Color(0.72, 0.70, 0.63))
		"crystals":
			_make_polygon(PackedVector2Array([Vector2(0, -15), Vector2(10, -4), Vector2(7, 10), Vector2(0, 14), Vector2(-7, 10), Vector2(-10, -4)]), Color(0.21, 0.76, 0.88))
			_make_polygon(PackedVector2Array([Vector2(0, -12), Vector2(3, -3), Vector2(0, 5), Vector2(-3, -3)]), Color(0.78, 0.97, 1.0))
		"chest":
			_make_polygon(PackedVector2Array([Vector2(-14, -3), Vector2(14, -3), Vector2(13, 10), Vector2(-13, 10)]), Color(0.39, 0.20, 0.09))
			_make_polygon(PackedVector2Array([Vector2(-14, -7), Vector2(-8, -13), Vector2(8, -13), Vector2(14, -7), Vector2(14, 0), Vector2(-14, 0)]), Color(0.68, 0.39, 0.13))
			_make_polygon(PackedVector2Array([Vector2(-2, -5), Vector2(2, -5), Vector2(2, 5), Vector2(-2, 5)]), Color(1.0, 0.82, 0.28))
		_:
			_make_polygon(_circle_points(9.0), Color(0.8, 0.8, 0.8))

	var caption := Label.new()
	caption.text = _display_name() + ("×%d" % quantity if resource_id != "chest" else "")
	caption.position = Vector2(-42, 13)
	caption.size = Vector2(84, 20)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.add_theme_font_size_override("font_size", 10)
	caption.add_theme_color_override("font_color", Color(1.0, 0.96, 0.78))
	caption.add_theme_color_override("font_shadow_color", Color(0.02, 0.03, 0.02, 0.95))
	caption.add_theme_constant_override("shadow_offset_x", 1)
	caption.add_theme_constant_override("shadow_offset_y", 1)
	visual_root.add_child(caption)

func _display_name() -> String:
	match resource_id:
		"gold": return "ذهب"
		"wood": return "خشب"
		"herbs": return "عشب"
		"ore": return "خام حديد"
		"stone": return "حجر"
		"crystals": return "بلور"
		"chest": return "صندوق"
		"health_potion": return "صحة"
		"mana_potion": return "مانا"
	return "غنيمة"

func _on_body_entered(body: Node2D) -> void:
	if is_taken or not (body is AdventurePlayer):
		return
	is_taken = true
	collected.emit(resource_id, quantity, global_position)
	set_deferred("monitoring", false)
	if respawn_seconds > 0.0:
		visible = false
		await get_tree().create_timer(respawn_seconds).timeout
		if not is_inside_tree():
			return
		is_taken = false
		visible = true
		monitoring = true
	else:
		queue_free()
