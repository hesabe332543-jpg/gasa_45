extends Node2D

var fort_level := 0
var tower_texture: Texture2D
var broken_segments: Dictionary = {}

func configure(level: int, segments_broken: Dictionary = {}) -> void:
	fort_level = clampi(level, 0, 3)
	broken_segments = segments_broken.duplicate(true)
	queue_redraw()

func set_segment_broken(segment_id: String, broken: bool) -> void:
	broken_segments[segment_id] = broken
	queue_redraw()
func _ready() -> void:
	var tower_path := "res://assets/world-packs/pixel-village-cc0/buildings/belltower.png"
	if ResourceLoader.exists(tower_path):
		tower_texture = load(tower_path) as Texture2D
	queue_redraw()

func _draw() -> void:
	if fort_level <= 0:
		return
	var wall_color := Color(0.48, 0.29, 0.14) if fort_level == 1 else Color(0.43, 0.48, 0.50)
	var trim_color := Color(0.88, 0.67, 0.34) if fort_level == 1 else Color(0.76, 0.82, 0.82)
	var wall_height := 18.0 + float(fort_level) * 3.0
	# Outer palisade / stone ring. A wide opening remains in the southern wall.
	if not bool(broken_segments.get("wall_north", false)):
		_draw_horizontal_wall(138.0, 1398.0, 145.0, wall_height, wall_color, trim_color)
	if not bool(broken_segments.get("wall_west", false)):
		_draw_vertical_wall(120.0, 150.0, 890.0, wall_height, wall_color, trim_color)
	if not bool(broken_segments.get("wall_east", false)):
		_draw_vertical_wall(1416.0, 150.0, 890.0, wall_height, wall_color, trim_color)
	if not bool(broken_segments.get("wall_south_west", false)):
		_draw_horizontal_wall(120.0, 660.0, 900.0, wall_height, wall_color, trim_color)
	if not bool(broken_segments.get("wall_south_east", false)):
		_draw_horizontal_wall(876.0, 1416.0, 900.0, wall_height, wall_color, trim_color)
	# Gate leaves and a path marker.
	draw_rect(Rect2(700, 880, 34, 40), wall_color.lightened(0.12), true)
	draw_rect(Rect2(800, 880, 34, 40), wall_color.lightened(0.12), true)
	draw_line(Vector2(700, 882), Vector2(700, 922), trim_color, 3.0)
	draw_line(Vector2(834, 882), Vector2(834, 922), trim_color, 3.0)
	if fort_level >= 2:
		for tower_position in [Vector2(120, 145), Vector2(1416, 145), Vector2(120, 900), Vector2(1416, 900)]:
			if tower_texture != null:
				var texture_size := tower_texture.get_size()
				var tower_scale := minf(46.0 / texture_size.x, 82.0 / texture_size.y)
				var tower_size := texture_size * tower_scale
				draw_texture_rect(tower_texture, Rect2(tower_position + Vector2(-tower_size.x * 0.5, 18.0 - tower_size.y), tower_size), false)
			else:
				draw_rect(Rect2(tower_position.x - 18, tower_position.y - 20, 36, 42), wall_color.darkened(0.08), true)
				draw_rect(Rect2(tower_position.x - 18, tower_position.y - 20, 36, 42), trim_color, false, 3.0)
	if fort_level >= 3:
		for tower_position in [Vector2(120, 145), Vector2(1416, 145), Vector2(120, 900), Vector2(1416, 900)]:
			draw_colored_polygon(PackedVector2Array([
				tower_position + Vector2(-23, -18),
				tower_position + Vector2(0, -38),
				tower_position + Vector2(23, -18)
			]), trim_color)
			draw_line(tower_position + Vector2(0, -38), tower_position + Vector2(0, -64), trim_color, 3.0)

func _draw_horizontal_wall(start_x: float, end_x: float, y: float, height: float, wall_color: Color, trim_color: Color) -> void:
	draw_rect(Rect2(start_x, y - height * 0.5, end_x - start_x, height), wall_color, true)
	draw_line(Vector2(start_x, y - height * 0.5), Vector2(end_x, y - height * 0.5), trim_color, 3.0)
	var x := start_x
	while x <= end_x:
		draw_line(Vector2(x, y - height * 0.5), Vector2(x, y + height * 0.5), wall_color.darkened(0.2), 3.0)
		x += 42.0

func _draw_vertical_wall(x: float, start_y: float, end_y: float, height: float, wall_color: Color, trim_color: Color) -> void:
	draw_rect(Rect2(x - height * 0.5, start_y, height, end_y - start_y), wall_color, true)
	draw_line(Vector2(x - height * 0.5, start_y), Vector2(x - height * 0.5, end_y), trim_color, 3.0)
	var y := start_y
	while y <= end_y:
		draw_line(Vector2(x - height * 0.5, y), Vector2(x + height * 0.5, y), wall_color.darkened(0.2), 3.0)
		y += 42.0
