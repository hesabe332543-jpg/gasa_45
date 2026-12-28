extends Node2D

var armor_tier := 0
var observed_facing := "down"

func set_tier(tier: int) -> void:
	armor_tier = clampi(tier, 0, 3)
	queue_redraw()

func _process(_delta: float) -> void:
	var owner := get_parent()
	if owner == null:
		return
	var facing := String(owner.get("facing"))
	if facing != observed_facing:
		observed_facing = facing
		scale.x = -1.0 if facing == "left" else 1.0
		queue_redraw()

func _draw() -> void:
	if armor_tier <= 0:
		return
	var leather := Color(0.43, 0.23, 0.12)
	var iron := Color(0.63, 0.69, 0.73)
	var crystal := Color(0.18, 0.70, 0.86)
	var base_color := leather if armor_tier == 1 else (iron if armor_tier == 2 else crystal)
	var edge_color := Color(0.12, 0.10, 0.09) if armor_tier == 1 else (Color(0.20, 0.25, 0.29) if armor_tier == 2 else Color(0.10, 0.27, 0.39))
	var highlight := Color(0.78, 0.53, 0.27) if armor_tier == 1 else (Color(0.92, 0.96, 1.0) if armor_tier == 2 else Color(0.72, 0.98, 1.0))

	# Breastplate follows the same center as the hero sprite.
	var chest := PackedVector2Array([Vector2(-10, -8), Vector2(-7, -14), Vector2(7, -14), Vector2(10, -8), Vector2(8, 8), Vector2(-8, 8)])
	draw_colored_polygon(chest, base_color)
	draw_polyline(PackedVector2Array([Vector2(-10, -8), Vector2(-7, -14), Vector2(7, -14), Vector2(10, -8), Vector2(8, 8), Vector2(-8, 8), Vector2(-10, -8)]), edge_color, 2.0, true)
	draw_line(Vector2(0, -12), Vector2(0, 6), highlight, 2.0)
	draw_line(Vector2(-7, -2), Vector2(7, -2), highlight, 1.5)

	# Shoulder plates make the equipment distinct while moving.
	for side in [-1.0, 1.0]:
		var shoulder := PackedVector2Array([Vector2(side * 9, -11), Vector2(side * 16, -9), Vector2(side * 15, -2), Vector2(side * 8, -3)])
		draw_colored_polygon(shoulder, base_color.lightened(0.12))
		draw_polyline(PackedVector2Array([shoulder[0], shoulder[1], shoulder[2], shoulder[3], shoulder[0]]), edge_color, 1.7, true)

	if armor_tier >= 2:
		var helmet := PackedVector2Array([Vector2(-9, -23), Vector2(-6, -31), Vector2(6, -31), Vector2(9, -23), Vector2(7, -18), Vector2(-7, -18)])
		draw_colored_polygon(helmet, base_color.darkened(0.08))
		draw_polyline(PackedVector2Array([helmet[0], helmet[1], helmet[2], helmet[3], helmet[4], helmet[5], helmet[0]]), highlight, 2.0, true)
		draw_line(Vector2(-5, -23), Vector2(5, -23), edge_color, 2.0)

	if armor_tier >= 3:
		draw_colored_polygon(PackedVector2Array([Vector2(-3, -31), Vector2(0, -42), Vector2(3, -31)]), highlight)
		draw_colored_polygon(PackedVector2Array([Vector2(-16, -7), Vector2(-20, -1), Vector2(-12, 2)]), crystal)
		draw_colored_polygon(PackedVector2Array([Vector2(16, -7), Vector2(20, -1), Vector2(12, 2)]), crystal)
		draw_circle(Vector2(0, -4), 2.5, highlight)
