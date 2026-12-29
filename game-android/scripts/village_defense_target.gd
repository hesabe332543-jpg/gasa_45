extends Node2D

signal health_changed(target_id: String, health: int, maximum_health: int)

var target_id := ""
var max_health := 1
var health := 1
var is_dead := false

func configure(id: String, maximum: int, starting_health: int = -1) -> void:
	target_id = id
	max_health = maxi(1, maximum)
	health = max_health if starting_health < 0 else clampi(starting_health, 0, max_health)
	is_dead = health <= 0
	queue_redraw()

func _ready() -> void:
	add_to_group("village_defense_targets")
	add_to_group("allied_units")
	z_index = 9
	queue_redraw()

func receive_damage(amount: int) -> void:
	if is_dead or amount <= 0:
		return
	health = maxi(0, health - amount)
	is_dead = health <= 0
	health_changed.emit(target_id, health, max_health)
	queue_redraw()

func repair(amount: int) -> int:
	if amount <= 0 or health >= max_health:
		return 0
	var previous_health := health
	health = mini(max_health, health + amount)
	is_dead = health <= 0
	health_changed.emit(target_id, health, max_health)
	queue_redraw()
	return health - previous_health

func _draw() -> void:
	if health >= max_health:
		return
	var width := 68.0
	draw_rect(Rect2(-width * 0.5, -48.0, width, 7.0), Color(0.08, 0.08, 0.08, 0.96), true)
	var fill_color := Color(0.25, 0.82, 0.40) if not is_dead else Color(0.78, 0.20, 0.16)
	draw_rect(Rect2(-width * 0.5 + 1.0, -47.0, (width - 2.0) * float(health) / float(max_health), 5.0), fill_color, true)
	if is_dead:
		draw_line(Vector2(-12, -36), Vector2(12, -20), Color(0.75, 0.18, 0.14), 4.0)
		draw_line(Vector2(12, -36), Vector2(-12, -20), Color(0.75, 0.18, 0.14), 4.0)
