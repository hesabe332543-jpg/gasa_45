extends Area2D

const CYCLE_SECONDS := 4.2
const ACTIVE_SECONDS := 0.72
const WARNING_SECONDS := 0.95

var trap_damage := 12
var elapsed := ACTIVE_SECONDS + 0.65
var cycle_number := 0
var hit_players: Dictionary = {}
var visual_state := "idle"

func configure(level: int = 1) -> void:
	trap_damage = 8 + level * 3

func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	monitoring = true
	monitorable = false
	z_index = 1
	var collision := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 30.0
	collision.shape = circle
	add_child(collision)
	queue_redraw()

func _process(delta: float) -> void:
	elapsed += delta
	var current_cycle := int(floor(elapsed / CYCLE_SECONDS))
	if current_cycle != cycle_number:
		cycle_number = current_cycle
		hit_players.clear()

	var phase := fposmod(elapsed, CYCLE_SECONDS)
	var next_state := "idle"
	if phase < ACTIVE_SECONDS:
		next_state = "active"
	elif phase >= CYCLE_SECONDS - WARNING_SECONDS:
		next_state = "warning"
	if visual_state != next_state:
		visual_state = next_state
		queue_redraw()

	if visual_state == "active":
		for body in get_overlapping_bodies():
			if body is AdventurePlayer:
				var body_id: int = body.get_instance_id()
				if not hit_players.has(body_id):
					hit_players[body_id] = true
					body.receive_damage(trap_damage)

func _draw() -> void:
	var ring_color := Color(0.75, 0.78, 0.69, 0.30)
	var spike_color := Color(0.58, 0.62, 0.62, 0.78)
	if visual_state == "warning":
		ring_color = Color(1.0, 0.68, 0.18, 0.78)
		spike_color = Color(0.91, 0.48, 0.18, 0.85)
	elif visual_state == "active":
		ring_color = Color(1.0, 0.16, 0.10, 0.95)
		spike_color = Color(0.96, 0.82, 0.68, 1.0)

	draw_circle(Vector2.ZERO, 29.0, Color(0.02, 0.03, 0.03, 0.28))
	draw_arc(Vector2.ZERO, 30.0, 0.0, TAU, 36, ring_color, 3.0, true)
	for index in range(6):
		var angle := TAU * float(index) / 6.0
		var direction := Vector2(cos(angle), sin(angle))
		var side := direction.rotated(PI * 0.5) * 5.0
		var points := PackedVector2Array([
			direction * 7.0 - side,
			direction * 25.0,
			direction * 7.0 + side
		])
		draw_colored_polygon(points, spike_color)
