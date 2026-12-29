extends CharacterBody2D
class_name AdventurePlayer

signal attack_started
signal health_changed
signal mana_changed
signal player_died

const CELL := Vector2i(64, 64)
const ROWS := {"down": 0, "left": 1, "right": 2, "up": 3}
const SHEET_PATHS := {
	"idle": "res://assets/player/idle.png",
	"run": "res://assets/player/run.png",
	"attack": "res://assets/player/attack.png",
	"hurt": "res://assets/player/hurt.png",
	"death": "res://assets/player/death.png"
}
const FRAME_COUNTS := {"idle": 12, "run": 8, "attack": 8, "hurt": 5, "death": 7}

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

var virtual_direction := Vector2.ZERO
var facing := "down"
var move_speed := 175.0
var speed_multiplier := 1.0
var attack_power := 16
var armor := 0
var max_health := 150
var health := 150
var max_mana := 60
var mana := 60
var attack_timer := 0.0
var speed_boost_timer := 0.0
var hurt_timer := 0.0
var invulnerability_timer := 0.0
var is_dead := false

func _ready() -> void:
	add_to_group("player")
	add_to_group("allied_units")
	collision_layer = 2
	collision_mask = 1
	_build_animations()
	_play("idle")

func _build_animations() -> void:
	var frames := SpriteFrames.new()
	if frames.has_animation("default"):
		frames.remove_animation("default")
	for action in ["idle", "run", "attack", "hurt", "death"]:
		var image: Texture2D = load(SHEET_PATHS[action])
		for direction in ["down", "left", "right", "up"]:
			var animation_name: String = action + "_" + direction
			frames.add_animation(animation_name)
			frames.set_animation_loop(animation_name, action in ["idle", "run"])
			frames.set_animation_speed(animation_name, 9.0 if action == "run" else 12.0)
			var row: int = ROWS[direction]
			for frame_index in range(FRAME_COUNTS[action]):
				var atlas := AtlasTexture.new()
				atlas.atlas = image
				atlas.region = Rect2(frame_index * CELL.x, row * CELL.y, CELL.x, CELL.y)
				var duration := 0.10
				if action == "idle":
					duration = 0.16
				elif action == "run":
					duration = 0.09
				elif action == "attack":
					duration = 0.065
				frames.add_frame(animation_name, atlas, duration)
	sprite.sprite_frames = frames
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func _physics_process(delta: float) -> void:
	if is_dead:
		velocity = Vector2.ZERO
		return
	attack_timer = maxf(0.0, attack_timer - delta)
	hurt_timer = maxf(0.0, hurt_timer - delta)
	invulnerability_timer = maxf(0.0, invulnerability_timer - delta)
	if invulnerability_timer > 0.0:
		sprite.modulate.a = 0.58 if int(invulnerability_timer * 18.0) % 2 == 0 else 1.0
	else:
		sprite.modulate.a = 1.0
	speed_boost_timer = maxf(0.0, speed_boost_timer - delta)
	speed_multiplier = 1.55 if speed_boost_timer > 0.0 else 1.0

	var direction := virtual_direction
	if direction.length_squared() < 0.01:
		direction = Vector2.ZERO
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
			direction.x -= 1.0
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
			direction.x += 1.0
		if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
			direction.y -= 1.0
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
			direction.y += 1.0

	if direction.length() > 1.0:
		direction = direction.normalized()
	if absf(direction.x) > 0.15 or absf(direction.y) > 0.15:
		if absf(direction.x) > absf(direction.y):
			facing = "right" if direction.x > 0.0 else "left"
		else:
			facing = "down" if direction.y > 0.0 else "up"

	if attack_timer <= 0.0 and hurt_timer <= 0.0:
		velocity = direction * move_speed * speed_multiplier
		move_and_slide()
		if direction.length_squared() > 0.01:
			_play("run")
		else:
			_play("idle")
	else:
		velocity = Vector2.ZERO
		move_and_slide()

func _play(action: String) -> void:
	var animation_name := action + "_" + facing
	if sprite.sprite_frames != null and sprite.sprite_frames.has_animation(animation_name):
		if sprite.animation != animation_name or not sprite.is_playing():
			sprite.play(animation_name)
	sprite.flip_h = facing == "left"

func try_attack(weapon_type: String = "sword") -> void:
	if is_dead or attack_timer > 0.0:
		return
	attack_timer = 0.42
	# Keep the bow steady while the projectile is released; melee weapons use the swing clip.
	_play("idle" if weapon_type == "bow" else "attack")
	attack_started.emit()

func receive_damage(amount: int) -> void:
	if is_dead or invulnerability_timer > 0.0:
		return
	var final_damage: int = maxi(1, amount - armor)
	health = maxi(0, health - final_damage)
	health_changed.emit()
	if health <= 0:
		is_dead = true
		_play("death")
		player_died.emit()
	else:
		hurt_timer = 0.20
		_play("hurt")

func restore_health(amount: int) -> void:
	health = mini(max_health, health + amount)
	health_changed.emit()

func restore_mana(amount: int) -> void:
	mana = mini(max_mana, mana + amount)
	mana_changed.emit()

func spend_mana(amount: int) -> bool:
	if mana < amount:
		return false
	mana -= amount
	mana_changed.emit()
	return true

func boost_speed(seconds: float = 1.2) -> void:
	speed_boost_timer = maxf(speed_boost_timer, seconds)

func grant_invulnerability(seconds: float = 0.65) -> void:
	invulnerability_timer = maxf(invulnerability_timer, seconds)
