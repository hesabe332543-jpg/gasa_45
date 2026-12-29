extends Node2D

var armor_tier := 0
var weapon_type := "sword"
var weapon_level := 1
var observed_facing := "down"
var weapon_sprite: Sprite2D

const ITEM_ATLAS_PATH := "res://assets/world-packs/voxel-dungeon/items/atlas.png"
const WEAPON_RECTS := {
	"bow": Rect2(0, 64, 32, 32),
	"spear": Rect2(0, 160, 32, 32)
}

func set_tier(tier: int) -> void:
	armor_tier = clampi(tier, 0, 3)
	queue_redraw()

func set_weapon(kind: String, level: int = 1) -> void:
	weapon_type = kind if kind in ["sword", "bow", "spear"] else "sword"
	weapon_level = clampi(level, 1, 3)
	_update_weapon_sprite()

func _ready() -> void:
	_update_weapon_sprite()

func _update_weapon_sprite() -> void:
	if weapon_sprite != null and is_instance_valid(weapon_sprite):
		weapon_sprite.queue_free()
	weapon_sprite = null
	if weapon_type == "sword" or not ResourceLoader.exists(ITEM_ATLAS_PATH):
		return
	var atlas_texture := load(ITEM_ATLAS_PATH) as Texture2D
	if atlas_texture == null:
		return
	var atlas := AtlasTexture.new()
	atlas.atlas = atlas_texture
	atlas.region = WEAPON_RECTS[weapon_type]
	weapon_sprite = Sprite2D.new()
	weapon_sprite.texture = atlas
	weapon_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	weapon_sprite.scale = Vector2.ONE * (0.78 + float(weapon_level - 1) * 0.08)
	weapon_sprite.z_index = 2
	add_child(weapon_sprite)
	_update_weapon_pose()

func _process(_delta: float) -> void:
	var owner := get_parent()
	if owner == null:
		return
	var facing := String(owner.get("facing"))
	if facing != observed_facing:
		observed_facing = facing
		scale.x = -1.0 if facing == "left" else 1.0
		queue_redraw()
		_update_weapon_pose()

func _update_weapon_pose() -> void:
	if weapon_sprite == null:
		return
	var owner := get_parent()
	var facing := "down"
	if owner != null:
		facing = String(owner.get("facing"))
	match facing:
		"up":
			weapon_sprite.position = Vector2(12.0, -19.0)
			weapon_sprite.rotation = -0.55 if weapon_type == "spear" else 0.1
		"down":
			weapon_sprite.position = Vector2(12.0, 1.0)
			weapon_sprite.rotation = 0.55 if weapon_type == "spear" else -0.1
		_:
			weapon_sprite.position = Vector2(20.0, -9.0)
			weapon_sprite.rotation = 0.35 if weapon_type == "spear" else 0.0

func _draw() -> void:
	if armor_tier <= 0:
		return
	var leather := Color(0.43, 0.23, 0.12)
	var iron := Color(0.63, 0.69, 0.73)
	var crystal := Color(0.18, 0.70, 0.86)
	var base_color := leather if armor_tier == 1 else (iron if armor_tier == 2 else crystal)
	var edge_color := Color(0.12, 0.10, 0.09) if armor_tier == 1 else (Color(0.20, 0.25, 0.29) if armor_tier == 2 else Color(0.10, 0.27, 0.39))
	var highlight := Color(0.78, 0.53, 0.27) if armor_tier == 1 else (Color(0.92, 0.96, 1.0) if armor_tier == 2 else Color(0.72, 0.98, 1.0))

	var chest := PackedVector2Array([Vector2(-10, -8), Vector2(-7, -14), Vector2(7, -14), Vector2(10, -8), Vector2(8, 8), Vector2(-8, 8)])
	draw_colored_polygon(chest, base_color)
	draw_polyline(PackedVector2Array([Vector2(-10, -8), Vector2(-7, -14), Vector2(7, -14), Vector2(10, -8), Vector2(8, 8), Vector2(-8, 8), Vector2(-10, -8)]), edge_color, 2.0, true)
	draw_line(Vector2(0, -12), Vector2(0, 6), highlight, 2.0)
	draw_line(Vector2(-7, -2), Vector2(7, -2), highlight, 1.5)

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
