extends Node2D

var building_id := ""
var building_level := 0
var building_texture: Texture2D
var minecart_texture: Texture2D
var ore_vein_texture: Texture2D
var market_stall_texture: Texture2D
var log_pile_texture: Texture2D
var chopping_block_texture: Texture2D

func configure(id: String, level: int) -> void:
	building_id = id
	building_level = clampi(level, 0, 3)
	queue_redraw()

func _ready() -> void:
	var root := "res://assets/world-packs/pixel-village-cc0/"
	var building_path := ""
	match building_id:
		"house": building_path = root + "buildings/cottage.png"
		"smithy": building_path = root + "buildings/forge_shop.png"
		"guild": building_path = root + "buildings/tavern.png"
		"warehouse": building_path = root + "buildings/storage.png"
		"barracks": building_path = root + "buildings/weapon_shop.png"
	if building_path != "" and ResourceLoader.exists(building_path):
		building_texture = load(building_path) as Texture2D
	minecart_texture = _load_optional_texture(root + "mine/minecart_ore.png")
	ore_vein_texture = _load_optional_texture(root + "mine/ore_vein.png")
	market_stall_texture = _load_optional_texture(root + "market/market_stall.png")
	log_pile_texture = _load_optional_texture(root + "decor/log_pile.png")
	chopping_block_texture = _load_optional_texture(root + "decor/chopping_block.png")
	queue_redraw()

