extends Node2D

var job_id := ""
var worker_index := 0
var home_position := Vector2.ZERO
var work_clock := 0.0
var worker_sprite: AnimatedSprite2D
var tool_sprite: Sprite2D

func configure(job: String, index: int) -> void:
	job_id = job
	worker_index = index

func _ready() -> void:
	home_position = position
	_build_worker_animation()

func _build_worker_animation() -> void:
	var sheet_name := "Fighter2_Walk_without_shadow.png" if job_id == "iron_mine" else "Citizen1_Walk_without_shadow.png"
	var sheet_path := "res://assets/npcs/" + sheet_name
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
		frames.set_animation_speed(animation_name, 8.0)
		for frame_index in range(6):
			var atlas := AtlasTexture.new()
			atlas.atlas = sheet
			atlas.region = Rect2(frame_index * 32, row * 32, 32, 32)
			frames.add_frame(animation_name, atlas, 0.12)
	worker_sprite = AnimatedSprite2D.new()
	worker_sprite.sprite_frames = frames
	worker_sprite.position = Vector2(0, -8)
	worker_sprite.scale = Vector2.ONE * 1.25
	worker_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	worker_sprite.play("walk_right")
	add_child(worker_sprite)
	if job_id in ["quarry", "stone_mine", "iron_mine"]:
		var tool_path := "res://assets/world-packs/pixel-village-cc0/display/iron_pickaxe.png"
		if ResourceLoader.exists(tool_path):
			tool_sprite = Sprite2D.new()
			tool_sprite.texture = load(tool_path) as Texture2D
			tool_sprite.position = Vector2(12, -5)
			tool_sprite.scale = Vector2.ONE * 0.72
			tool_sprite.z_index = 1
			tool_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			add_child(tool_sprite)

func _process(delta: float) -> void:
	work_clock += delta
	position = home_position + Vector2(sin(work_clock * 1.15 + float(worker_index)) * 12.0, sin(work_clock * 2.0 + float(worker_index)) * 2.0)
	if worker_sprite != null:
		worker_sprite.flip_h = cos(work_clock * 1.15 + float(worker_index)) < 0.0
	if tool_sprite != null:
		tool_sprite.rotation = sin(work_clock * 5.0 + float(worker_index)) * 0.52