func _load_optional_texture(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null

func _palette() -> Dictionary:
	match building_id:
		"house":
			return {"wall": Color(0.72, 0.57, 0.38), "roof": Color(0.48, 0.22, 0.17), "trim": Color(0.95, 0.78, 0.48), "sign": Color(0.88, 0.62, 0.32)}
		"lumbermill":
			return {"wall": Color(0.58, 0.36, 0.19), "roof": Color(0.32, 0.19, 0.11), "trim": Color(0.91, 0.66, 0.32), "sign": Color(0.78, 0.52, 0.22)}
		"quarry", "stone_mine":
			return {"wall": Color(0.48, 0.52, 0.53), "roof": Color(0.27, 0.32, 0.34), "trim": Color(0.83, 0.86, 0.82), "sign": Color(0.66, 0.72, 0.76)}
		"iron_mine":
			return {"wall": Color(0.34, 0.38, 0.40), "roof": Color(0.18, 0.22, 0.24), "trim": Color(0.95, 0.58, 0.24), "sign": Color(0.86, 0.40, 0.15)}
		"warehouse":
			return {"wall": Color(0.64, 0.49, 0.28), "roof": Color(0.39, 0.25, 0.13), "trim": Color(0.95, 0.80, 0.50), "sign": Color(0.82, 0.60, 0.32)}
		"barracks":
			return {"wall": Color(0.43, 0.43, 0.48), "roof": Color(0.22, 0.24, 0.30), "trim": Color(0.86, 0.84, 0.76), "sign": Color(0.69, 0.25, 0.22)}
		"market":
			return {"wall": Color(0.58, 0.49, 0.30), "roof": Color(0.25, 0.38, 0.26), "trim": Color(0.97, 0.77, 0.42), "sign": Color(0.82, 0.49, 0.23)}
		"walls":
			return {"wall": Color(0.48, 0.52, 0.55), "roof": Color(0.28, 0.32, 0.38), "trim": Color(0.83, 0.86, 0.88), "sign": Color(0.62, 0.72, 0.82)}
		"smithy":
			return {"wall": Color(0.48, 0.29, 0.25), "roof": Color(0.24, 0.16, 0.17), "trim": Color(1.0, 0.58, 0.30), "sign": Color(0.94, 0.40, 0.20)}
		_:
			return {"wall": Color(0.32, 0.39, 0.55), "roof": Color(0.19, 0.22, 0.38), "trim": Color(0.74, 0.82, 1.0), "sign": Color(0.48, 0.62, 0.92)}

func _draw() -> void:
	var palette := _palette()
	var shadow := Color(0.04, 0.06, 0.04, 0.30)
	draw_colored_polygon(PackedVector2Array([Vector2(-56, 17), Vector2(48, 17), Vector2(60, 27), Vector2(-45, 27)]), shadow)
	if building_level == 0:
		draw_rect(Rect2(-39, -8, 78, 24), Color(0.29, 0.24, 0.17), true)
		draw_rect(Rect2(-39, -8, 78, 24), Color(0.68, 0.55, 0.34), false, 2.0)
		for x in [-28.0, 0.0, 28.0]:
			draw_line(Vector2(x, -8), Vector2(x, 16), Color(0.82, 0.66, 0.39), 3.0)
		draw_colored_polygon(PackedVector2Array([Vector2(-17, -35), Vector2(17, -35), Vector2(17, -12), Vector2(-17, -12)]), Color(0.12, 0.17, 0.14, 0.85))
		draw_polyline(PackedVector2Array([Vector2(-17, -35), Vector2(17, -35), Vector2(17, -12), Vector2(-17, -12), Vector2(-17, -35)]), palette.trim, 2.0, true)
		return

	if building_texture != null:
		var texture_size := building_texture.get_size()
		var art_scale := minf(126.0 / texture_size.x, 132.0 / texture_size.y)
		art_scale *= 0.94 + float(building_level - 1) * 0.07
		var art_size := texture_size * art_scale
		draw_texture_rect(building_texture, Rect2(Vector2(-art_size.x * 0.5, 20.0 - art_size.y), art_size), false)
		if building_level >= 2:
			draw_line(Vector2(-art_size.x * 0.46, 13), Vector2(art_size.x * 0.46, 13), Color(0.96, 0.78, 0.39), 2.0)
		if building_level >= 3:
			draw_line(Vector2(0, 20.0 - art_size.y), Vector2(0, 8), Color(0.96, 0.78, 0.39), 2.0)
			draw_colored_polygon(PackedVector2Array([Vector2(0, 20.0 - art_size.y), Vector2(15, 20.0 - art_size.y + 7), Vector2(0, 20.0 - art_size.y + 14)]), Color(0.75, 0.18, 0.17))
		return

	var scale_factor := 1.0 + float(building_level - 1) * 0.10
	var half_width := 42.0 * scale_factor
	var top := -28.0 * scale_factor
	var bottom := 20.0
	var wall: Color = palette["wall"]
	var roof: Color = palette["roof"]
	var trim: Color = palette["trim"]

	# Main building body and raised roof.
	draw_rect(Rect2(-half_width, top, half_width * 2.0, bottom - top), wall, true)
	draw_rect(Rect2(-half_width, top, half_width * 2.0, bottom - top), Color(0.12, 0.12, 0.11), false, 2.0)
	draw_colored_polygon(PackedVector2Array([Vector2(-half_width - 9, top + 2), Vector2(0, top - 31 * scale_factor), Vector2(half_width + 9, top + 2)]), roof)
	draw_polyline(PackedVector2Array([Vector2(-half_width - 9, top + 2), Vector2(0, top - 31 * scale_factor), Vector2(half_width + 9, top + 2)]), trim, 3.0, true)

	# Windows, entrance and timber/stone details.
	for window_x in [-25.0, 25.0]:
		draw_rect(Rect2(window_x - 7, -17, 14, 16), Color(0.12, 0.20, 0.22), true)
		draw_rect(Rect2(window_x - 7, -17, 14, 16), trim, false, 2.0)
	draw_rect(Rect2(-9, -3, 18, 23), Color(0.19, 0.12, 0.09), true)
	draw_rect(Rect2(-9, -3, 18, 23), trim, false, 2.0)
	draw_circle(Vector2(5, 8), 1.8, Color(1.0, 0.84, 0.43))

	if building_level >= 2:
		# A side wing makes the second stage visibly wider.
		draw_rect(Rect2(half_width - 3, -5, 28, 25), wall.darkened(0.10), true)
		draw_rect(Rect2(half_width - 3, -5, 28, 25), Color(0.12, 0.12, 0.11), false, 2.0)
		draw_colored_polygon(PackedVector2Array([Vector2(half_width - 8, -5), Vector2(half_width + 11, -24), Vector2(half_width + 33, -5)]), roof)
		draw_rect(Rect2(half_width + 5, 1, 12, 10), Color(0.12, 0.20, 0.23), true)
		draw_rect(Rect2(half_width + 5, 1, 12, 10), trim, false, 1.5)

	if building_level >= 3:
		# Third stage adds a small upper storey, chimney and banner.
		draw_rect(Rect2(-18, top - 24, 36, 25), wall.lightened(0.08), true)
		draw_rect(Rect2(-18, top - 24, 36, 25), Color(0.12, 0.12, 0.11), false, 2.0)
		draw_colored_polygon(PackedVector2Array([Vector2(-24, top - 23), Vector2(0, top - 42), Vector2(24, top - 23)]), roof)
		draw_rect(Rect2(half_width - 10, top - 42, 9, 25), trim.darkened(0.15), true)
		draw_line(Vector2(-half_width - 8, top - 30), Vector2(-half_width - 8, top - 56), trim, 2.0)
		draw_colored_polygon(PackedVector2Array([Vector2(-half_width - 7, top - 55), Vector2(-half_width + 12, top - 49), Vector2(-half_width - 7, top - 43)]), palette.sign)

	if building_id == "smithy":
		draw_circle(Vector2(half_width - 15, -1), 5.0, Color(1.0, 0.43, 0.13, 0.85) if building_level >= 2 else Color(0.72, 0.31, 0.15, 0.9))
	if building_id == "lumbermill":
		draw_line(Vector2(-half_width - 3, 10), Vector2(half_width + 4, 10), trim, 3.0)
		if log_pile_texture != null:
			draw_texture_rect(log_pile_texture, Rect2(Vector2(half_width - 2, -2), Vector2(34, 25)), false)
		if chopping_block_texture != null:
			draw_texture_rect(chopping_block_texture, Rect2(Vector2(-half_width - 25, -4), Vector2(24, 24)), false)
	if building_id in ["quarry", "stone_mine", "iron_mine"]:
		draw_colored_polygon(PackedVector2Array([Vector2(-half_width + 5, 16), Vector2(-half_width + 15, 5), Vector2(-half_width + 25, 16)]), trim)
		draw_arc(Vector2(0, 5), 20.0, PI, TAU, 24, palette.sign, 4.0, true)
		if ore_vein_texture != null:
			draw_texture_rect(ore_vein_texture, Rect2(Vector2(-half_width + 2, -18), Vector2(27, 27)), false)
		if minecart_texture != null:
			draw_texture_rect(minecart_texture, Rect2(Vector2(half_width - 23, 0), Vector2(42, 27)), false)
		if building_id == "iron_mine":
			draw_circle(Vector2(0, 1), 5.0, Color(1.0, 0.51, 0.18))
	if building_id == "warehouse":
		for crate_x in [-24.0, 0.0, 24.0]:
			draw_rect(Rect2(crate_x - 8, 8, 16, 12), Color(0.38, 0.22, 0.10), true)
			draw_rect(Rect2(crate_x - 8, 8, 16, 12), trim, false, 1.5)
	if building_id == "barracks":
		draw_colored_polygon(PackedVector2Array([Vector2(-12, -15), Vector2(0, -23), Vector2(12, -15), Vector2(9, 2), Vector2(0, 9), Vector2(-9, 2)]), palette.sign)
		draw_line(Vector2(20, -34), Vector2(20, 10), trim, 3.0)
	if building_id == "market":
		for stall_x in [-27.0, 19.0]:
			if market_stall_texture != null:
				draw_texture_rect(market_stall_texture, Rect2(Vector2(stall_x - 19, -34), Vector2(39, 55)), false)
			else:
				draw_line(Vector2(stall_x - 10, -3), Vector2(stall_x + 10, -3), trim, 4.0)
				draw_line(Vector2(stall_x - 10, -3), Vector2(stall_x - 10, 13), wall.darkened(0.18), 2.0)
				draw_line(Vector2(stall_x + 10, -3), Vector2(stall_x + 10, 13), wall.darkened(0.18), 2.0)
	if building_id == "walls":
		draw_rect(Rect2(-28, -30, 56, 42), wall.darkened(0.12), true)
		draw_rect(Rect2(-28, -30, 56, 42), trim, false, 2.0)
		draw_rect(Rect2(-8, -3, 16, 15), Color(0.16, 0.13, 0.12), true)
	if building_id == "guild":
		draw_circle(Vector2(0, -3), 5.0, palette.sign)
