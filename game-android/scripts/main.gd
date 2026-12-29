extends Node2D

const PLAYER_SCENE = preload("res://scenes/player.tscn")
const ENEMY_SCENE = preload("res://scenes/enemy.tscn")
const PICKUP_SCRIPT = preload("res://scripts/resource_pickup.gd")
const ENEMY_SCRIPT = preload("res://scripts/enemy.gd")
const TRAP_SCRIPT = preload("res://scripts/trap.gd")
const VILLAGE_BUILDING_SCRIPT = preload("res://scripts/village_building.gd")
const EQUIPMENT_VISUAL_SCRIPT = preload("res://scripts/equipment_visual.gd")
const WORKER_SCRIPT = preload("res://scripts/village_worker.gd")
const COMPANION_SCRIPT = preload("res://scripts/companion.gd")
const FORTIFICATION_SCRIPT = preload("res://scripts/village_fortifications.gd")
const DEFENSE_TOWER_SCRIPT = preload("res://scripts/defense_tower.gd")
const DEFENSE_TARGET_SCRIPT = preload("res://scripts/village_defense_target.gd")
const DEFENSE_BUILDING_IDS := ["arrow_tower", "mage_tower"]
const WALL_SEGMENT_IDS := ["wall_north", "wall_west", "wall_east", "wall_south_west", "wall_south_east"]
const DEFENSE_TARGET_IDS := ["wall_north", "wall_west", "wall_east", "wall_south_west", "wall_south_east", "arrow_tower", "mage_tower"]
const BUILDING_IDS := ["house", "lumbermill", "quarry", "smithy", "guild", "stone_mine", "iron_mine", "warehouse", "barracks", "market", "walls", "arrow_tower", "mage_tower"]
const BUILDING_POSITIONS := {
	"house": Vector2(520, 310),
	"lumbermill": Vector2(740, 310),
	"quarry": Vector2(940, 310),
	"smithy": Vector2(1140, 310),
	"guild": Vector2(1340, 310),
	"stone_mine": Vector2(300, 310),
	"iron_mine": Vector2(460, 560),
	"warehouse": Vector2(680, 560),
	"barracks": Vector2(900, 560),
	"market": Vector2(1120, 560),
	"walls": Vector2(1340, 560),
	"arrow_tower": Vector2(260, 740),
	"mage_tower": Vector2(1240, 740)
}
const WORKER_JOBS := ["lumbermill", "quarry", "stone_mine", "iron_mine"]
const PRODUCTION_INTERVAL := 30.0
const MAP_WIDTH := 48
const MAP_HEIGHT := 32
const TILE_SIZE := 32
const NORMAL_RESPAWN_SECONDS := 150.0
const BOSS_RESPAWN_SECONDS := 270.0
const RESPAWN_SAFE_DISTANCE := 190.0
const HIGHLANDS_QUEST_GOAL := 14

var rng := RandomNumberGenerator.new()
var world_root: Node2D
var village_decor_root: Node2D
var player: AdventurePlayer
var enemies: Array[AdventureEnemy] = []
var current_area := "village"
var portal_position := Vector2(1390, 820)
var enemies_defeated := 0
var bosses_defeated := 0
var frost_region_unlocked := false
var highlands_completed := false
var quest_goal := 12
var dungeon_quest_goal := 16
var has_save := false
var is_game_started := false

var gold := 0
var level := 1
var experience := 0
var skill_points := 0
var health_potions := 0
var mana_potions := 0
var arrows := 0
var wood := 0
var herbs := 0
var ore := 0
var crystals := 0
var stone := 0
var armor_tier := 0
var weapon_levels: Dictionary = {"sword": 1, "bow": 0, "spear": 0}
var equipped_weapon := "sword"
var village_buildings: Dictionary = {"house": 0, "lumbermill": 0, "quarry": 0, "smithy": 0, "guild": 0, "stone_mine": 0, "iron_mine": 0, "warehouse": 0, "barracks": 0, "market": 0, "walls": 0, "arrow_tower": 0, "mage_tower": 0}
var defense_health: Dictionary = {"wall_north": 0, "wall_west": 0, "wall_east": 0, "wall_south_west": 0, "wall_south_east": 0, "arrow_tower": 0, "mage_tower": 0}
var workers_by_job: Dictionary = {"lumbermill": 0, "quarry": 0, "stone_mine": 0, "iron_mine": 0}
var idle_workers := 0
var production_timer := 0.0
var production_storage_warning_shown := false
var raid_timer := 0.0
var raid_wave := 0
var toast_timer := 0.0
var last_toast_message := ""
var soldiers := 0
var guild_rune_owned := false
var pending_respawns: Array[Dictionary] = []
var game_session_id := 1
var bonus_attack := 0
var bonus_armor := 0
var unlocked_skills: Array[String] = ["fireball"]
var sound_enabled := true
var saved_health := 150
var saved_mana := 60
var saved_player_x := 250.0
var saved_player_y := 790.0

var fireball_cooldown := 0.0
var heal_cooldown := 0.0
var dash_cooldown := 0.0
var autosave_timer := 0.0

var canvas: CanvasLayer
var hud_root: Control
var hp_label: Label
var mana_label: Label
var gold_label: Label
var level_label: Label
var quest_label: Label
var portal_button: Button
var stick_control: PanelContainer
var fireball_button: Button
var heal_button: Button
var dash_button: Button
var modal_root: Control
var npc_interact_button: Button
var village_button: Button
var resource_button: Button
var resource_panel: PanelContainer
var resource_summary_label: Label
var resource_capacity_label: Label
var toast_panel: PanelContainer
var toast_label: Label
var nearby_npc_id := ""
var active_npc_id := ""
var npc_interactions: Array[Dictionary] = []
var side_quests_accepted: Array[String] = []
var side_quests_claimed: Array[String] = []
var side_quest_kills := 0
var side_quest_herbs := 0
var side_quest_ore := 0

func _ready() -> void:
	rng.randomize()
	_load_game()
	_build_user_interface()
	_build_area(current_area, true)
	_update_hud()
	_show_panel("home")

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if is_game_started:
			_save_game(false)

func _process_village_raid(delta: float) -> void:
	if current_area != "village" or modal_root != null or _building_level("walls") <= 0:
		return
	if _building_level("arrow_tower") <= 0 and _building_level("mage_tower") <= 0:
		return
	raid_timer += delta
	var raid_interval := maxf(70.0, 108.0 - float(_building_level("walls") - 1) * 10.0)
	if raid_timer < raid_interval:
		return
	raid_timer = 0.0
	raid_wave += 1
	var enemy_level := 1 + mini(2, _settlement_stage())
	var raid_count := 1 + mini(2, _building_level("walls"))
	var spawn_points := [Vector2(700, 930), Vector2(780, 930), Vector2(860, 930)]
	var creature_ids := ["moss_slime", "canopy_spider", "grove_stag"]
	for index in range(raid_count):
		_spawn_enemy(creature_ids[index], "voxel-forest-ruins", spawn_points[index], enemy_level, false, false, true)
	_show_toast("هجوم وحوش على القرية! الأبراج والحراس يدافعون عنها")

func _process(delta: float) -> void:
	fireball_cooldown = maxf(0.0, fireball_cooldown - delta)
	heal_cooldown = maxf(0.0, heal_cooldown - delta)
	dash_cooldown = maxf(0.0, dash_cooldown - delta)
	if toast_timer > 0.0:
		toast_timer = maxf(0.0, toast_timer - delta)
		if toast_timer <= 0.0 and toast_panel != null:
			toast_panel.visible = false
	if is_game_started:
		_process_resource_production(delta)
		_process_village_raid(delta)
	if player == null or not is_instance_valid(player):
		return
	autosave_timer += delta
	if autosave_timer >= 12.0 and is_game_started:
		autosave_timer = 0.0
		_save_game(false)
	var near_portal := player.global_position.distance_to(portal_position) < 96.0
	var portal_ready := false
	match current_area:
		"forest":
			portal_button.text = "ادخل بوابة الزنزانة"
			portal_ready = enemies_defeated >= quest_goal and bosses_defeated >= 1
		"dungeon":
			portal_button.text = "ادخل قمم الصقيع"
			portal_ready = frost_region_unlocked
		"highlands":
			portal_button.text = "العودة إلى الزنزانة"
			portal_ready = true
	portal_button.visible = near_portal and portal_ready and modal_root == null
	nearby_npc_id = ""
	if current_area == "village" and modal_root == null:
		var nearest_distance := 94.0
		for npc_data in npc_interactions:
			var npc_position: Vector2 = npc_data.get("position", Vector2.ZERO)
			var distance := player.global_position.distance_to(npc_position)
			if distance < nearest_distance:
				nearest_distance = distance
				nearby_npc_id = String(npc_data.get("id", ""))
		if npc_interact_button != null:
			npc_interact_button.visible = nearby_npc_id != ""
	else:
		if npc_interact_button != null:
			npc_interact_button.visible = false
	if village_button != null:
		village_button.visible = current_area != "village" and modal_root == null
	if current_area == "village":
		match _settlement_stage():
			0:
				quest_label.text = "مخيم البداية: اجمع الخشب والحجر والذهب، ثم ابنِ أول بيت"
			1:
				quest_label.text = "قرية الوادي: وسّع المساكن وافتح المرافق"
			2:
				quest_label.text = "بلدة الوادي: طوّر السور والنقابة والثكنة"
			_:
				quest_label.text = "مملكة الوادي: طوّر الحصون والمباني ووسّع الحامية"
	elif current_area == "forest" and enemies_defeated >= quest_goal and bosses_defeated < 1:
		quest_label.text = "بقي حارس الأطلال! اهزم زعيم الغابة لفتح البوابة"
	elif current_area == "forest" and enemies_defeated >= quest_goal and not near_portal:
		quest_label.text = "أُزيل الحراس! اتجه إلى بوابة الأطلال"
	elif current_area == "forest":
		quest_label.text = "الغابة: %d/%d حارسًا | الزعيم %d/1" % [mini(enemies_defeated, quest_goal), quest_goal, mini(bosses_defeated, 1)]
	elif current_area == "dungeon":
		if frost_region_unlocked:
			quest_label.text = "زنزانة الحجر: بوابة قمم الصقيع فُتحت"
		else:
			quest_label.text = "زنزانة الحجر: %d/%d حارسًا | الزعماء %d/3" % [mini(enemies_defeated, dungeon_quest_goal), dungeon_quest_goal, mini(bosses_defeated, 3)]
	elif current_area == "highlands":
		if highlands_completed:
			quest_label.text = "قمم الصقيع: تم تطهير المنطقة — يمكنك العودة أو استكشافها"
		else:
			quest_label.text = "قمم الصقيع: %d/%d حارسًا | الزعماء %d/2" % [mini(enemies_defeated, HIGHLANDS_QUEST_GOAL), HIGHLANDS_QUEST_GOAL, mini(bosses_defeated, 2)]
	_update_hud()

func _build_area(area_name: String, reset_player: bool) -> void:
	if is_game_started and current_area != area_name:
		_save_game(false)
	current_area = area_name
	if world_root != null and is_instance_valid(world_root):
		if player != null and is_instance_valid(player) and player.get_parent() == world_root:
			world_root.remove_child(player)
			if reset_player:
				player.queue_free()
				player = null
		world_root.queue_free()
		world_root = null
	enemies.clear()
	npc_interactions.clear()
	nearby_npc_id = ""

	world_root = Node2D.new()
	world_root.name = "World_" + area_name
	add_child(world_root)

	var pack_name := "voxel-dungeon" if area_name in ["dungeon", "highlands"] else "voxel-forest-ruins"
	var tile_set := _make_tile_set(pack_name)
	var floor_layer := TileMapLayer.new()
	floor_layer.name = "Ground"
	floor_layer.tile_set = tile_set
	floor_layer.z_index = 0
	world_root.add_child(floor_layer)

	var wall_layer := TileMapLayer.new()
	wall_layer.name = "Walls"
	wall_layer.tile_set = tile_set
	wall_layer.z_index = 2
	world_root.add_child(wall_layer)
	if area_name == "highlands":
		floor_layer.modulate = Color(0.74, 0.88, 1.0, 1.0)
		wall_layer.modulate = Color(0.68, 0.82, 0.98, 1.0)

	_paint_map(floor_layer, wall_layer, area_name)
	_add_world_collisions(area_name)

	if reset_player or player == null or not is_instance_valid(player):
		player = PLAYER_SCENE.instantiate() as AdventurePlayer
		world_root.add_child(player)
		player.attack_started.connect(_on_player_attack)
		player.health_changed.connect(_update_hud)
		player.mana_changed.connect(_update_hud)
		player.player_died.connect(_on_player_died)
		player.position = Vector2(780, 790) if area_name == "village" else (Vector2(250, 790) if area_name == "forest" else Vector2(180, 790))
		_apply_player_stats()
		if has_save:
			player.health = clampi(saved_health, 1, player.max_health)
			player.mana = clampi(saved_mana, 0, player.max_mana)
			player.position = Vector2(saved_player_x, saved_player_y)
	else:
		world_root.add_child(player)
		player.position = Vector2(180, 790)
	_attach_equipment_visual()

	if area_name == "village":
		_add_village_characters()
	elif area_name == "forest":
		_spawn_enemy("moss_slime", "voxel-forest-ruins", Vector2(600, 600), 1)
		_spawn_enemy("canopy_spider", "voxel-forest-ruins", Vector2(825, 475), 1)
		_spawn_enemy("oak_treant", "voxel-forest-ruins", Vector2(1080, 630), 1)
		_spawn_enemy("grove_stag", "voxel-forest-ruins", Vector2(1220, 410), 1)
		_spawn_enemy("canopy_spider", "voxel-forest-ruins", Vector2(940, 830), 1)
		_spawn_enemy("moss_slime", "voxel-forest-ruins", Vector2(760, 900), 1)
		_spawn_enemy("canopy_spider", "voxel-forest-ruins", Vector2(700, 260), 2)
		_spawn_enemy("grove_watcher", "voxel-forest-ruins", Vector2(1160, 260), 2)
		_spawn_enemy("grove_stag", "voxel-forest-ruins", Vector2(1350, 560), 2)
		_spawn_enemy("ruin_golem", "voxel-forest-ruins", Vector2(1420, 320), 3, true)
		_spawn_enemy("moss_slime", "voxel-forest-ruins", Vector2(430, 300), 1)
		_spawn_enemy("canopy_spider", "voxel-forest-ruins", Vector2(900, 600), 2)
		_spawn_enemy("grove_stag", "voxel-forest-ruins", Vector2(1320, 900), 2)
		_spawn_enemy("oak_treant", "voxel-forest-ruins", Vector2(620, 950), 2)
		_spawn_enemy("grove_watcher", "voxel-forest-ruins", Vector2(1100, 850), 2)
		_spawn_enemy("canopy_spider", "voxel-forest-ruins", Vector2(980, 250), 2)
		portal_position = Vector2(1390, 820)
		_add_portal_marker(portal_position, "بوابة الزنزانة")
	elif area_name == "dungeon":
		_add_dungeon_props()
		_spawn_world_trap(Vector2(880, 528), 2)
		_spawn_world_trap(Vector2(520, 360), 1)
		_spawn_world_trap(Vector2(1120, 930), 2)
		_spawn_enemy("goblin", "voxel-dungeon", Vector2(550, 610), 2)
		_spawn_enemy("slime_green", "voxel-dungeon", Vector2(760, 430), 2)
		_spawn_enemy("ghost", "voxel-dungeon", Vector2(940, 700), 2)
		_spawn_enemy("skeleton", "voxel-dungeon", Vector2(1120, 470), 2)
		_spawn_enemy("golem", "voxel-dungeon", Vector2(1370, 670), 3, true)
		_spawn_enemy("bat", "voxel-dungeon", Vector2(660, 850), 2)
		_spawn_enemy("orc", "voxel-dungeon", Vector2(800, 300), 3)
		_spawn_enemy("knight", "voxel-dungeon", Vector2(1250, 820), 3)
		_spawn_enemy("orc_chieftain", "voxel-dungeon", Vector2(1260, 270), 4, true)
		_spawn_enemy("golem_magma", "voxel-dungeon", Vector2(1440, 760), 4, true)
		_spawn_enemy("goblin", "voxel-dungeon", Vector2(420, 330), 2)
		_spawn_enemy("skeleton", "voxel-dungeon", Vector2(700, 570), 2)
		_spawn_enemy("ghost", "voxel-dungeon", Vector2(980, 900), 3)
		_spawn_enemy("bat", "voxel-dungeon", Vector2(1050, 300), 2)
		_spawn_enemy("orc", "voxel-dungeon", Vector2(850, 950), 3)
		_spawn_enemy("knight", "voxel-dungeon", Vector2(1320, 520), 3)
		_add_portal_marker(Vector2(150, 790), "العودة إلى القرية")
		portal_position = Vector2(1390, 920)
		_add_portal_marker(portal_position, "بوابة قمم الصقيع")
	else:
		_add_frostland_props()
		_spawn_world_trap(Vector2(860, 510), 3)
		_spawn_world_trap(Vector2(1080, 780), 3)
		_spawn_enemy("slime_blue", "voxel-dungeon", Vector2(520, 620), 5)
		_spawn_enemy("scorpion_red", "voxel-dungeon", Vector2(720, 470), 5)
		_spawn_enemy("mushroom_blue", "voxel-dungeon", Vector2(960, 440), 5)
		_spawn_enemy("mage_frost", "voxel-dungeon", Vector2(1160, 610), 6)
		_spawn_enemy("hobgoblin", "voxel-dungeon", Vector2(730, 830), 6)
		_spawn_enemy("dark_knight", "voxel-dungeon", Vector2(1370, 480), 7)
		_spawn_enemy("mimic_gold", "voxel-dungeon", Vector2(440, 330), 6)
		_spawn_enemy("scorpion_red", "voxel-dungeon", Vector2(1020, 920), 6)
		_spawn_enemy("slime_blue", "voxel-dungeon", Vector2(1230, 820), 6)
		_spawn_enemy("mushroom_blue", "voxel-dungeon", Vector2(820, 300), 6)
		_spawn_enemy("mage_frost", "voxel-dungeon", Vector2(1320, 270), 6)
		_spawn_enemy("hobgoblin", "voxel-dungeon", Vector2(560, 900), 6)
		_spawn_enemy("mimic_gold", "voxel-dungeon", Vector2(900, 700), 6)
		_spawn_enemy("scorpion_red", "voxel-dungeon", Vector2(1100, 340), 6)
		_spawn_enemy("slime_blue", "voxel-dungeon", Vector2(390, 520), 5)
		_spawn_enemy("mushroom_blue", "voxel-dungeon", Vector2(1210, 560), 6)
		_spawn_enemy("mage_frost", "voxel-dungeon", Vector2(1400, 330), 8, true)
		_spawn_enemy("dark_knight", "voxel-dungeon", Vector2(1400, 830), 9, true)
		portal_position = Vector2(180, 790)
		_add_portal_marker(portal_position, "العودة إلى زنزانة الحجر")
	_spawn_world_resources(area_name)
	if area_name != "village":
		_spawn_battle_companions()
	world_root.process_mode = Node.PROCESS_MODE_INHERIT
	_process_pending_respawns()
	_update_hud()
	if is_game_started:
		_save_game(false)

func _make_tile_set(pack_name: String) -> TileSet:
	var tile_set := TileSet.new()
	tile_set.tile_size = Vector2i(TILE_SIZE, TILE_SIZE)
	var source := TileSetAtlasSource.new()
	var tileset_path := "res://assets/world-packs/" + pack_name + "/environment/tileset.png"
	source.texture = load(tileset_path)
	source.texture_region_size = Vector2i(TILE_SIZE, TILE_SIZE)
	for y in range(89):
		for x in range(16):
			source.create_tile(Vector2i(x, y))
	tile_set.add_source(source, 0)
	return tile_set

func _set_tile(layer: TileMapLayer, x: int, y: int, tile_id: int) -> void:
	var atlas_x := tile_id % 16
	var atlas_y := int(tile_id / 16)
	layer.set_cell(Vector2i(x, y), 0, Vector2i(atlas_x, atlas_y))

func _paint_map(floor_layer: TileMapLayer, wall_layer: TileMapLayer, area_name: String) -> void:
	for y in range(MAP_HEIGHT):
		for x in range(MAP_WIDTH):
			var floor_id := rng.randi_range(16, 31)
			if area_name == "village":
				var main_road := y >= 14 and y <= 17
				var cross_road := x >= 22 and x <= 24
				var town_square := x >= 14 and x <= 33 and y >= 10 and y <= 22
				if main_road or cross_road or town_square:
					floor_id = rng.randi_range(0, 15)
			else:
				var path_center := 5 + int(float(y) * 0.78)
				if abs(x - path_center) <= 1 or (y > 21 and x < 15):
					floor_id = rng.randi_range(0, 15)
				if area_name == "dungeon":
					floor_id = rng.randi_range(0, 15) if rng.randf() < 0.68 else rng.randi_range(16, 31)
				elif area_name == "highlands":
					floor_id = rng.randi_range(0, 15) if rng.randf() < 0.48 else rng.randi_range(16, 31)
			_set_tile(floor_layer, x, y, floor_id)

	# A small pond and mossy pools give the outdoor area visual variation.
	if area_name == "forest":
		for y in range(7, 10):
			for x in range(24, 29):
				_set_tile(floor_layer, x, y, 89 + rng.randi_range(0, 3))
	elif area_name == "dungeon":
		for y in range(18, 21):
			for x in range(22, 26):
				_set_tile(floor_layer, x, y, 280 + rng.randi_range(0, 3))
	elif area_name == "highlands":
		for y in range(6, 10):
			for x in range(27, 32):
				_set_tile(floor_layer, x, y, 280 + rng.randi_range(0, 3))
		for y in range(21, 24):
			for x in range(7, 11):
				_set_tile(floor_layer, x, y, 280 + rng.randi_range(0, 3))

	# Outer ruined wall.
	for x in range(MAP_WIDTH):
		_set_tile(wall_layer, x, 0, 48)
		_set_tile(wall_layer, x, 1, 32)
		_set_tile(wall_layer, x, MAP_HEIGHT - 1, 48)
		_set_tile(wall_layer, x, MAP_HEIGHT - 2, 37)
	for y in range(1, MAP_HEIGHT - 1):
		_set_tile(wall_layer, 0, y, 57)
		_set_tile(wall_layer, 1, y, 34)
		_set_tile(wall_layer, MAP_WIDTH - 1, y, 57)
		_set_tile(wall_layer, MAP_WIDTH - 2, y, 39)

	if area_name != "village":
		# Broken inner walls create lanes and small combat arenas.
		for x in range(14, 21):
			if x not in [16, 17]:
				_set_tile(wall_layer, x, 12, 48)
		for y in range(12, 19):
			if y not in [15, 16]:
				_set_tile(wall_layer, 21, y, 57)
		for x in range(29, 37):
			if x not in [33]:
				_set_tile(wall_layer, x, 22, 48)
		for y in range(5, 11):
			_set_tile(wall_layer, 36, y, 57)

		# Broken top stones, old pillars and a few traps.
		for point in [Vector2i(9, 8), Vector2i(10, 8), Vector2i(31, 8), Vector2i(32, 8), Vector2i(13, 25), Vector2i(14, 25)]:
			_set_tile(wall_layer, point.x, point.y, 35)
		for point in [Vector2i(26, 16), Vector2i(27, 16), Vector2i(28, 16)]:
			_set_tile(wall_layer, point.x, point.y, 704)

func _defense_target_ids_for_building(building_id: String) -> Array:
	if building_id == "walls":
		return WALL_SEGMENT_IDS
	if building_id in DEFENSE_BUILDING_IDS:
		return [building_id]
	return []

func _defense_target_max_health(target_id: String) -> int:
	var building_level := _building_level("walls") if target_id in WALL_SEGMENT_IDS else _building_level(target_id)
	if building_level <= 0:
		return 0
	if target_id in WALL_SEGMENT_IDS:
		return 210 + (building_level - 1) * 145
	if target_id == "arrow_tower":
		return 180 + (building_level - 1) * 130
	if target_id == "mage_tower":
		return 155 + (building_level - 1) * 120
	return 0

func _defense_target_name(target_id: String) -> String:
	match target_id:
		"wall_north": return "السور الشمالي"
		"wall_west": return "السور الغربي"
		"wall_east": return "السور الشرقي"
		"wall_south_west": return "السور الجنوبي الأيسر"
		"wall_south_east": return "السور الجنوبي الأيمن"
		"arrow_tower": return "برج السهام"
		"mage_tower": return "برج السحرة"
	return "التحصين"

func _defense_repair_cost(target_id: String) -> Dictionary:
	if target_id in WALL_SEGMENT_IDS:
		return {"wood": 6, "stone": 6, "gold": 18}
	if target_id == "mage_tower":
		return {"wood": 4, "stone": 5, "ore": 2, "crystals": 1, "gold": 28}
	return {"wood": 4, "stone": 3, "gold": 16}

func _find_defense_target(target_id: String) -> Node2D:
	for candidate in get_tree().get_nodes_in_group("village_defense_targets"):
		if is_instance_valid(candidate) and String(candidate.get("target_id")) == target_id:
			return candidate as Node2D
	return null

func _on_defense_target_health_changed(target_id: String, current_health: int, maximum_health: int) -> void:
	defense_health[target_id] = clampi(current_health, 0, maximum_health)
	if target_id in WALL_SEGMENT_IDS and current_area == "village" and world_root != null and is_instance_valid(world_root):
		if current_health > 0:
			_add_fortification_segment_collision(target_id)
		else:
			var collider := world_root.get_node_or_null("FortificationCollider_" + target_id) as StaticBody2D
			if collider != null:
				collider.set_deferred("collision_layer", 0)
				collider.visible = false
		var fortifications := world_root.get_node_or_null("VillageFortifications")
		if fortifications != null:
			fortifications.call("set_segment_broken", target_id, current_health <= 0)
	if current_health <= 0:
		_show_toast("انهار جزء من التحصينات: " + _defense_target_name(target_id) + " — أصلحه من مخططات البناء")
	if is_game_started:
		_save_game(false)

func _repair_defense_target(target_id: String) -> void:
	if target_id not in DEFENSE_TARGET_IDS:
		return
	var maximum_health := _defense_target_max_health(target_id)
	var current_health := int(defense_health.get(target_id, maximum_health))
	if maximum_health <= 0 or current_health >= maximum_health:
		return
	var repair_cost := _defense_repair_cost(target_id)
	if not _can_afford_cost(repair_cost):
		_show_toast("المواد غير كافية لإصلاح " + _defense_target_name(target_id))
		return
	_pay_cost(repair_cost)
	var repair_amount := maxi(1, int(ceil(float(maximum_health) * 0.35)))
	var target := _find_defense_target(target_id)
	if target != null and target.has_method("repair"):
		target.call("repair", repair_amount)
	else:
		defense_health[target_id] = mini(maximum_health, current_health + repair_amount)
		_on_defense_target_health_changed(target_id, int(defense_health[target_id]), maximum_health)
	_save_game(false)
	_show_toast("تم إصلاح " + _defense_target_name(target_id))
	_show_panel("buildings")

func _add_defense_repair_menu(parent: VBoxContainer) -> void:
	var has_defenses := false
	for target_id in DEFENSE_TARGET_IDS:
		var maximum_health := _defense_target_max_health(target_id)
		if maximum_health <= 0:
			continue
		has_defenses = true
		var current_health := clampi(int(defense_health.get(target_id, maximum_health)), 0, maximum_health)
		parent.add_child(_make_label("%s: %d / %d صحة" % [_defense_target_name(target_id), current_health, maximum_health], 12, Color(0.88, 0.88, 0.78)))
		if current_health < maximum_health:
			var repair_cost := _defense_repair_cost(target_id)
			var repair_button := _add_ui_button(parent, "إصلاح %s — %s" % [_defense_target_name(target_id), _cost_description(repair_cost)], Callable(self, "_repair_defense_target").bind(target_id), Vector2(0, 38))
			repair_button.disabled = not _can_afford_cost(repair_cost)
	if has_defenses:
		parent.add_child(_make_label("الإصلاح يعيد 35% من المتانة في كل مرة. القطعة المنهارة تحتاج إصلاحًا قبل أن تستعيد حاجزها.", 11, Color(0.79, 0.88, 0.77)))

func _broken_wall_segments() -> Dictionary:
	var broken: Dictionary = {}
	for target_id in WALL_SEGMENT_IDS:
		broken[target_id] = int(defense_health.get(target_id, _defense_target_max_health(target_id))) <= 0
	return broken

func _add_fortification_segment_collision(target_id: String) -> void:
	if world_root == null or not is_instance_valid(world_root):
		return
	if int(defense_health.get(target_id, 0)) <= 0:
		return
	var body_name := "FortificationCollider_" + target_id
	if world_root.get_node_or_null(body_name) != null:
		var existing := world_root.get_node(body_name) as StaticBody2D
		existing.set_deferred("collision_layer", 1)
		existing.visible = true
		return
	match target_id:
		"wall_north":
			_add_solid_rect(Vector2(768, 145), Vector2(1260, 24), body_name)
		"wall_west":
			_add_solid_rect(Vector2(120, 520), Vector2(24, 740), body_name)
		"wall_east":
			_add_solid_rect(Vector2(1416, 520), Vector2(24, 740), body_name)
		"wall_south_west":
			_add_solid_rect(Vector2(390, 900), Vector2(540, 24), body_name)
		"wall_south_east":
			_add_solid_rect(Vector2(1146, 900), Vector2(540, 24), body_name)

func _add_world_collisions(area_name: String) -> void:
	_add_solid_rect(Vector2(MAP_WIDTH * TILE_SIZE * 0.5, 36), Vector2(MAP_WIDTH * TILE_SIZE, 64))
	_add_solid_rect(Vector2(MAP_WIDTH * TILE_SIZE * 0.5, MAP_HEIGHT * TILE_SIZE - 36), Vector2(MAP_WIDTH * TILE_SIZE, 64))
	_add_solid_rect(Vector2(36, MAP_HEIGHT * TILE_SIZE * 0.5), Vector2(64, MAP_HEIGHT * TILE_SIZE))
	_add_solid_rect(Vector2(MAP_WIDTH * TILE_SIZE - 36, MAP_HEIGHT * TILE_SIZE * 0.5), Vector2(64, MAP_HEIGHT * TILE_SIZE))
	if area_name == "village":
		for building_id in BUILDING_IDS:
			if _building_level(building_id) > 0 and building_id != "walls":
				var building_position: Vector2 = BUILDING_POSITIONS[building_id]
				_add_solid_rect(building_position + Vector2(0, -10), Vector2(112, 58))
		if _building_level("walls") > 0:
			_add_fortification_collisions()
		return
	# Collision strips match the broken wall tiles painted above and preserve
	# the intended openings for the player and enemies.
	_add_solid_rect(Vector2(480, 400), Vector2(64, 32))
	_add_solid_rect(Vector2(624, 400), Vector2(96, 32))
	_add_solid_rect(Vector2(688, 432), Vector2(32, 96))
	_add_solid_rect(Vector2(688, 576), Vector2(32, 64))
	_add_solid_rect(Vector2(992, 720), Vector2(128, 32))
	_add_solid_rect(Vector2(1136, 720), Vector2(96, 32))
	_add_solid_rect(Vector2(1168, 256), Vector2(32, 192))
	if area_name == "forest":
		_add_solid_rect(Vector2(848, 272), Vector2(160, 96))
	elif area_name == "dungeon":
		_add_solid_rect(Vector2(768, 624), Vector2(128, 96))
	elif area_name == "highlands":
		_add_solid_rect(Vector2(944, 256), Vector2(160, 128))
		_add_solid_rect(Vector2(288, 720), Vector2(128, 96))

func _add_solid_rect(center: Vector2, size: Vector2, body_name: String = "") -> void:
	var body := StaticBody2D.new()
	if body_name != "":
		body.name = body_name
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = center
	var shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = size
	shape.shape = rectangle
	body.add_child(shape)
	world_root.add_child(body)
func _add_village_characters() -> void:
	_add_village_architecture()

	# A new camp has only a route guide and a builder.
	_add_npc("Mage4_without_shadow.png", Vector2(700, 760), "دليل الأطلال", Vector2(64, 52), 1.25, "guide")
	_add_npc("Citizen1_Walk_without_shadow.png", Vector2(860, 760), "بنّاء القرية", Vector2(32, 32), 1.5, "builder")

	if _building_level("house") >= 1:
		_add_npc("Mage1_without_shadow.png", Vector2(300, 680), "التاجر الحكيم", Vector2(64, 52), 1.25, "merchant")
		_ensure_service_npc("herbalist", "Citizen1_Walk_without_shadow.png", Vector2(340, 840), "جامع الأعشاب")
	if _building_level("house") >= 2:
		_add_npc("Mage2_without_shadow.png", Vector2(540, 680), "معلمة السحر", Vector2(64, 52), 1.25, "trainer")
		_add_npc("Mage3_without_shadow.png", Vector2(780, 680), "حارسة الشفاء", Vector2(64, 52), 1.25, "healer")
	if _building_level("walls") >= 1:
		_ensure_service_npc("guard", "Fighter2_Walk_without_shadow.png", Vector2(180, 840), "حارس القرية")
	if _building_level("guild") >= 1:
		_ensure_service_npc("adventurer", "Fighter2_Walk_without_shadow.png", Vector2(500, 840), "المغامر العائد")
		_ensure_service_npc("guild_master", "Fighter2_Walk_without_shadow.png", Vector2(660, 840), "رئيس النقابة")
	if _building_level("market") >= 1:
		_ensure_service_npc("market_vendor", "Citizen1_Walk_without_shadow.png", Vector2(820, 840), "تاجر السوق")
	if _building_level("warehouse") >= 1:
		_ensure_service_npc("warehouse_keeper", "Citizen1_Walk_without_shadow.png", Vector2(980, 840), "أمين المخزن")
	if _building_level("smithy") >= 1:
		_ensure_blacksmith_npc()
	if _building_level("barracks") >= 1:
		_ensure_service_npc("barracks_captain", "Fighter2_Walk_without_shadow.png", Vector2(1300, 840), "قائد الثكنة")

	_add_house_residents()
	_refresh_village_workers()
	_add_portal_marker(Vector2(780, 955), "ميدان القرية")

func _add_village_architecture() -> void:
	var old_decor := world_root.get_node_or_null("VillageDecorations")
	if old_decor != null:
		old_decor.free()
	village_decor_root = Node2D.new()
	village_decor_root.name = "VillageDecorations"
	world_root.add_child(village_decor_root)

	# A new camp is a clearing; decorations appear as the settlement grows.
	_add_village_sprite_prop("res://assets/world-packs/pixel-village-cc0/decor/tree_round.png", Vector2(190, 440), 1.35, 2)
	_add_village_sprite_prop("res://assets/world-packs/pixel-village-cc0/decor/tree_round.png", Vector2(1340, 440), 1.35, 2)
	if _building_level("house") >= 1:
		_add_village_sprite_prop("res://assets/world-packs/pixel-village-cc0/decor/well.png", Vector2(780, 415), 0.90, 3)
	if _settlement_stage() >= 1:
		_add_village_sprite_prop("res://assets/world-packs/pixel-village-cc0/decor/bench.png", Vector2(210, 760), 0.90, 3)
	if _building_level("walls") >= 2:
		var flags_path := "res://assets/village/Flags_animation.png"
		if ResourceLoader.exists(flags_path):
			var flags: Texture2D = load(flags_path)
			_add_atlas_prop(flags, Rect2(0, 0, 48, 48), Vector2(260, 230), 1.0, 3)
			_add_atlas_prop(flags, Rect2(0, 0, 48, 48), Vector2(780, 230), 1.0, 3)
			_add_atlas_prop(flags, Rect2(0, 0, 48, 48), Vector2(1300, 230), 1.0, 3)
	_refresh_village_buildings()

func _add_village_sprite_prop(texture_path: String, world_position: Vector2, scale_value: float, draw_layer: int) -> void:
	if not ResourceLoader.exists(texture_path):
		return
	var decoration := Sprite2D.new()
	decoration.texture = load(texture_path) as Texture2D
	decoration.position = world_position
	decoration.scale = Vector2.ONE * scale_value
	decoration.z_index = draw_layer
	decoration.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if village_decor_root != null and is_instance_valid(village_decor_root):
		village_decor_root.add_child(decoration)
	else:
		world_root.add_child(decoration)

func _add_atlas_prop(texture: Texture2D, region: Rect2, world_position: Vector2, scale_value: float, draw_layer: int) -> void:
	var atlas := AtlasTexture.new()
	atlas.atlas = texture
	atlas.region = region
	var prop := Sprite2D.new()
	prop.texture = atlas
	prop.position = world_position
	prop.scale = Vector2.ONE * scale_value
	prop.z_index = draw_layer
	prop.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if village_decor_root != null and is_instance_valid(village_decor_root):
		village_decor_root.add_child(prop)
	else:
		world_root.add_child(prop)

func _add_npc(file_name: String, world_position: Vector2, title: String, cell_size: Vector2, scale_value: float, npc_id: String = "") -> void:
	var path := "res://assets/npcs/" + file_name
	if not ResourceLoader.exists(path):
		return
	var texture: Texture2D = load(path)
	var atlas := AtlasTexture.new()
	atlas.atlas = texture
	atlas.region = Rect2(0, 0, cell_size.x, cell_size.y)
	var actor := Sprite2D.new()
	actor.texture = atlas
	actor.position = world_position
	actor.scale = Vector2.ONE * scale_value
	actor.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	actor.z_index = 3
	world_root.add_child(actor)
	if npc_id != "":
		npc_interactions.append({"id": npc_id, "position": world_position})
	var label := Label.new()
	label.text = title
	label.position = world_position + Vector2(-70, -64)
	label.size = Vector2(140, 20)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 12)
	label.add_theme_color_override("font_color", Color(1.0, 0.91, 0.67))
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 2)
	world_root.add_child(label)

func _add_dungeon_props() -> void:
	_add_npc("Mage4_without_shadow.png", Vector2(250, 600), "روح الدليل", Vector2(64, 52), 1.2)

func _add_frostland_props() -> void:
	var atlas_path := "res://assets/world-packs/voxel-dungeon/props/atlas.png"
	if not ResourceLoader.exists(atlas_path):
		return
	var props_atlas := load(atlas_path) as Texture2D
	if props_atlas == null:
		return
	for point in [Vector2(390, 420), Vector2(610, 260), Vector2(980, 760), Vector2(1240, 620), Vector2(1320, 930), Vector2(500, 900)]:
		var crystal_texture := AtlasTexture.new()
		crystal_texture.atlas = props_atlas
		crystal_texture.region = Rect2(0, 1408, 64, 64)
		var crystal := Sprite2D.new()
		crystal.texture = crystal_texture
		crystal.position = point
		crystal.scale = Vector2.ONE * 1.25
		crystal.modulate = Color(0.68, 0.88, 1.0, 1.0)
		crystal.z_index = 2
		crystal.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		world_root.add_child(crystal)
	var altar_texture := AtlasTexture.new()
	altar_texture.atlas = props_atlas
	altar_texture.region = Rect2(0, 512, 64, 64)
	var altar := Sprite2D.new()
	altar.texture = altar_texture
	altar.position = Vector2(760, 510)
	altar.scale = Vector2.ONE * 1.35
	altar.modulate = Color(0.66, 0.86, 1.0, 1.0)
	altar.z_index = 2
	altar.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	world_root.add_child(altar)

func _add_portal_marker(world_position: Vector2, title: String) -> void:
	var marker := Node2D.new()
	marker.position = world_position
	marker.z_index = 4
	world_root.add_child(marker)
	var ring := Polygon2D.new()
	var points := PackedVector2Array()
	for i in range(32):
		var angle := TAU * float(i) / 32.0
		points.append(Vector2(cos(angle), sin(angle)) * 27.0)
	ring.polygon = points
	ring.color = Color(0.24, 0.83, 0.72, 0.42)
	marker.add_child(ring)
	var inner := Polygon2D.new()
	var inner_points := PackedVector2Array()
	for i in range(32):
		var angle := TAU * float(i) / 32.0
		inner_points.append(Vector2(cos(angle), sin(angle)) * 17.0)
	inner.polygon = inner_points
	inner.color = Color(0.06, 0.11, 0.12, 0.85)
	marker.add_child(inner)
	var label := Label.new()
	label.text = title
	label.position = Vector2(-90, -55)
	label.size = Vector2(180, 24)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_color", Color(0.63, 1.0, 0.87))
	marker.add_child(label)

func _spawn_enemy(creature_id: String, pack_id: String, world_position: Vector2, enemy_level: int, boss: bool = false, counts_for_quest: bool = true, raid_enemy: bool = false) -> void:
	var enemy := ENEMY_SCENE.instantiate() as AdventureEnemy
	enemy.add_to_group("hostile")
	world_root.add_child(enemy)
	enemy.position = world_position
	enemy.configure(creature_id, pack_id, player, enemy_level, boss)
	enemy.is_village_raider = raid_enemy
	if raid_enemy:
		enemy.aggro_range = maxf(enemy.aggro_range, 560.0)
		enemy.attack_range = maxf(enemy.attack_range, 120.0)
		enemy.leash_range = 900.0
	enemy.defeated.connect(_on_enemy_defeated.bind(creature_id, pack_id, world_position, enemy_level, boss, current_area, counts_for_quest, raid_enemy))
	enemies.append(enemy)

func _spawn_pickup(resource_id: String, amount: int, world_position: Vector2, respawn_delay: float = 0.0) -> AdventurePickup:
	var pickup: AdventurePickup = PICKUP_SCRIPT.new()
	pickup.configure(resource_id, amount, respawn_delay)
	pickup.position = world_position
	pickup.collected.connect(_on_pickup_collected)
	world_root.add_child(pickup)
	return pickup

func _spawn_world_trap(world_position: Vector2, trap_level: int) -> void:
	var trap: Area2D = TRAP_SCRIPT.new()
	trap.call("configure", trap_level)
	trap.position = world_position
	world_root.add_child(trap)

func _spawn_world_resources(area_name: String) -> void:
	if area_name == "village":
		return
	if area_name == "forest":
		_spawn_pickup("wood", 2, Vector2(720, 350), 85.0)
		_spawn_pickup("wood", 3, Vector2(1010, 850), 95.0)
		_spawn_pickup("herbs", 2, Vector2(520, 875), 65.0)
		_spawn_pickup("herbs", 2, Vector2(1185, 500), 65.0)
		_spawn_pickup("herbs", 1, Vector2(360, 880), 65.0)
		_spawn_pickup("ore", 2, Vector2(1295, 690), 110.0)
		_spawn_pickup("crystals", 1, Vector2(760, 260), 120.0)
		_spawn_pickup("crystals", 1, Vector2(940, 260), 120.0)
		_spawn_pickup("wood", 2, Vector2(390, 930), 85.0)
		_spawn_pickup("wood", 3, Vector2(1120, 720), 95.0)
		_spawn_pickup("stone", 3, Vector2(850, 360), 105.0)
		_spawn_pickup("stone", 3, Vector2(1240, 890), 105.0)
		_spawn_pickup("herbs", 2, Vector2(900, 930), 65.0)
		_spawn_pickup("ore", 2, Vector2(1370, 500), 110.0)
		_spawn_pickup("health_potion", 1, Vector2(650, 740), 150.0)
		_spawn_pickup("mana_potion", 1, Vector2(1060, 420), 150.0)
		_spawn_pickup("chest", 65, Vector2(1430, 930))
	elif area_name == "highlands":
		_spawn_pickup("crystals", 3, Vector2(520, 350), 125.0)
		_spawn_pickup("crystals", 2, Vector2(1040, 820), 125.0)
		_spawn_pickup("ore", 3, Vector2(700, 900), 115.0)
		_spawn_pickup("ore", 2, Vector2(1280, 500), 115.0)
		_spawn_pickup("herbs", 2, Vector2(430, 750), 80.0)
		_spawn_pickup("herbs", 3, Vector2(900, 300), 80.0)
		_spawn_pickup("stone", 4, Vector2(1120, 920), 110.0)
		_spawn_pickup("stone", 3, Vector2(760, 460), 110.0)
		_spawn_pickup("health_potion", 1, Vector2(350, 520), 160.0)
		_spawn_pickup("mana_potion", 1, Vector2(1160, 720), 160.0)
		_spawn_pickup("chest", 150, Vector2(1460, 420))
	else:
		_spawn_pickup("ore", 3, Vector2(480, 850), 110.0)
		_spawn_pickup("ore", 2, Vector2(850, 850), 110.0)
		_spawn_pickup("crystals", 2, Vector2(1080, 300), 125.0)
		_spawn_pickup("crystals", 1, Vector2(1320, 900), 125.0)
		_spawn_pickup("herbs", 2, Vector2(420, 430), 75.0)
		_spawn_pickup("ore", 2, Vector2(1180, 600), 110.0)
		_spawn_pickup("crystals", 2, Vector2(560, 260), 125.0)
		_spawn_pickup("crystals", 1, Vector2(920, 940), 125.0)
		_spawn_pickup("herbs", 2, Vector2(350, 760), 75.0)
		_spawn_pickup("herbs", 1, Vector2(1280, 350), 75.0)
		_spawn_pickup("wood", 2, Vector2(500, 500), 95.0)
		_spawn_pickup("stone", 4, Vector2(620, 500), 105.0)
		_spawn_pickup("stone", 3, Vector2(1160, 860), 105.0)
		_spawn_pickup("health_potion", 1, Vector2(760, 920), 150.0)
		_spawn_pickup("mana_potion", 1, Vector2(1380, 550), 150.0)
		_spawn_pickup("chest", 95, Vector2(1450, 420))

func _on_pickup_collected(resource_id: String, amount: int, pickup_position: Vector2) -> void:
	var received := amount
	match resource_id:
		"gold":
			gold += amount
		"wood":
			received = _deposit_resource("wood", amount + _building_level("lumbermill"))
		"stone":
			received = _deposit_resource("stone", amount + _building_level("quarry"))
		"herbs":
			received = _deposit_resource("herbs", amount)
			if side_quests_accepted.has("herbs"):
				side_quest_herbs += received
		"ore":
			received = _deposit_resource("ore", amount + _building_level("smithy"))
			if side_quests_accepted.has("ore"):
				side_quest_ore += received
		"crystals":
			received = _deposit_resource("crystals", amount)
		"health_potion":
			health_potions += amount
		"mana_potion":
			mana_potions += amount
		"chest":
			gold += amount
			var bonus_crystals := _deposit_resource("crystals", rng.randi_range(1, 3))
			var bonus_ore := _deposit_resource("ore", 1)
			_show_toast("صندوق كنز: ذهب +%d وبلورات +%d وحديد +%d" % [amount, bonus_crystals, bonus_ore])
			_save_game(false)
			_update_hud()
			return
	if resource_id in ["wood", "stone", "herbs", "ore", "crystals"] and received <= 0:
		if _stored_resource_units() >= _storage_capacity():
			production_storage_warning_shown = true
	_save_game(false)
	_update_hud
func _resource_arabic_name(resource_id: String) -> String:
	match resource_id:
		"gold": return "قطعة ذهب"
		"wood": return "خشب"
		"stone": return "حجر"
		"herbs": return "عشب"
		"ore": return "خام حديد"
		"crystals": return "بلورة"
		"health_potion": return "جرعة صحة"
		"mana_potion": return "جرعة مانا"
	return "غنيمة"

func _on_enemy_defeated(gold_reward: int, xp_reward: int, death_position: Vector2, creature_id: String, pack_id: String, spawn_position: Vector2, enemy_level: int, boss: bool, area_name: String, counts_for_quest: bool, raid_enemy: bool = false) -> void:
	experience += xp_reward + int(round(float(xp_reward) * float(_building_level("guild")) * 0.05))
	if area_name == "forest" and side_quests_accepted.has("hunt"):
		side_quest_kills += 1
	if counts_for_quest:
		enemies_defeated += 1
		if boss:
			bosses_defeated += 1
		if area_name == "dungeon" and enemies_defeated >= dungeon_quest_goal and bosses_defeated >= 3 and not frost_region_unlocked:
			frost_region_unlocked = true
			_show_toast("انفتحت البوابة القديمة! قمم الصقيع أصبحت متاحة")
	_spawn_pickup("gold", gold_reward, death_position + Vector2(0, -18))
	var loot_message := _drop_resources(creature_id, death_position)
	if boss:
		_spawn_pickup("health_potion", 1, death_position + Vector2(-24, -30))
		_spawn_pickup("crystals", 2, death_position + Vector2(24, -30))
		if rng.randf() < 0.60:
			_spawn_pickup("mana_potion", 1, death_position + Vector2(0, -42))
	var respawn_data := {
		"session": game_session_id,
		"area": area_name,
		"creature_id": creature_id,
		"pack_id": pack_id,
		"position": spawn_position,
		"level": enemy_level,
		"boss": boss
	}
	if not raid_enemy:
		_schedule_enemy_respawn(respawn_data, BOSS_RESPAWN_SECONDS if boss else NORMAL_RESPAWN_SECONDS)
	_check_level_up()
	_save_game(false)
	_update_hud()
	if loot_message != "" and not raid_enemy:
		_show_toast(loot_message)
	if current_area == "dungeon" and enemies_defeated >= dungeon_quest_goal and bosses_defeated >= 3:
		_show_panel("victory")
	elif current_area == "highlands" and not highlands_completed and enemies_defeated >= HIGHLANDS_QUEST_GOAL and bosses_defeated >= 2:
		highlands_completed = true
		_save_game(false)
		_show_panel("victory")

func _drop_resources(creature_id: String, death_position: Vector2) -> String:
	var drops: Dictionary = {}
	match creature_id:
		"moss_slime":
			drops["herbs"] = rng.randi_range(1, 2)
		"canopy_spider":
			drops["herbs"] = 1
			if rng.randf() < 0.30:
				drops["crystals"] = 1
		"oak_treant", "grove_watcher":
			drops["wood"] = rng.randi_range(2, 4)
			drops["herbs"] = 1
		"ruin_golem":
			drops["wood"] = rng.randi_range(3, 5)
			drops["stone"] = rng.randi_range(2, 4)
			drops["ore"] = rng.randi_range(2, 3)
			drops["crystals"] = rng.randi_range(1, 2)
		"grove_stag":
			drops["wood"] = rng.randi_range(1, 2)
			drops["herbs"] = rng.randi_range(1, 2)
		"goblin", "skeleton", "orc", "knight":
			drops["ore"] = rng.randi_range(1, 3)
		"orc_chieftain":
			drops["ore"] = rng.randi_range(4, 6)
			drops["crystals"] = 1
		"slime_green":
			drops["crystals"] = rng.randi_range(1, 2)
			if rng.randf() < 0.35:
				drops["herbs"] = 1
		"ghost", "bat":
			drops["crystals"] = rng.randi_range(1, 2)
		"golem":
			drops["stone"] = rng.randi_range(3, 6)
			drops["ore"] = rng.randi_range(3, 6)
			drops["crystals"] = rng.randi_range(2, 4)
		"golem_magma":
			drops["stone"] = rng.randi_range(5, 8)
			drops["ore"] = rng.randi_range(5, 8)
			drops["crystals"] = rng.randi_range(3, 5)
		"slime_blue":
			drops["crystals"] = rng.randi_range(2, 3)
			drops["herbs"] = 1
		"scorpion_red", "hobgoblin":
			drops["ore"] = rng.randi_range(2, 4)
		"mushroom_blue":
			drops["herbs"] = rng.randi_range(2, 3)
			drops["crystals"] = 1
		"mimic_gold":
			drops["gold"] = rng.randi_range(24, 42)
			drops["crystals"] = rng.randi_range(2, 4)
		"mage_frost":
			drops["crystals"] = rng.randi_range(3, 5)
			drops["herbs"] = rng.randi_range(1, 2)
		"dark_knight":
			drops["ore"] = rng.randi_range(4, 6)
			drops["crystals"] = rng.randi_range(2, 4)
	if rng.randf() < 0.12:
		drops["health_potion"] = 1
	if rng.randf() < 0.10:
		drops["mana_potion"] = 1
	for resource_id in drops.keys():
		var amount := int(drops[resource_id])
		_spawn_pickup(String(resource_id), amount, death_position + Vector2(rng.randf_range(-22.0, 22.0), rng.randf_range(-18.0, 18.0)))
	return "سقطت موارد! اجمعها من الأرض" if not drops.is_empty() else ""

func _schedule_enemy_respawn(respawn_data: Dictionary, wait_seconds: float) -> void:
	var timer := get_tree().create_timer(maxf(1.0, wait_seconds))
	timer.timeout.connect(_handle_enemy_respawn.bind(respawn_data))

func _handle_enemy_respawn(respawn_data: Dictionary) -> void:
	if int(respawn_data.get("session", -1)) != game_session_id:
		return
	var area_name := String(respawn_data.get("area", "forest"))
	# Re-entering an area rebuilds its standard spawn roster, so do not queue
	# an extra copy of an old enemy while that area is not active.
	if current_area != area_name or world_root == null or not is_instance_valid(world_root):
		return
	var spawn_position: Vector2 = respawn_data.get("position", Vector2.ZERO)
	if player != null and is_instance_valid(player) and player.global_position.distance_to(spawn_position) < RESPAWN_SAFE_DISTANCE:
		_schedule_enemy_respawn(respawn_data, 25.0)
		return
	_spawn_enemy(
		String(respawn_data.get("creature_id", "goblin")),
		String(respawn_data.get("pack_id", "voxel-dungeon")),
		spawn_position,
		int(respawn_data.get("level", 1)),
		bool(respawn_data.get("boss", false)),
		false
	)
	_show_toast("عاد أحد وحوش المنطقة إلى مكانه")

func _process_pending_respawns() -> void:
	if pending_respawns.is_empty():
		return
	var waiting: Array[Dictionary] = []
	for respawn_data in pending_respawns:
		if String(respawn_data.get("area", "")) == current_area:
			_handle_enemy_respawn(respawn_data)
		else:
			waiting.append(respawn_data)
	pending_respawns = waiting

func _check_level_up() -> void:
	var threshold := 45 + level * 35
	while experience >= threshold:
		experience -= threshold
		level += 1
		skill_points += 1
		bonus_attack += 2
		bonus_armor += 1
		if player != null and is_instance_valid(player):
			player.attack_power = 16 + bonus_attack
			player.armor = bonus_armor
			player.max_health += 12
			player.max_mana += 5
			player.restore_health(8)
			player.restore_mana(5)
			_spawn_visual_fx("level_up", player.global_position + Vector2(0, -24), 8, 0.09, 1.35)
			_show_toast("ارتفع مستواك! المستوى %d" % level)
		threshold = 45 + level * 35

func _spawn_visual_fx(effect_name: String, world_position: Vector2, frame_count: int, frame_duration: float, scale_value: float = 1.0) -> void:
	if world_root == null or not is_instance_valid(world_root) or frame_count <= 0:
		return
	var sheet_path := "res://assets/world-packs/voxel-dungeon/fx/sheets/" + effect_name + "_play.png"
	if not ResourceLoader.exists(sheet_path):
		return
	var texture: Texture2D = load(sheet_path)
	if texture == null or texture.get_width() % frame_count != 0:
		return
	var frame_width := float(texture.get_width()) / float(frame_count)
	var frames := SpriteFrames.new()
	frames.add_animation("play")
	frames.set_animation_loop("play", false)
	frames.set_animation_speed("play", 1.0 / maxf(0.03, frame_duration))
	for frame_index in range(frame_count):
		var atlas := AtlasTexture.new()
		atlas.atlas = texture
		atlas.region = Rect2(frame_width * float(frame_index), 0.0, frame_width, float(texture.get_height()))
		frames.add_frame("play", atlas, frame_duration)
	var effect := AnimatedSprite2D.new()
	effect.name = "FX_" + effect_name
	effect.sprite_frames = frames
	effect.animation = "play"
	effect.scale = Vector2.ONE * scale_value
	effect.z_index = 12
	effect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	world_root.add_child(effect)
	effect.global_position = world_position
	effect.animation_finished.connect(effect.queue_free)
	effect.play("play")

func _weapon_range() -> float:
	match equipped_weapon:
		"bow": return 285.0
		"spear": return 136.0
	return 92.0

func _weapon_damage() -> int:
	var weapon_level := int(weapon_levels.get(equipped_weapon, 1))
	match equipped_weapon:
		"bow": return maxi(5, player.attack_power - 3 + maxi(0, weapon_level - 1) * 4)
		"spear": return player.attack_power + 2 + maxi(0, weapon_level - 1) * 3
	return player.attack_power + maxi(0, weapon_level - 1) * 3

func _fire_player_arrow(enemy: AdventureEnemy, damage: int) -> void:
	if world_root == null or not is_instance_valid(enemy) or enemy.is_dead:
		return
	var start_position := player.global_position
	var end_position := enemy.global_position
	var travel := end_position - start_position
	if travel.length_squared() <= 0.001:
		return
	var arrow := Node2D.new()
	arrow.name = "PlayerArrow"
	arrow.z_index = 8
	world_root.add_child(arrow)
	arrow.global_position = start_position + travel.normalized() * 18.0
	arrow.rotation = travel.angle()
	var shaft := Line2D.new()
	shaft.points = PackedVector2Array([Vector2(-9, 0), Vector2(8, 0)])
	shaft.width = 2.3
	shaft.default_color = Color(0.58, 0.37, 0.17)
	arrow.add_child(shaft)
	var head := Polygon2D.new()
	head.polygon = PackedVector2Array([Vector2(12, 0), Vector2(5, -3.4), Vector2(5, 3.4)])
	head.color = Color(0.87, 0.90, 0.94)
	arrow.add_child(head)
	var tween := arrow.create_tween()
	var flight_time := clampf(travel.length() / 760.0, 0.12, 0.38)
	tween.tween_property(arrow, "global_position", end_position, flight_time)
	tween.finished.connect(func() -> void:
		if is_instance_valid(enemy) and not enemy.is_dead and enemy.global_position.distance_to(end_position) <= 54.0:
			_spawn_visual_fx("hit_spark", enemy.global_position, 5, 0.045, 1.08)
			enemy.take_damage(damage)
		if is_instance_valid(arrow):
			arrow.queue_free()
	)

func _on_player_attack() -> void:
	if player == null or not is_instance_valid(player):
		return
	var direction := Vector2.DOWN
	match player.facing:
		"up": direction = Vector2.UP
		"left": direction = Vector2.LEFT
		"right": direction = Vector2.RIGHT
	var closest_enemy: AdventureEnemy = null
	var closest_distance := _weapon_range()
	for enemy in enemies:
		if enemy == null or not is_instance_valid(enemy) or enemy.is_dead:
			continue
		var offset: Vector2 = enemy.global_position - player.global_position
		var distance := offset.length()
		var facing_dot := direction.dot(offset.normalized()) if distance > 0.001 else 1.0
		var facing_limit := -0.05 if equipped_weapon == "bow" else 0.08
		if distance <= closest_distance and facing_dot >= facing_limit:
			closest_distance = distance
			closest_enemy = enemy
	if closest_enemy == null:
		return
	var damage := _weapon_damage()
	if equipped_weapon == "bow":
		if arrows <= 0:
			_show_toast("انتهت السهام! اصنع حزمة جديدة عند الحداد.")
			return
		arrows -= 1
		_fire_player_arrow(closest_enemy, damage)
		_save_game(false)
		_update_hud()
		return
	_spawn_visual_fx("slash", closest_enemy.global_position, 4, 0.055, 1.15 if equipped_weapon == "sword" else 1.28)
	_spawn_visual_fx("hit_spark", closest_enemy.global_position, 5, 0.045, 1.10)
	closest_enemy.take_damage(damage)

func _on_companion_fallen(_companion_index: int) -> void:
	soldiers = maxi(0, soldiers - 1)
	_update_hud()
	_save_game(false)
	_show_toast("سقط أحد مقاتليك في المعركة. درّب بديلًا في الثكنة.")

func _on_player_died() -> void:
	_save_game()
	_show_panel("defeat")

func _apply_player_stats() -> void:
	player.attack_power = 16 + bonus_attack
	player.armor = bonus_armor + _armor_defense_for_tier(armor_tier)
	player.max_health = 150 + (level - 1) * 12
	player.max_mana = 60 + (level - 1) * 5
	player.health = mini(player.max_health, player.health if player.health > 0 else player.max_health)
	player.mana = mini(player.max_mana, player.mana if player.mana > 0 else player.max_mana)

func _build_user_interface() -> void:
	canvas = CanvasLayer.new()
	canvas.layer = 10
	add_child(canvas)
	hud_root = Control.new()
	hud_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud_root.mouse_filter = Control.MOUSE_FILTER_PASS
	canvas.add_child(hud_root)

	var top := PanelContainer.new()
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 8
	top.offset_top = 8
	top.offset_right = -8
	top.offset_bottom = 98
	top.add_theme_stylebox_override("panel", _panel_style(Color(0.07, 0.11, 0.10, 0.92), Color(0.55, 0.67, 0.48, 0.72)))
	hud_root.add_child(top)
	var top_content := VBoxContainer.new()
	top_content.add_theme_constant_override("separation", 2)
	top.add_child(top_content)

	var status_row := HBoxContainer.new()
	status_row.add_theme_constant_override("separation", 5)
	top_content.add_child(status_row)
	level_label = _make_label("م1", 11, Color(1.0, 0.86, 0.57))
	status_row.add_child(level_label)
	hp_label = _make_label("❤ 150/150", 11, Color(1.0, 0.78, 0.72))
	status_row.add_child(hp_label)
	mana_label = _make_label("✦ 60/60", 11, Color(0.66, 0.82, 1.0))
	status_row.add_child(mana_label)
	gold_label = _make_label("◈ 0", 11, Color(1.0, 0.86, 0.46))
	status_row.add_child(gold_label)
	resource_button = _add_ui_button(status_row, "موارد", Callable(self, "_toggle_resource_panel"), Vector2(60, 32))
	_add_ui_button(status_row, "Ⅱ", Callable(self, "_show_settings"), Vector2(34, 32))

	var action_row := HBoxContainer.new()
	action_row.add_theme_constant_override("separation", 5)
	top_content.add_child(action_row)
	_add_ui_button(action_row, "المتجر", Callable(self, "_show_shop"), Vector2(58, 32))
	_add_ui_button(action_row, "مهارات", Callable(self, "_show_skills"), Vector2(58, 32))
	_add_ui_button(action_row, "الحقيبة", Callable(self, "_show_inventory"), Vector2(54, 32))
	quest_label = _make_label("مهمة الغابة", 11, Color(0.84, 0.93, 0.79))
	quest_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	quest_label.clip_text = true
	action_row.add_child(quest_label)

	resource_panel = PanelContainer.new()
	resource_panel.name = "QuickResources"
	resource_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	resource_panel.offset_left = -218
	resource_panel.offset_top = 104
	resource_panel.offset_right = -8
	resource_panel.offset_bottom = 284
	resource_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.07, 0.12, 0.10, 0.97), Color(0.65, 0.76, 0.53, 0.92)))
	resource_panel.visible = false
	resource_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	hud_root.add_child(resource_panel)
	var resource_body := VBoxContainer.new()
	resource_body.add_theme_constant_override("separation", 4)
	resource_panel.add_child(resource_body)
	var resource_header := HBoxContainer.new()
	resource_body.add_child(resource_header)
	var resource_title := _make_label("مواردك", 14, Color(1.0, 0.86, 0.52))
	resource_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	resource_header.add_child(resource_title)
	_add_ui_button(resource_header, "×", Callable(self, "_toggle_resource_panel"), Vector2(30, 28))
	resource_summary_label = _make_label("خشب 0 | حجر 0\nحديد 0 | أعشاب 0\nبلورات 0 | سهام 0", 12, Color(0.91, 0.92, 0.82))
	resource_body.add_child(resource_summary_label)
	resource_capacity_label = _make_label("المخزن 0 / 120", 11, Color(0.77, 0.88, 0.76))
	resource_body.add_child(resource_capacity_label)

	toast_panel = PanelContainer.new()
	toast_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	toast_panel.offset_left = -160
	toast_panel.offset_top = 104
	toast_panel.offset_right = 160
	toast_panel.offset_bottom = 146
	toast_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.08, 0.14, 0.11, 0.95), Color(0.76, 0.67, 0.42, 0.88)))
	toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_panel.visible = false
	hud_root.add_child(toast_panel)
	toast_label = _make_label("", 12, Color(1.0, 0.92, 0.73))
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toast_panel.add_child(toast_label)

	stick_control = PanelContainer.new()
	stick_control.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	stick_control.offset_left = 18
	stick_control.offset_top = -158
	stick_control.offset_right = 166
	stick_control.offset_bottom = -14
	stick_control.add_theme_stylebox_override("panel", _panel_style(Color(0.08, 0.13, 0.11, 0.60), Color(0.73, 0.81, 0.59, 0.65)))
	stick_control.gui_input.connect(_on_stick_input)
	hud_root.add_child(stick_control)
	var stick_label := Label.new()
	stick_label.text = "اسحب للتحرك\n▲\n◀   ●   ▶\n▼"
	stick_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stick_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	stick_label.add_theme_font_size_override("font_size", 18)
	stick_label.add_theme_color_override("font_color", Color(0.92, 0.91, 0.79, 0.92))
	stick_control.add_child(stick_label)

	var actions := HBoxContainer.new()
	actions.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	actions.offset_left = -355
	actions.offset_top = -92
	actions.offset_right = -12
	actions.offset_bottom = -12
	actions.add_theme_constant_override("separation", 8)
	hud_root.add_child(actions)
	dash_button = _add_ui_button(actions, "اندفاع", Callable(self, "_cast_dash"), Vector2(76, 68))
	heal_button = _add_ui_button(actions, "شفاء", Callable(self, "_cast_heal"), Vector2(76, 68))
	fireball_button = _add_ui_button(actions, "نار", Callable(self, "_cast_fireball"), Vector2(76, 68))
	_add_ui_button(actions, "⚔ هجوم", Callable(self, "_attack_button"), Vector2(94, 68))

	portal_button = _add_ui_button(hud_root, "ادخل بوابة الزنزانة", Callable(self, "_enter_portal"), Vector2(220, 54))
	portal_button.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	portal_button.offset_left = -110
	portal_button.offset_right = 110
	portal_button.offset_top = -72
	portal_button.offset_bottom = -18
	portal_button.visible = false

	npc_interact_button = _add_ui_button(hud_root, "تحدث", Callable(self, "_interact_nearby_npc"), Vector2(150, 50))
	npc_interact_button.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	npc_interact_button.offset_left = -75
	npc_interact_button.offset_right = 75
	npc_interact_button.offset_top = -72
	npc_interact_button.offset_bottom = -14
	npc_interact_button.visible = false

	village_button = _add_ui_button(hud_root, "العودة إلى القرية", Callable(self, "_return_to_village"), Vector2(190, 48))
	village_button.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	village_button.offset_left = -95
	village_button.offset_right = 95
	village_button.offset_top = -132
	village_button.offset_bottom = -80
	village_button.visible = false
func _on_stick_input(event: InputEvent) -> void:
	if player == null or modal_root != null:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_set_stick_direction(event.position)
		else:
			player.virtual_direction = Vector2.ZERO
	elif event is InputEventScreenDrag:
		_set_stick_direction(event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_set_stick_direction(event.position)
		else:
			player.virtual_direction = Vector2.ZERO
	elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_set_stick_direction(event.position)

func _set_stick_direction(local_position: Vector2) -> void:
	var center := stick_control.size * 0.5
	player.virtual_direction = ((local_position - center) / 52.0).limit_length(1.0)

func _panel_style(background: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(12)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 7
	style.content_margin_bottom = 7
	return style

func _make_label(text_value: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text_value
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return label

func _add_ui_button(parent: Node, text_value: String, callback: Callable, button_size: Vector2) -> Button:
	var button := Button.new()
	button.text = text_value
	button.custom_minimum_size = button_size
	button.add_theme_font_size_override("font_size", 15)
	button.add_theme_color_override("font_color", Color(0.98, 0.94, 0.82))
	button.add_theme_stylebox_override("normal", _panel_style(Color(0.18, 0.29, 0.22, 0.96), Color(0.67, 0.72, 0.48)))
	button.add_theme_stylebox_override("hover", _panel_style(Color(0.28, 0.41, 0.29, 0.98), Color(0.87, 0.76, 0.48)))
	button.add_theme_stylebox_override("pressed", _panel_style(Color(0.38, 0.31, 0.19, 0.98), Color(0.92, 0.75, 0.43)))
	button.pressed.connect(callback)
	parent.add_child(button)
	return button

func _toggle_resource_panel() -> void:
	if resource_panel == null:
		return
	if modal_root != null:
		resource_panel.visible = false
		if resource_button != null:
			resource_button.text = "موارد"
		return
	resource_panel.visible = not resource_panel.visible
	if resource_button != null:
		resource_button.text = "إخفاء" if resource_panel.visible else "موارد"
func _save_game_with_feedback() -> void:
	if _save_game(false):
		_show_toast("تم حفظ تقدمك بنجاح")
	else:
		_show_toast("لم يكتمل الحفظ؛ راجع المساحة المتاحة")
func _show_panel(kind: String) -> void:
	if resource_panel != null:
		resource_panel.visible = false
	if resource_button != null:
		resource_button.text = "موارد"
	if modal_root != null and is_instance_valid(modal_root):
		modal_root.queue_free()
	modal_root = Control.new()
	modal_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal_root.mouse_filter = Control.MOUSE_FILTER_STOP
	canvas.add_child(modal_root)
	if world_root != null:
		world_root.process_mode = Node.PROCESS_MODE_DISABLED

	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.03, 0.025, 0.78)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal_root.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal_root.add_child(center)
	var panel := PanelContainer.new()
	var viewport_size := get_viewport_rect().size
	var panel_width := minf(450.0, viewport_size.x - 28.0)
	var desired_height := 510.0 if kind == "inventory" else 430.0
	var panel_height := minf(desired_height, viewport_size.y - 28.0)
	panel.custom_minimum_size = Vector2(maxf(300.0, panel_width), maxf(260.0, panel_height))
	panel.add_theme_stylebox_override("panel", _panel_style(Color(0.12, 0.19, 0.15, 0.99), Color(0.78, 0.65, 0.38)))
	center.add_child(panel)
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 9)
	scroll.add_child(body)

	var title_text := "حكاية الوادي"
	match kind:
		"home": title_text = "حكاية الوادي"
		"shop": title_text = "متجر التاجر"
		"market": title_text = "سوق سكان الوادي"
		"guild_shop": title_text = "متجر نقابة المغامرين"
		"warehouse": title_text = "المخزن المركزي"
		"barracks": title_text = "الثكنة العسكرية"
		"skills": title_text = "مدرسة المهارات"
		"inventory": title_text = "الحقيبة والمخزون"
		"settings": title_text = "الإعدادات والحفظ"
		"character": title_text = "شخصيات القرية"
		"quest": title_text = "دفتر المهام"
		"npc": title_text = _npc_title(active_npc_id)
		"buildings": title_text = "مخططات بناء القرية"
		"defeat": title_text = "سقط البطل"
		"victory": title_text = "انتصرت على زعماء الزنزانة!"
	body.add_child(_make_label(title_text, 25, Color(1.0, 0.84, 0.52)))
	var sub := _make_label(_panel_subtitle(kind), 13, Color(0.78, 0.85, 0.76))
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(sub)
	var line := HSeparator.new()
	body.add_child(line)

	match kind:
		"home":
			_add_ui_button(body, "ابدأ من الصفر", Callable(self, "_new_game"), Vector2(0, 48))
			var continue_button := _add_ui_button(body, "متابعة الرحلة المحفوظة", Callable(self, "_continue_game"), Vector2(0, 44))
			continue_button.disabled = not has_save
			_add_ui_button(body, "المتجر والمهارات", Callable(self, "_show_shop"), Vector2(0, 44))
			_add_ui_button(body, "شخصيات العالم", Callable(self, "_show_characters"), Vector2(0, 44))
			_add_ui_button(body, "الإعدادات", Callable(self, "_show_settings"), Vector2(0, 44))
		"shop":
			body.add_child(_make_label("ذهبك الحالي: %d ◈" % gold, 17, Color(1.0, 0.86, 0.48)))
			_add_ui_button(body, "جرعة صحة +55  —  25 ذهب", func(): _buy_item("health"), Vector2(0, 42))
			_add_ui_button(body, "جرعة مانا +35  —  20 ذهب", func(): _buy_item("mana"), Vector2(0, 42))
			_add_ui_button(body, "تقوية السيف +3 ضرر  —  70 ذهب", func(): _buy_item("sword"), Vector2(0, 42))
			_add_ui_button(body, "تقوية الدرع +2  —  60 ذهب", func(): _buy_item("armor"), Vector2(0, 42))
			_add_ui_button(body, "تعلم مهارة جديدة", Callable(self, "_show_skills"), Vector2(0, 42))
		"market":
			body.add_child(_make_label("السكان يشترون فائض مواردك ويدفعون لك ذهبًا. السعر لكل وحدة:", 14, Color(0.85, 0.91, 0.78)))
			_add_market_sell_action(body, "wood", "الخشب", 3)
			_add_market_sell_action(body, "stone", "الحجر", 2)
			_add_market_sell_action(body, "ore", "خام الحديد", 5)
			_add_market_sell_action(body, "herbs", "الأعشاب", 2)
			_add_market_sell_action(body, "crystals", "البلورات", 12)
		"guild_shop":
			body.add_child(_make_label("متجر النقابة لا يبيع الجرعات العادية؛ هنا توظيف مقاتلين وعتاد نادر.", 14, Color(0.82, 0.90, 1.0)))
			body.add_child(_make_label("المقاتلون الحاليون: %d / %d" % [soldiers, _soldier_capacity()], 15, Color(1.0, 0.86, 0.52)))
			_add_ui_button(body, "تجنيد مقاتل للرحلات", Callable(self, "_recruit_companion"), Vector2(0, 44))
			var rune_button := _add_ui_button(body, "شراء ختم القوة الدائم +3 هجوم — 200 ذهب و4 بلورات و6 حديد", Callable(self, "_buy_guild_rune"), Vector2(0, 48))
			rune_button.disabled = guild_rune_owned or not _can_afford_cost({"gold": 200, "crystals": 4, "ore": 6})
		"warehouse":
			body.add_child(_make_label("المخزن يجمع كل المواد التي تحتاجها للبناء والصناعة.", 14, Color(0.86, 0.90, 0.78)))
			body.add_child(_make_label("السعة: %d / %d وحدة" % [_stored_resource_units(), _storage_capacity()], 18, Color(1.0, 0.87, 0.54)))
			body.add_child(_make_label("خشب %d | حجر %d | حديد %d | أعشاب %d | بلورات %d" % [wood, stone, ore, herbs, crystals], 14, Color(0.88, 0.85, 0.75)))
			_add_ui_button(body, "إدارة المباني والعمال", Callable(self, "_open_buildings_panel"), Vector2(0, 42))
		"barracks":
			body.add_child(_make_label("قوة حراسة القرية: %d جندي. يرافقونك خارج القرية ويهاجمون الوحوش القريبة." % soldiers, 14, Color(0.82, 0.90, 1.0)))
			body.add_child(_make_label("العدد الحالي: %d / %d" % [soldiers, _soldier_capacity()], 16, Color(1.0, 0.86, 0.52)))
			_add_ui_button(body, "تجنيد جندي جديد", Callable(self, "_recruit_companion"), Vector2(0, 44))
			_add_ui_button(body, "متجر النقابة", Callable(self, "_open_guild_shop"), Vector2(0, 42))
		"skills":
			body.add_child(_make_label("نقاط المهارة: %d" % skill_points, 17, Color(0.78, 0.9, 1.0)))
			_add_skill_button(body, "fireball", "كرة النار", "تطلق ضربة سحرية بعيدة", 1, 0)
			_add_skill_button(body, "heal", "الشفاء", "تعيد 45 نقطة صحة", 2, 1)
			_add_skill_button(body, "dash", "الاندفاع", "سرعة مضاعفة لمدة قصيرة", 3, 1)
			_add_ui_button(body, "تحسين المهارات", Callable(self, "_show_skills"), Vector2(0, 38))
		"inventory":
			body.add_child(_make_label("السلاح المجهز: %s — المستوى %d" % [_weapon_name(equipped_weapon), int(weapon_levels.get(equipped_weapon, 1))], 14, Color(1.0, 0.86, 0.52)))
			body.add_child(_make_label("مدى الهجوم: %.0f — الضرر: %d" % [_weapon_range(), _weapon_damage()], 13, Color(0.82, 0.91, 1.0)))
			body.add_child(_make_label("الدرع المجهز: " + _armor_name(armor_tier) + " | الدفاع الإضافي: %d" % (bonus_armor + _armor_defense_for_tier(armor_tier)), 14, Color(0.77, 0.92, 1.0)))
			body.add_child(_make_label("جرعات الصحة: %d" % health_potions, 16, Color(1.0, 0.75, 0.68)))
			_add_ui_button(body, "استخدم جرعة صحة", Callable(self, "_use_health_potion"), Vector2(0, 38))
			body.add_child(_make_label("جرعات المانا: %d" % mana_potions, 16, Color(0.68, 0.82, 1.0)))
			body.add_child(_make_label("السهام: %d" % arrows, 15, Color(0.88, 0.86, 0.70)))
			if int(weapon_levels.get("bow", 0)) > 0:
				_add_ui_button(body, "صناعة 12 سهمًا — 5 خشب و3 حجر", Callable(self, "_craft_arrows"), Vector2(0, 38))
			_add_ui_button(body, "استخدم جرعة مانا", Callable(self, "_use_mana_potion"), Vector2(0, 38))
			body.add_child(_make_label("المواد: خشب %d | حجر %d | حديد %d | أعشاب %d | بلورات %d" % [wood, stone, ore, herbs, crystals], 13, Color(0.89, 0.84, 0.66)))
			body.add_child(_make_label("سعة المخزن: %d / %d" % [_stored_resource_units(), _storage_capacity()], 12, Color(0.79, 0.91, 0.81)))
			_add_ui_button(body, "اصنع جرعة صحة — 3 أعشاب", Callable(self, "_craft_health_potion"), Vector2(0, 38))
			_add_ui_button(body, "اصنع جرعة مانا — 2 بلورة", Callable(self, "_craft_mana_potion"), Vector2(0, 38))
			_add_ui_button(body, "طوّر السيف — 4 خام + 2 خشب", Callable(self, "_craft_sword_upgrade"), Vector2(0, 38))
			_add_ui_button(body, "معلومات البطل", Callable(self, "_show_characters"), Vector2(0, 38))
		"settings":
			_add_ui_button(body, "حفظ التقدم الآن", Callable(self, "_save_game_with_feedback"), Vector2(0, 46))
			var previous_save_button := _add_ui_button(body, "استعادة آخر رحلة محفوظة", Callable(self, "_restore_previous_save"), Vector2(0, 42))
			previous_save_button.disabled = _read_save_dictionary("user://savegame_previous.json").is_empty()
			_add_ui_button(body, "الصوت: " + ("مفعّل" if sound_enabled else "مغلق"), Callable(self, "_toggle_sound"), Vector2(0, 42))
			_add_ui_button(body, "المهام", Callable(self, "_show_quest"), Vector2(0, 42))
			_add_ui_button(body, "العودة إلى القائمة الرئيسية", Callable(self, "_show_home"), Vector2(0, 42))
		"character":
			body.add_child(_make_label("البطل: فارس السيف — المستوى %d" % level, 17, Color(1.0, 0.86, 0.54)))
			body.add_child(_make_label("قوة السيف: %d" % (16 + bonus_attack), 15, Color(0.92, 0.92, 0.84)))
			body.add_child(_make_label("الدفاع: %d" % (bonus_armor + _armor_defense_for_tier(armor_tier)), 15, Color(0.92, 0.92, 0.84)))
			body.add_child(_make_label("الدرع المرئي: " + _armor_name(armor_tier), 14, Color(0.77, 0.92, 1.0)))
			body.add_child(_make_label("الحياة القصوى: %d" % (150 + (level - 1) * 12), 15, Color(1.0, 0.75, 0.68)))
			body.add_child(_make_label("يظهر السكان والتجار والحراس تدريجيًا بعد بناء المنازل والمرافق. ابدأ بالدليل وبنّاء المخيم.", 14, Color(0.75, 0.9, 0.77)))
			_add_ui_button(body, "افتح المهارات", Callable(self, "_show_skills"), Vector2(0, 42))
		"quest":
			body.add_child(_make_label("الغابة: اهزم %d حارسًا وزعيم الأطلال، ثم افتح البوابة." % quest_goal, 16, Color(0.84, 0.95, 0.78)))
			body.add_child(_make_label("الزنزانة: اهزم جميع الحراس الـ%d والزعماء الثلاثة، ثم افتح قمم الصقيع." % dungeon_quest_goal, 14, Color(0.77, 0.85, 0.92)))
			body.add_child(_make_label("قمم الصقيع: اهزم %d حارسًا وزعيمين." % HIGHLANDS_QUEST_GOAL, 13, Color(0.68, 0.86, 1.0)))
			body.add_child(_make_label("مهام السكان: الصيد %d/5 | الأعشاب %d/4 | الخام %d/5" % [side_quest_kills, side_quest_herbs, side_quest_ore], 14, Color(0.97, 0.84, 0.59)))
			body.add_child(_make_label("المهام المقبولة: " + (", ".join(side_quests_accepted) if not side_quests_accepted.is_empty() else "لا توجد"), 13, Color(0.78, 0.88, 0.79)))
			_add_ui_button(body, "المتابعة", Callable(self, "_close_panel"), Vector2(0, 44))
		"npc":
			_add_npc_dialogue_actions(body)
		"buildings":
			_add_building_menu(body)
		"defeat":
			body.add_child(_make_label("سقطت في المعركة، لكن أغراضك ومستواك محفوظة. ستعود للقرية بصحة 65%.", 16, Color(0.92, 0.84, 0.75)))
			_add_ui_button(body, "العودة للقرية واستعادة الصحة", Callable(self, "_revive_at_village"), Vector2(0, 44))
			_add_ui_button(body, "القائمة الرئيسية", Callable(self, "_show_home"), Vector2(0, 44))
		"victory":
			body.add_child(_make_label("هزمت زعماء الزنزانة الثلاثة! حصلت على غنائمهم.", 16, Color(0.94, 0.85, 0.57)))
			_add_ui_button(body, "العودة إلى الغابة", Callable(self, "_return_to_forest"), Vector2(0, 44))
			_add_ui_button(body, "احفظ الفوز", Callable(self, "_save_game_with_feedback"), Vector2(0, 44))

	if kind not in ["home", "defeat", "victory"]:
		_add_ui_button(body, "إغلاق", Callable(self, "_close_panel"), Vector2(0, 40))

func _interact_nearby_npc() -> void:
	if nearby_npc_id == "":
		return
	active_npc_id = nearby_npc_id
	_show_panel("npc")

func _add_house_resident(resident_level: int) -> void:
	var positions := {
		1: Vector2(460, 760),
		2: Vector2(1050, 760),
		3: Vector2(1350, 760)
	}
	if resident_level < 1 or resident_level > 3:
		return
	var sheet_path := "res://assets/npcs/Citizen1_Walk_without_shadow.png"
	if not ResourceLoader.exists(sheet_path):
		return
	var atlas := AtlasTexture.new()
	atlas.atlas = load(sheet_path) as Texture2D
	atlas.region = Rect2(0, 0, 32, 32)
	var resident := Sprite2D.new()
	resident.texture = atlas
	resident.position = positions[resident_level]
	resident.scale = Vector2.ONE * 1.1
	resident.z_index = 3
	resident.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	world_root.add_child(resident)

func _add_house_residents() -> void:
	for resident_level in range(1, _building_level("house") + 1):
		_add_house_resident(resident_level)

func _settlement_built_count() -> int:
	var built_count := 0
	for building_id in BUILDING_IDS:
		if _building_level(building_id) > 0:
			built_count += 1
	return built_count

func _settlement_stage() -> int:
	var built_count := _settlement_built_count()
	if _building_level("house") >= 3 and _building_level("walls") >= 3 and _building_level("guild") >= 2 and _building_level("barracks") >= 2 and built_count >= 9:
		return 3
	if _building_level("house") >= 2 and _building_level("walls") >= 1 and built_count >= 6:
		return 2
	if _building_level("house") >= 1 and built_count >= 3:
		return 1
	return 0

func _settlement_stage_name() -> String:
	match _settlement_stage():
		0: return "مخيم"
		1: return "قرية"
		2: return "بلدة"
		_: return "مملكة"

func _settlement_next_goal() -> String:
	match _settlement_stage():
		0:
			return "البداية: اجمع 10 خشب و4 حجر و35 ذهب، ثم ابنِ أول بيت."
		1:
			return "هدف القرية: ابنِ 3 مبانٍ، ثم طوّر البيت إلى 2 وابنِ 6 مبانٍ والسور الأول."
		2:
			return "هدف المملكة: البيت 3، السور 3، النقابة 2، الثكنة 2، وتسعة مبانٍ مشيّدة."
		_:
			return "أصبحت مملكة الوادي قائمة. واصل ترقية المباني والعمال والحامية."

func _building_level(building_id: String) -> int:
	return int(village_buildings.get(building_id, 0))

func _building_name(building_id: String) -> String:
	match building_id:
		"house": return "بيت جديد"
		"lumbermill": return "منشرة الأخشاب"
		"quarry": return "مقلع الحجارة"
		"smithy": return "الحدادة"
		"guild": return "نقابة المغامرين"
		"stone_mine": return "منجم الحجر"
		"iron_mine": return "منجم الحديد"
		"warehouse": return "المخزن المركزي"
		"barracks": return "الثكنة العسكرية"
		"market": return "سوق السكان"
		"walls": return "سور القرية"
		"arrow_tower": return "برج السهام"
		"mage_tower": return "برج السحرة"
	return "مبنى"

func _refresh_village_buildings() -> void:
	if world_root == null or not is_instance_valid(world_root):
		return
	var old_container := world_root.get_node_or_null("VillageBuildVisuals")
	if old_container != null:
		old_container.free()
	var container := Node2D.new()
	container.name = "VillageBuildVisuals"
	world_root.add_child(container)
	for building_id in BUILDING_IDS:
		var current_level := _building_level(building_id)
		var position: Vector2 = BUILDING_POSITIONS[building_id]
		var visual: Node2D
		if building_id in DEFENSE_BUILDING_IDS and current_level > 0:
			var tower_health := int(defense_health.get(building_id, _defense_target_max_health(building_id)))
			visual = DEFENSE_TOWER_SCRIPT.new()
			visual.call("configure", building_id, current_level, tower_health)
			visual.connect("health_changed", Callable(self, "_on_defense_target_health_changed"))
		else:
			visual = VILLAGE_BUILDING_SCRIPT.new()
			visual.call("configure", building_id, current_level)
		visual.name = "Building_" + building_id
		visual.position = position
		visual.z_index = 3 if building_id in DEFENSE_BUILDING_IDS else 2
		container.add_child(visual)
		var label := Label.new()
		label.text = _building_name(building_id) + (" — مخطط" if current_level == 0 else " — مستوى %d" % current_level)
		label.position = position + Vector2(-82, 30)
		label.size = Vector2(164, 22)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", 11)
		label.add_theme_color_override("font_color", Color(1.0, 0.91, 0.68))
		label.add_theme_color_override("font_shadow_color", Color(0.02, 0.03, 0.02, 0.95))
		label.add_theme_constant_override("shadow_offset_x", 1)
		label.add_theme_constant_override("shadow_offset_y", 2)
		label.z_index = 7
		container.add_child(label)
	var old_fortifications := world_root.get_node_or_null("VillageFortifications")
	if old_fortifications != null:
		old_fortifications.free()
	for target_id in WALL_SEGMENT_IDS:
		var old_target := world_root.get_node_or_null("DefenseTarget_" + target_id)
		if old_target != null:
			old_target.free()
	if _building_level("walls") > 0:
		var fortifications: Node2D = FORTIFICATION_SCRIPT.new()
		fortifications.name = "VillageFortifications"
		fortifications.call("configure", _building_level("walls"), _broken_wall_segments())
		fortifications.z_index = 1
		world_root.add_child(fortifications)
		for target_id in WALL_SEGMENT_IDS:
			var target_health := int(defense_health.get(target_id, _defense_target_max_health(target_id)))
			var target_maximum := _defense_target_max_health(target_id)
			var target_node: Node2D = DEFENSE_TARGET_SCRIPT.new()
			target_node.name = "DefenseTarget_" + target_id
			target_node.call("configure", target_id, target_maximum, target_health)
			target_node.position = _wall_target_position(target_id)
			target_node.connect("health_changed", Callable(self, "_on_defense_target_health_changed"))
			target_node.z_index = 9
			world_root.add_child(target_node)

func _wall_target_position(target_id: String) -> Vector2:
	match target_id:
		"wall_north": return Vector2(768, 108)
		"wall_west": return Vector2(88, 520)
		"wall_east": return Vector2(1448, 520)
		"wall_south_west": return Vector2(390, 930)
		"wall_south_east": return Vector2(1146, 930)
	return Vector2(780, 900)
func _ensure_blacksmith_npc() -> void:
	_ensure_service_npc("blacksmith", "Fighter2_Walk_without_shadow.png", Vector2(1140, 840), "حداد القرية")

func _ensure_service_npc(npc_id: String, file_name: String, position: Vector2, title: String, cell_size: Vector2 = Vector2(32, 32), scale_value: float = 1.5) -> void:
	for npc_data in npc_interactions:
		if String(npc_data.get("id", "")) == npc_id:
			return
	_add_npc(file_name, position, title, cell_size, scale_value, npc_id)

func _open_buildings_panel() -> void:
	_show_panel("buildings")

func _building_cost(building_id: String, next_level: int) -> Dictionary:
	match building_id:
		"house":
			match next_level:
				1: return {"wood": 10, "stone": 4, "gold": 35}
				2: return {"wood": 18, "stone": 10, "ore": 2, "gold": 80}
				3: return {"wood": 28, "stone": 18, "ore": 6, "gold": 150}
		"lumbermill":
			match next_level:
				1: return {"wood": 12, "stone": 6, "ore": 2, "gold": 45}
				2: return {"wood": 20, "stone": 12, "ore": 5, "gold": 100}
				3: return {"wood": 32, "stone": 22, "ore": 10, "crystals": 2, "gold": 180}
		"quarry":
			match next_level:
				1: return {"wood": 8, "stone": 8, "ore": 2, "gold": 40}
				2: return {"wood": 16, "stone": 18, "ore": 6, "gold": 100}
				3: return {"wood": 26, "stone": 30, "ore": 12, "crystals": 2, "gold": 190}
		"smithy":
			match next_level:
				1: return {"wood": 10, "stone": 12, "ore": 6, "gold": 80}
				2: return {"wood": 20, "stone": 22, "ore": 12, "crystals": 2, "gold": 170}
				3: return {"wood": 30, "stone": 30, "ore": 20, "crystals": 5, "gold": 290}
		"guild":
			match next_level:
				1: return {"wood": 16, "stone": 10, "ore": 4, "gold": 100}
				2: return {"wood": 26, "stone": 20, "ore": 10, "crystals": 2, "gold": 210}
				3: return {"wood": 36, "stone": 30, "ore": 16, "crystals": 5, "gold": 340}
		"stone_mine":
			match next_level:
				1: return {"wood": 14, "stone": 8, "ore": 2, "gold": 70}
				2: return {"wood": 24, "stone": 16, "ore": 6, "gold": 140}
				3: return {"wood": 38, "stone": 28, "ore": 10, "crystals": 2, "gold": 250}
		"iron_mine":
			match next_level:
				1: return {"wood": 16, "stone": 14, "ore": 3, "gold": 100}
				2: return {"wood": 28, "stone": 24, "ore": 8, "crystals": 1, "gold": 210}
				3: return {"wood": 42, "stone": 38, "ore": 14, "crystals": 4, "gold": 340}
		"warehouse":
			match next_level:
				1: return {"wood": 14, "stone": 10, "ore": 2, "gold": 65}
				2: return {"wood": 25, "stone": 22, "ore": 5, "gold": 140}
				3: return {"wood": 38, "stone": 32, "ore": 10, "crystals": 2, "gold": 260}
		"barracks":
			match next_level:
				1: return {"wood": 20, "stone": 16, "ore": 6, "gold": 130}
				2: return {"wood": 32, "stone": 28, "ore": 12, "crystals": 2, "gold": 260}
				3: return {"wood": 48, "stone": 42, "ore": 18, "crystals": 4, "gold": 420}
		"market":
			match next_level:
				1: return {"wood": 18, "stone": 10, "ore": 3, "gold": 95}
				2: return {"wood": 28, "stone": 18, "ore": 8, "gold": 190}
				3: return {"wood": 42, "stone": 30, "ore": 14, "crystals": 2, "gold": 320}
		"walls":
			match next_level:
				1: return {"wood": 22, "stone": 24, "gold": 125}
				2: return {"wood": 35, "stone": 42, "ore": 10, "gold": 260}
				3: return {"wood": 50, "stone": 60, "ore": 18, "crystals": 3, "gold": 450}
		"arrow_tower":
			match next_level:
				1: return {"wood": 18, "stone": 14, "ore": 2, "gold": 90}
				2: return {"wood": 28, "stone": 24, "ore": 7, "gold": 170}
				3: return {"wood": 42, "stone": 38, "ore": 14, "crystals": 2, "gold": 290}
		"mage_tower":
			match next_level:
				1: return {"wood": 20, "stone": 18, "ore": 7, "crystals": 3, "gold": 185}
				2: return {"wood": 30, "stone": 28, "ore": 12, "crystals": 5, "gold": 310}
				3: return {"wood": 44, "stone": 42, "ore": 18, "crystals": 9, "gold": 480}
	return {}

func _resource_amount(resource_id: String) -> int:
	match resource_id:
		"wood": return wood
		"stone": return stone
		"ore": return ore
		"herbs": return herbs
		"crystals": return crystals
		"gold": return gold
	return 0

func _cost_description(cost: Dictionary) -> String:
	var labels := PackedStringArray()
	for resource_id in ["wood", "stone", "ore", "crystals", "gold"]:
		if cost.has(resource_id):
			var resource_name := "ذهب" if resource_id == "gold" else ("خشب" if resource_id == "wood" else ("حجر" if resource_id == "stone" else ("حديد" if resource_id == "ore" else "بلورات")))
			labels.append("%d %s" % [int(cost[resource_id]), resource_name])
	return " / ".join(labels)

func _can_afford_cost(cost: Dictionary) -> bool:
	for resource_id in cost.keys():
		if _resource_amount(String(resource_id)) < int(cost[resource_id]):
			return false
	return true

func _pay_cost(cost: Dictionary) -> void:
	for resource_id in cost.keys():
		var key := String(resource_id)
		var amount := int(cost[resource_id])
		match key:
			"wood": wood -= amount
			"stone": stone -= amount
			"ore": ore -= amount
			"crystals": crystals -= amount
			"gold": gold -= amount

func _building_unlock_reason(building_id: String, next_level: int) -> String:
	if building_id == "house" and next_level == 2 and _settlement_stage() < 1:
		return "يتطلب رتبة قرية: ابنِ البيت الأول ومبنيين آخرين"
	if building_id == "house" and next_level == 3 and _settlement_stage() < 2:
		return "يتطلب رتبة بلدة قبل توسعة البيت الأخيرة"
	if building_id == "walls" and next_level >= 2 and _settlement_stage() < 2:
		return "يتطلب رتبة بلدة قبل ترقية السور إلى هذا المستوى"
	if building_id == "guild" and next_level >= 2 and _settlement_stage() < 1:
		return "يتطلب رتبة قرية قبل توسعة النقابة"
	if building_id == "barracks" and next_level >= 2 and _settlement_stage() < 2:
		return "يتطلب رتبة بلدة قبل توسعة الثكنة"
	if building_id == "smithy" and _building_level("quarry") < next_level:
		return "يتطلب مقلع الحجارة مستوى %d" % next_level
	if building_id == "iron_mine" and _building_level("quarry") < 1:
		return "يتطلب مقلع الحجارة مستوى 1"
	if building_id == "guild":
		if _building_level("smithy") < 1:
			return "يتطلب بناء الحدادة أولاً"
		if next_level == 2 and level < 3:
			return "يتطلب مستوى بطل 3"
		if next_level == 3 and level < 5:
			return "يتطلب مستوى بطل 5"
	if building_id == "barracks" and _building_level("guild") < 1:
		return "يتطلب بناء نقابة المغامرين أولاً"
	if building_id == "walls" and _building_level("barracks") < 1:
		return "يتطلب بناء الثكنة العسكرية أولاً"
	if building_id == "arrow_tower" and _building_level("walls") < 1:
		return "يتطلب بناء السور أولاً"
	if building_id == "mage_tower":
		if _building_level("arrow_tower") < 1:
			return "يتطلب بناء برج السهام أولاً"
		if _building_level("guild") < 1:
			return "يتطلب بناء نقابة المغامرين أولاً"
	if building_id == "market" and _building_level("house") < 1:
		return "يتطلب بناء بيت واحد للسكان أولاً"
	return ""

func _add_building_menu(parent: VBoxContainer) -> void:
	parent.add_child(_make_label("رتبة المستوطنة: " + _settlement_stage_name() + " — مبانٍ مشيّدة %d / %d" % [_settlement_built_count(), BUILDING_IDS.size()], 16, Color(1.0, 0.86, 0.52)))
	parent.add_child(_make_label(_settlement_next_goal(), 12, Color(0.82, 0.93, 0.82)))
	parent.add_child(_make_label("المخزون: خشب %d | حجر %d | حديد %d | بلورات %d | ذهب %d" % [wood, stone, ore, crystals, gold], 14, Color(0.93, 0.85, 0.66)))
	parent.add_child(_make_label("المخططات مجانية. برج السهام يطلق السهام آليًا، وبرج السحرة يطلق ضربات سحرية على الوحوش أثناء الغارات.", 12, Color(0.79, 0.91, 0.81)))
	for building_id in BUILDING_IDS:
		var current_level := _building_level(building_id)
		var next_level := current_level + 1
		if current_level >= 3:
			var complete_button := _add_ui_button(parent, _building_name(building_id) + " — الحد الأقصى", Callable(self, "_open_buildings_panel"), Vector2(0, 44))
			complete_button.disabled = true
			continue
		var cost := _building_cost(building_id, next_level)
		var requirement := _building_unlock_reason(building_id, next_level)
		var title := ("بناء " if current_level == 0 else "ترقية ") + _building_name(building_id) + " إلى المستوى %d" % next_level
		var button := _add_ui_button(parent, title + " — " + _cost_description(cost), Callable(self, "_build_or_upgrade_building").bind(building_id), Vector2(0, 48))
		button.disabled = requirement != "" or not _can_afford_cost(cost)
		var detail := requirement if requirement != "" else ("المواد غير كافية" if not _can_afford_cost(cost) else "متاح للبناء")
		parent.add_child(_make_label(detail, 12, Color(0.75, 0.84, 0.75)))
	_add_defense_repair_menu(parent)
	_add_workforce_menu(parent)
	parent.add_child(_make_label("سعة المخزن: %d / %d" % [_stored_resource_units(), _storage_capacity()], 13, Color(0.85, 0.89, 0.75)))

func _build_or_upgrade_building(building_id: String) -> void:
	if building_id not in BUILDING_IDS:
		return
	var previous_rank := _settlement_stage()
	var previous_level := _building_level(building_id)
	var defense_targets_for_building := _defense_target_ids_for_building(building_id)
	var old_defense_maximums: Dictionary = {}
	for target_id in defense_targets_for_building:
		old_defense_maximums[target_id] = _defense_target_max_health(target_id)
	var next_level := previous_level + 1
	if next_level > 3:
		return
	var requirement := _building_unlock_reason(building_id, next_level)
	if requirement != "":
		_show_toast(requirement)
		return
	var cost := _building_cost(building_id, next_level)
	if not _can_afford_cost(cost):
		_show_toast("لا تملك المواد الكافية لهذا البناء")
		return
	_pay_cost(cost)
	village_buildings[building_id] = next_level
	for target_id in defense_targets_for_building:
		var new_maximum := _defense_target_max_health(target_id)
		if previous_level <= 0 or not defense_health.has(target_id):
			defense_health[target_id] = new_maximum
		else:
			defense_health[target_id] = mini(new_maximum, int(defense_health.get(target_id, new_maximum)) + new_maximum - int(old_defense_maximums.get(target_id, new_maximum)))
	if building_id == "house":
		_add_house_resident(next_level)
	if previous_level == 0 and current_area == "village":
		if building_id != "walls":
			var plot_position: Vector2 = BUILDING_POSITIONS[building_id]
			_add_solid_rect(plot_position + Vector2(0, -10), Vector2(112, 58))
		else:
			_add_fortification_collisions()
	if current_area == "village":
		_add_village_architecture()
	else:
		_refresh_village_buildings()
	if building_id == "house":
		if next_level == 1:
			_ensure_service_npc("merchant", "Mage1_without_shadow.png", Vector2(300, 680), "التاجر الحكيم", Vector2(64, 52), 1.25)
			_ensure_service_npc("herbalist", "Citizen1_Walk_without_shadow.png", Vector2(340, 840), "جامع الأعشاب")
		elif next_level == 2:
			_ensure_service_npc("trainer", "Mage2_without_shadow.png", Vector2(540, 680), "معلمة السحر", Vector2(64, 52), 1.25)
			_ensure_service_npc("healer", "Mage3_without_shadow.png", Vector2(780, 680), "حارسة الشفاء", Vector2(64, 52), 1.25)
	elif building_id == "walls":
		_ensure_service_npc("guard", "Fighter2_Walk_without_shadow.png", Vector2(180, 840), "حارس القرية")
	elif building_id == "smithy":
		_ensure_blacksmith_npc()
	elif building_id == "guild":
		_ensure_service_npc("adventurer", "Fighter2_Walk_without_shadow.png", Vector2(500, 840), "المغامر العائد")
		_ensure_service_npc("guild_master", "Fighter2_Walk_without_shadow.png", Vector2(660, 840), "رئيس النقابة")
	elif building_id == "market":
		_ensure_service_npc("market_vendor", "Citizen1_Walk_without_shadow.png", Vector2(820, 840), "تاجر السوق")
	elif building_id == "warehouse":
		_ensure_service_npc("warehouse_keeper", "Citizen1_Walk_without_shadow.png", Vector2(980, 840), "أمين المخزن")
	elif building_id == "barracks":
		_ensure_service_npc("barracks_captain", "Fighter2_Walk_without_shadow.png", Vector2(1300, 840), "قائد الثكنة")
	_refresh_village_workers()
	_apply_player_stats()
	_attach_equipment_visual()
	_save_game(false)
	if _settlement_stage() > previous_rank:
		_show_toast("تطورت مستوطنتك! أصبحت رتبتها: " + _settlement_stage_name())
	_show_panel("buildings")

func _storage_capacity() -> int:
	return 120 + _building_level("warehouse") * 180

func _stored_resource_units() -> int:
	return wood + stone + ore + herbs + crystals

func _deposit_resource(resource_id: String, amount: int) -> int:
	var room := maxi(0, _storage_capacity() - _stored_resource_units())
	var accepted := mini(room, maxi(0, amount))
	match resource_id:
		"wood": wood += accepted
		"stone": stone += accepted
		"ore": ore += accepted
		"herbs": herbs += accepted
		"crystals": crystals += accepted
	return accepted

func _process_resource_production(delta: float) -> void:
	if workers_by_job.is_empty():
		return
	production_timer += delta
	if production_timer < PRODUCTION_INTERVAL:
		return
	production_timer = fposmod(production_timer, PRODUCTION_INTERVAL)
	var gained := PackedStringArray()
	var has_working_staff := false
	for job_id in WORKER_JOBS:
		var worker_count := int(workers_by_job.get(job_id, 0))
		var building_level := _building_level(job_id)
		if worker_count <= 0 or building_level <= 0:
			continue
		has_working_staff = true
		var resource_id := _worker_output_resource(job_id)
		if resource_id == "":
			continue
		var amount := worker_count * (1 + building_level)
		var accepted := _deposit_resource(resource_id, amount)
		if accepted > 0:
			gained.append("%d %s" % [accepted, _resource_arabic_name(resource_id)])
	if not gained.is_empty():
		production_storage_warning_shown = false
		_show_toast("جمع العمال: " + "، ".join(gained))
		_update_hud()
		_save_game(false)
	elif has_working_staff and _stored_resource_units() >= _storage_capacity():
		if not production_storage_warning_shown:
			_show_toast("المخزن ممتلئ؛ وسّعه أو بع بعض الموارد ليستأنف العمال الإنتاج")
			production_storage_warning_shown = true
	else:
		production_storage_warning_shown = false

func _worker_output_resource(job_id: String) -> String:
	match job_id:
		"lumbermill": return "wood"
		"quarry", "stone_mine": return "stone"
		"iron_mine": return "ore"
	return ""
func _worker_job_label(job_id: String) -> String:
	match job_id:
		"lumbermill": return "منشرة الأخشاب"
		"quarry": return "مقلع الحجارة"
		"stone_mine": return "منجم الحجر"
		"iron_mine": return "منجم الحديد"
	return "موقع العمل"

func _worker_count_total() -> int:
	var total := maxi(0, idle_workers)
	for job_id in WORKER_JOBS:
		total += maxi(0, int(workers_by_job.get(job_id, 0)))
	return total
func _worker_population_capacity() -> int:
	# Each house level provides beds and basic living space for three workers.
	return _building_level("house") * 3

func _add_workforce_menu(parent: VBoxContainer) -> void:
	var total_workers := _worker_count_total()
	var population_capacity := _worker_population_capacity()
	var stored_units := _stored_resource_units()
	parent.add_child(_make_label("العمال: %d / %d من سعة المساكن" % [total_workers, population_capacity], 15, Color(1.0, 0.86, 0.52)))
	parent.add_child(_make_label("عمال متاحون للنقل: %d" % idle_workers, 13, Color(0.86, 0.90, 0.78)))
	parent.add_child(_make_label("المخزن: %d / %d وحدة — المتاح %d" % [stored_units, _storage_capacity(), maxi(0, _storage_capacity() - stored_units)], 13, Color(0.86, 0.90, 0.78)))
	parent.add_child(_make_label("الإنتاج يتكرر كل 30 ثانية أثناء اللعب. يمكنك نقل العمال بين المرافق بحسب حاجتك للموارد.", 13, Color(0.94, 0.85, 0.66)))
	for job_id in WORKER_JOBS:
		var building_level := _building_level(job_id)
		var count := int(workers_by_job.get(job_id, 0))
		var capacity := building_level * 2
		var price := 45 + count * 18
		var output_id := _worker_output_resource(job_id)
		var output_amount := count * (1 + building_level) if building_level > 0 else 0
		parent.add_child(_make_label("%s: %d / %d عامل" % [_worker_job_label(job_id), count, capacity], 13, Color(0.81, 0.90, 0.78)))
		if building_level > 0:
			var production_text := "الإنتاج الحالي: %d %s كل 30 ثانية" % [output_amount, _resource_arabic_name(output_id)] if count > 0 else "الإنتاج: وظّف عاملًا لتشغيل هذا المرفق"
			parent.add_child(_make_label(production_text, 11, Color(0.76, 0.86, 0.74)))
		else:
			parent.add_child(_make_label("ابنِ هذا المرفق أولًا لفتح وظائفه.", 11, Color(0.75, 0.82, 0.73)))
		var hire_title := "تعيين عامل متاح" if idle_workers > 0 else "توظيف عامل — %d ذهب و2 خشب" % price
		var can_pay := idle_workers > 0 or _can_afford_cost({"gold": price, "wood": 2})
		var hire_button := _add_ui_button(parent, hire_title, Callable(self, "_hire_worker").bind(job_id), Vector2(0, 40))
		hire_button.disabled = building_level <= 0 or count >= capacity or total_workers >= population_capacity or not can_pay
		var dismiss_button := _add_ui_button(parent, "نقل عامل من هذا المرفق", Callable(self, "_dismiss_worker").bind(job_id), Vector2(0, 36))
		dismiss_button.disabled = count <= 0
func _hire_worker(job_id: String) -> void:
	if job_id not in WORKER_JOBS:
		return
	var building_level := _building_level(job_id)
	var count := int(workers_by_job.get(job_id, 0))
	if _building_level("house") <= 0:
		_show_toast("ابنِ بيتًا أولًا حتى تتوفر مساكن للعمال")
		return
	if _worker_count_total() >= _worker_population_capacity():
		_show_toast("اكتملت سعة المساكن؛ طوّر البيت لاستيعاب عمال جدد")
		return
	if building_level <= 0 or count >= building_level * 2:
		_show_toast("طوّر مبنى العمل أولًا لتوفير مكان للعامل")
		return
	if idle_workers > 0:
		idle_workers -= 1
	else:
		var cost := {"gold": 45 + count * 18, "wood": 2}
		if not _can_afford_cost(cost):
			_show_toast("تحتاج ذهبًا وخشبين لتوظيف عامل جديد")
			return
		_pay_cost(cost)
	workers_by_job[job_id] = count + 1
	_refresh_village_workers()
	_save_game(false)
	_show_toast("تم تعيين العامل في " + _worker_job_label(job_id))
	_show_panel("buildings")
func _dismiss_worker(job_id: String) -> void:
	if job_id not in WORKER_JOBS:
		return
	var count := int(workers_by_job.get(job_id, 0))
	if count <= 0:
		return
	workers_by_job[job_id] = count - 1
	idle_workers += 1
	_refresh_village_workers()
	_save_game(false)
	_show_toast("أصبح العامل متاحًا لنقله إلى مرفق آخر دون تكلفة")
	_show_panel("buildings")
func _refresh_village_workers() -> void:
	if world_root == null or not is_instance_valid(world_root):
		return
	var old := world_root.get_node_or_null("VillageWorkers")
	if old != null:
		world_root.remove_child(old)
		old.free()
	var container := Node2D.new()
	container.name = "VillageWorkers"
	world_root.add_child(container)
	var slot := 0
	for job_id in WORKER_JOBS:
		var count := int(workers_by_job.get(job_id, 0))
		if count <= 0 or _building_level(job_id) <= 0:
			continue
		var base_position: Vector2 = BUILDING_POSITIONS[job_id]
		for index in range(mini(count, 6)):
			var worker: Node2D = WORKER_SCRIPT.new()
			worker.name = "Worker_" + job_id + "_" + str(index + 1)
			worker.position = base_position + Vector2(-34 + (index % 3) * 32, 42 + int(index / 3) * 20)
			worker.call("configure", job_id, index)
			worker.z_index = 4
			container.add_child(worker)
			slot += 1

func _market_sell(resource_id: String, requested_amount: int, unit_price: int) -> void:
	var available := _resource_amount(resource_id)
	var amount := available if requested_amount <= 0 else mini(available, requested_amount)
	if amount <= 0:
		_show_toast("لا توجد كمية كافية للبيع")
		return
	match resource_id:
		"wood": wood -= amount
		"stone": stone -= amount
		"ore": ore -= amount
		"herbs": herbs -= amount
		"crystals": crystals -= amount
	gold += amount * unit_price
	_save_game(false)
	_show_toast("بعت %d %s مقابل %d ذهب" % [amount, _resource_arabic_name(resource_id), amount * unit_price])
	_show_panel("market")

func _add_market_sell_action(parent: VBoxContainer, resource_id: String, item_name: String, unit_price: int) -> void:
	var available := _resource_amount(resource_id)
	var title := "%s — %d متاح | %d ذهب للوحدة" % [item_name, available, unit_price]
	var sell_five := _add_ui_button(parent, "بيع حتى 5: " + title, Callable(self, "_market_sell").bind(resource_id, 5, unit_price), Vector2(0, 40))
	sell_five.disabled = available <= 0
	var sell_all := _add_ui_button(parent, "بيع الكل: " + title, Callable(self, "_market_sell").bind(resource_id, 0, unit_price), Vector2(0, 40))
	sell_all.disabled = available <= 0

func _soldier_capacity() -> int:
	return _building_level("barracks") * 2

func _recruit_companion() -> void:
	if _building_level("guild") <= 0 or _building_level("barracks") <= 0:
		_show_toast("يتطلب نقابة وثكنة مبنيتين")
		return
	if soldiers >= _soldier_capacity():
		_show_toast("طوّر الثكنة لزيادة عدد الجنود")
		return
	var cost := {"gold": 130 + soldiers * 45, "wood": 4, "ore": 5}
	if not _can_afford_cost(cost):
		_show_toast("تحتاج ذهبًا وخشبًا وخام حديد لتجنيد مقاتل")
		return
	_pay_cost(cost)
	soldiers += 1
	_save_game(false)
	_show_toast("انضم مقاتل جديد إلى فرقة القرية")
	if current_area == "village":
		_build_area("village", false)
	_show_panel("barracks")

func _buy_guild_rune() -> void:
	if guild_rune_owned:
		_show_toast("ختم القوة مملوك بالفعل")
		return
	var cost := {"gold": 200, "crystals": 4, "ore": 6}
	if not _can_afford_cost(cost):
		_show_toast("المواد غير كافية لشراء ختم القوة")
		return
	_pay_cost(cost)
	guild_rune_owned = true
	bonus_attack += 3
	_apply_player_stats()
	_save_game(false)
	_show_toast("حصلت على ختم النقابة: +3 هجوم دائم")
	_show_panel("guild_shop")

func _spawn_battle_companions() -> void:
	if soldiers <= 0 or _building_level("barracks") <= 0 or player == null:
		return
	for index in range(mini(soldiers, 6)):
		var companion: Node2D = COMPANION_SCRIPT.new()
		companion.name = "GuildCompanion_" + str(index + 1)
		companion.call("configure", player, index, 8 + level + _building_level("barracks"), _building_level("barracks"))
		companion.z_index = 4
		companion.position = player.position + Vector2(-34 + index * 13, 38 + (index % 2) * 16)
		companion.connect("fallen", Callable(self, "_on_companion_fallen"))
		world_root.add_child(companion)

func _add_fortification_collisions() -> void:
	for target_id in WALL_SEGMENT_IDS:
		_add_fortification_segment_collision(target_id)
func _armor_defense_for_tier(tier: int) -> int:
	match tier:
		1: return 1
		2: return 3
		3: return 5
	return 0

func _armor_name(tier: int) -> String:
	match tier:
		1: return "درع جلدي"
		2: return "درع حديدي"
		3: return "درع بلوري"
	return "ملابس البداية"

func _armor_cost(tier: int) -> Dictionary:
	match tier:
		1: return {"wood": 6, "stone": 4, "ore": 3, "gold": 60}
		2: return {"wood": 10, "stone": 10, "ore": 8, "crystals": 2, "gold": 130}
		3: return {"wood": 18, "stone": 16, "ore": 14, "crystals": 5, "gold": 260}
	return {}

func _weapon_name(weapon_id: String) -> String:
	match weapon_id:
		"sword": return "السيف"
		"bow": return "القوس"
		"spear": return "الرمح"
	return "السلاح"

func _weapon_cost(weapon_id: String, next_level: int) -> Dictionary:
	match weapon_id:
		"sword":
			match next_level:
				2: return {"wood": 10, "ore": 8, "gold": 75}
				3: return {"wood": 16, "ore": 14, "crystals": 2, "gold": 155}
		"bow":
			match next_level:
				1: return {"wood": 10, "ore": 4, "gold": 65}
				2: return {"wood": 16, "ore": 9, "gold": 120}
				3: return {"wood": 24, "ore": 15, "crystals": 2, "gold": 220}
		"spear":
			match next_level:
				1: return {"wood": 7, "ore": 7, "gold": 70}
				2: return {"wood": 12, "ore": 12, "gold": 135}
				3: return {"wood": 20, "ore": 18, "crystals": 2, "gold": 235}
	return {}

func _add_weapon_actions(parent: VBoxContainer) -> void:
	parent.add_child(_make_label("السهام في الحقيبة: %d — حزمة التصنيع تعطي 12 سهمًا." % arrows, 13, Color(0.83, 0.90, 0.79)))
	var arrow_cost := {"wood": 5, "stone": 3}
	var arrow_button := _add_ui_button(parent, "صناعة 12 سهمًا — 5 خشب و3 حجر", Callable(self, "_craft_arrows"), Vector2(0, 40))
	arrow_button.disabled = not _can_afford_cost(arrow_cost)
	parent.add_child(_make_label("الأسلحة المملوكة: السيف %d | القوس %d | الرمح %d" % [
		int(weapon_levels.get("sword", 1)),
		int(weapon_levels.get("bow", 0)),
		int(weapon_levels.get("spear", 0))
	], 14, Color(0.85, 0.91, 1.0)))
	parent.add_child(_make_label("السلاح المجهز: %s — قوته الحالية %d" % [_weapon_name(equipped_weapon), _weapon_damage()], 14, Color(1.0, 0.86, 0.52)))
	for weapon_id in ["sword", "bow", "spear"]:
		var current_level := int(weapon_levels.get(weapon_id, 0))
		var next_level := 1 if current_level <= 0 else current_level + 1
		var display_name := _weapon_name(weapon_id)
		var cost := _weapon_cost(weapon_id, next_level)
		if current_level < 3:
			var action_name := "صناعة " + display_name if current_level == 0 else "ترقية " + display_name + " إلى المستوى %d" % next_level
			var forge_button := _add_ui_button(parent, action_name + " — " + _cost_description(cost), Callable(self, "_forge_weapon").bind(weapon_id), Vector2(0, 46))
			var smithy_required := next_level
			forge_button.disabled = _building_level("smithy") < smithy_required or not _can_afford_cost(cost)
			var reason := "تحتاج مستوى حدادة %d" % smithy_required if _building_level("smithy") < smithy_required else ("المواد غير كافية" if not _can_afford_cost(cost) else "متاح")
			parent.add_child(_make_label(reason, 12, Color(0.75, 0.84, 0.75)))
		if current_level > 0:
			var equip_text := "مجهز حاليًا: " + display_name if equipped_weapon == weapon_id else "تجهيز " + display_name
			var equip_button := _add_ui_button(parent, equip_text, Callable(self, "_equip_weapon").bind(weapon_id), Vector2(0, 38))
			equip_button.disabled = equipped_weapon == weapon_id

func _forge_weapon(weapon_id: String) -> void:
	if weapon_id not in ["sword", "bow", "spear"]:
		return
	var current_level := int(weapon_levels.get(weapon_id, 0))
	var next_level := 1 if current_level <= 0 else current_level + 1
	if next_level > 3 or _building_level("smithy") < next_level:
		_show_toast("طوّر الحدادة أولًا لفتح هذا المستوى")
		return
	var cost := _weapon_cost(weapon_id, next_level)
	if not _can_afford_cost(cost):
		_show_toast("المواد غير كافية لصناعة السلاح")
		return
	_pay_cost(cost)
	weapon_levels[weapon_id] = next_level
	equipped_weapon = weapon_id
	_apply_player_stats()
	_attach_equipment_visual()
	_save_game(false)
	_update_hud()
	_show_panel("npc")
	_show_toast("صنعت وجهزت %s — المستوى %d" % [_weapon_name(weapon_id), next_level])

func _equip_weapon(weapon_id: String) -> void:
	if weapon_id not in ["sword", "bow", "spear"] or int(weapon_levels.get(weapon_id, 0)) <= 0:
		return
	equipped_weapon = weapon_id
	_apply_player_stats()
	_attach_equipment_visual()
	_save_game(false)
	_update_hud()
	_show_panel("npc")
	_show_toast("تم تجهيز " + _weapon_name(weapon_id))

func _add_armor_actions(parent: VBoxContainer) -> void:
	parent.add_child(_make_label("الدرع الحالي: " + _armor_name(armor_tier) + " — الحدادة مستوى %d" % _building_level("smithy"), 14, Color(0.83, 0.91, 1.0)))
	for tier in range(1, 4):
		var cost := _armor_cost(tier)
		var title := "صناعة " + _armor_name(tier) + " (+" + str(_armor_defense_for_tier(tier)) + " دفاع)"
		var button := _add_ui_button(parent, title + " — " + _cost_description(cost), Callable(self, "_craft_armor").bind(tier), Vector2(0, 48))
		button.disabled = armor_tier >= tier or _building_level("smithy") < tier or tier != armor_tier + 1 or not _can_afford_cost(cost)
		var detail := "افتح مستوى الحدادة %d" % tier if _building_level("smithy") < tier else ("هذا الدرع مجهز أو تم تجاوزه" if armor_tier >= tier else ("تحتاج إلى الدرع السابق أولاً" if tier != armor_tier + 1 else ("المواد غير كافية" if not _can_afford_cost(cost) else "متاح للصناعة")))
		parent.add_child(_make_label(detail, 12, Color(0.75, 0.84, 0.75)))

func _craft_armor(tier: int) -> void:
	if tier < 1 or tier > 3 or tier != armor_tier + 1 or _building_level("smithy") < tier:
		return
	var cost := _armor_cost(tier)
	if not _can_afford_cost(cost):
		_show_toast("لا تملك المواد الكافية لصناعة الدرع")
		return
	_pay_cost(cost)
	armor_tier = tier
	_apply_player_stats()
	_attach_equipment_visual()
	_save_game(false)
	_show_panel("npc")
	_show_toast("جهزت " + _armor_name(tier) + " — أصبح مظهرك أقوى!")

func _attach_equipment_visual() -> void:
	if player == null or not is_instance_valid(player):
		return
	var visual := player.get_node_or_null("EquipmentVisual")
	if visual == null:
		visual = EQUIPMENT_VISUAL_SCRIPT.new()
		visual.name = "EquipmentVisual"
		visual.z_index = 5
		player.add_child(visual)
	visual.call("set_tier", armor_tier)
	visual.call("set_weapon", equipped_weapon, int(weapon_levels.get(equipped_weapon, 1)))

func _npc_title(npc_id: String) -> String:
	match npc_id:
		"merchant": return "التاجر الحكيم"
		"market_vendor": return "تاجر سوق السكان"
		"guild_master": return "رئيس نقابة المغامرين"
		"warehouse_keeper": return "أمين المخزن"
		"barracks_captain": return "قائد الثكنة"
		"trainer": return "معلمة السحر"
		"healer": return "حارسة الشفاء"
		"guide": return "دليل الأطلال"
		"guard": return "حارس القرية"
		"herbalist": return "جامع الأعشاب"
		"adventurer": return "المغامر العائد"
		"builder": return "بنّاء القرية"
		"blacksmith": return "حداد القرية"
	return "أحد سكان القرية"

func _npc_dialogue(npc_id: String) -> String:
	match npc_id:
		"merchant": return "أهلاً بك يا بطل. عندي جرعات ومعدات تساعدك في رحلتك."
		"market_vendor": return "السكان يشترون الموارد الزائدة. أحضر الخشب والحجر والحديد والأعشاب والبلورات وخذ ثمنها ذهبًا."
		"guild_master": return "نقابة المغامرين ترسل المقاتلين وتبيع أختام القوة النادرة. ابنِ ثكنة لتستفيد من الحراس."
		"warehouse_keeper": return "كل ما تجمعه يُحفظ هنا. طوّر المخزن حتى تزيد سعته ولا يضيع إنتاج العمال."
		"barracks_captain": return "ندرب الحراس ونجهزهم للرحلات. جنودك سيتبعونك ويساندونك في القتال."
		"trainer": return "تعلّم التحكم بالمانا وافتح مهارات جديدة كلما ارتفع مستواك."
		"healer": return "أستطيع تضميد جراحك واستعادة جزء من المانا مقابل 15 قطعة ذهب."
		"guide": return "الموارد الأولى تنتظرك في الغابة. اجمع الخشب والحجر والحديد والذهب ثم عد لبناء أول بيت."
		"guard": return "وحوش الغابة تقترب من الطريق. ساعدني في إبعاد خمسة منها."
		"herbalist": return "أحتاج أربعة أعشاب طبية من أطراف الغابة لأجهز علاجاً للسكان."
		"adventurer": return "عدت من الزنزانة. أحضر لي خمسة خامات من مناجم الغابة وسأكافئك."
		"builder": return "هذا المكان مخيم خالٍ. افتح مخططات البناء، واجمع المواد بنفسك، ثم ابنِ البيت الأول. بعده تستطيع تطوير القرية إلى بلدة ثم مملكة."
		"blacksmith": return "أصنع السيوف والأقواس والرماح والدروع. أستطيع تطوير كل سلاح حتى ثلاثة مستويات وصناعة حزم السهام لك."
	return "مرحباً بك في قرية الوادي."

func _npc_action_button(parent: VBoxContainer, title: String, callback: Callable) -> void:
	_add_ui_button(parent, title, callback, Vector2(0, 42))

func _add_npc_dialogue_actions(parent: VBoxContainer) -> void:
	match active_npc_id:
		"merchant":
			_npc_action_button(parent, "فتح المتجر", Callable(self, "_show_shop"))
		"market_vendor":
			_npc_action_button(parent, "بيع الموارد إلى السكان", Callable(self, "_open_market"))
		"guild_master":
			_npc_action_button(parent, "متجر النقابة وتجنيد المقاتلين", Callable(self, "_open_guild_shop"))
		"warehouse_keeper":
			_npc_action_button(parent, "فتح المخزن ومراجعة الموارد", Callable(self, "_open_warehouse"))
		"barracks_captain":
			_npc_action_button(parent, "إدارة الثكنة وتجنيد الجنود", Callable(self, "_open_barracks"))
		"trainer":
			_npc_action_button(parent, "تعلم المهارات", Callable(self, "_show_skills"))
		"healer":
			_npc_action_button(parent, "علاج واستعادة المانا — 15 ذهب", Callable(self, "_use_village_healer"))
		"guide":
			_npc_action_button(parent, "انطلق إلى غابة الأطلال", Callable(self, "_travel_to_forest"))
			_npc_action_button(parent, "عرض دفتر المهام", Callable(self, "_show_quest"))
		"guard":
			_add_side_quest_action(parent, "hunt", "اهزم خمسة وحوش في الغابة", 5)
		"herbalist":
			_add_side_quest_action(parent, "herbs", "اجمع أربعة أعشاب طبية", 4)
		"adventurer":
			_add_side_quest_action(parent, "ore", "اجمع خمسة خامات", 5)
		"builder":
			_npc_action_button(parent, "افتح مخططات البناء والتطوير", Callable(self, "_open_buildings_panel"))
		"blacksmith":
			_add_weapon_actions(parent)
			_add_armor_actions(parent)
	_npc_action_button(parent, "دفتر المهام", Callable(self, "_show_quest"))

func _use_village_healer() -> void:
	if player == null or current_area != "village":
		return
	if player.health >= player.max_health and player.mana >= player.max_mana:
		_show_toast("أنت بكامل صحتك وماناك")
		return
	if gold < 15:
		_show_toast("تحتاج إلى 15 قطعة ذهب للعلاج")
		return
	gold -= 15
	player.restore_health(70)
	player.restore_mana(25)
	_save_game(false)
	_show_toast("تم علاجك واستعادة المانا")
	_show_panel("npc")

func _side_quest_progress(quest_id: String) -> int:
	match quest_id:
		"hunt": return side_quest_kills
		"herbs": return side_quest_herbs
		"ore": return side_quest_ore
	return 0

func _side_quest_goal(quest_id: String) -> int:
	match quest_id:
		"hunt": return 5
		"herbs": return 4
		"ore": return 5
	return 1

func _side_quest_complete(quest_id: String) -> bool:
	return side_quests_accepted.has(quest_id) and _side_quest_progress(quest_id) >= _side_quest_goal(quest_id)

func _add_side_quest_action(parent: VBoxContainer, quest_id: String, description: String, target: int) -> void:
	var button: Button
	if side_quests_claimed.has(quest_id):
		button = _add_ui_button(parent, description + " — مكتملة", func(): _show_toast("أنجزت هذه المهمة سابقاً"), Vector2(0, 42))
		button.disabled = true
	elif side_quests_accepted.has(quest_id):
		if _side_quest_complete(quest_id):
			button = _add_ui_button(parent, "استلام المكافأة — " + description, func(): _claim_side_quest(quest_id), Vector2(0, 42))
		else:
			button = _add_ui_button(parent, description + " (%d/%d)" % [_side_quest_progress(quest_id), target], func(): _show_toast("أكمل المطلوب ثم عد إليّ"), Vector2(0, 42))
			button.disabled = true
	else:
		button = _add_ui_button(parent, "قبول المهمة: " + description, func(): _accept_side_quest(quest_id), Vector2(0, 42))

func _accept_side_quest(quest_id: String) -> void:
	if quest_id not in ["hunt", "herbs", "ore"] or side_quests_claimed.has(quest_id) or side_quests_accepted.has(quest_id):
		return
	side_quests_accepted.append(quest_id)
	match quest_id:
		"hunt": side_quest_kills = 0
		"herbs": side_quest_herbs = 0
		"ore": side_quest_ore = 0
	_save_game(false)
	_show_panel("npc")
	_show_toast("قُبلت المهمة! عد إلى صاحبها بعد إكمالها.")

func _claim_side_quest(quest_id: String) -> void:
	if not _side_quest_complete(quest_id):
		return
	side_quests_accepted.erase(quest_id)
	side_quests_claimed.append(quest_id)
	match quest_id:
		"hunt":
			gold += 80
			experience += 55
		"herbs":
			gold += 45
			health_potions += 1
		"ore":
			gold += 55
			skill_points += 1
	_check_level_up()
	_save_game(false)
	_show_panel("npc")
	_show_toast("استلمت مكافأة المهمة!")

func _panel_subtitle(kind: String) -> String:
	match kind:
		"home": return "ابدأ من مخيم خالٍ، اجمع الموارد في الغابة، وابنِ بيتك ثم طوّر القرية حتى تصبح مملكة."
		"shop": return "اشتر جرعات ومعدات أفضل من التاجر الموجود في القرية."
		"market": return "بيع الموارد الزائدة للسكان مقابل الذهب. الأسعار ثابتة وتظهر قبل البيع."
		"guild_shop": return "متجر متخصص لتجنيد المقاتلين وشراء أختام القوة النادرة."
		"warehouse": return "المخزن المركزي يحفظ موارد البناء والصناعة، وتزيد سعته مع الترقية."
		"barracks": return "درّب الحراس وجهّز فرقة ترافقك في الغابة والزنزانة."
		"skills": return "افتح المهارات باستخدام نقاط التطور التي تكسبها عند رفع المستوى."
		"inventory": return "استخدم الجرعات أثناء الرحلة لاستعادة الصحة والمانا."
		"settings": return "احفظ تقدمك وأوقف الأصوات أو أعد إلى القائمة."
		"character": return "يظهر السكان والتجار والحراس تدريجيًا مع بناء البيوت والمرافق."
		"quest": return "تابع مهام الغابة والزنزانة وقمم الصقيع والمهام الجانبية التي يعطيك إياها السكان."
		"buildings": return "اجمع الموارد وابنِ القرية. أبراج السهام والسحرة تحمي المستوطنة تلقائيًا عندما تهاجمها الوحوش."
		"npc": return _npc_dialogue(active_npc_id)
		"defeat": return "انتهت هذه المحاولة."
		"victory":
			if current_area == "highlands":
				return "هزمت حارسي قمم الصقيع وطهّرت المنطقة. ستبقى البوابة مفتوحة للعودة."
			return "هزمت زعماء زنزانة الحجر وحصلت على غنائمهم."
	return ""

func _add_skill_button(parent: VBoxContainer, skill_id: String, title: String, description: String, required_level: int, point_cost: int) -> void:
	var learned := unlocked_skills.has(skill_id)
	var can_learn := level >= required_level and skill_points >= point_cost and not learned
	var suffix := " — متاحة" if learned else (" — افتحها (%d نقطة)" % point_cost if can_learn else " — تتطلب مستوى %d" % required_level)
	var button := _add_ui_button(parent, title + suffix, func(): _learn_skill(skill_id, required_level, point_cost), Vector2(0, 42))
	button.disabled = learned or not can_learn
	var detail := _make_label(description, 12, Color(0.75, 0.83, 0.78))
	parent.add_child(detail)

func _revive_at_village() -> void:
	current_area = "village"
	enemies_defeated = 0
	bosses_defeated = 0
	saved_health = maxi(1, int(round(float(150 + (level - 1) * 12) * 0.65)))
	saved_mana = maxi(0, int(round(float(60 + (level - 1) * 5) * 0.50)))
	saved_player_x = 780.0
	saved_player_y = 790.0
	has_save = true
	_build_area("village", true)
	_close_panel()
	is_game_started = true
	_save_game()

func _write_save_dictionary_temp(path: String, data: Dictionary) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(data))
	file.flush()
	var write_error := file.get_error()
	file.close()
	return write_error == OK

func _archive_current_save() -> bool:
	var data: Dictionary = _read_save_dictionary("user://savegame.json")
	if data.is_empty():
		data = _read_save_dictionary("user://savegame.bak")
	if data.is_empty():
		return true
	var temp_path := "user://savegame_previous.tmp"
	var archive_path := "user://savegame_previous.json"
	var archive_backup := "user://savegame_previous.bak"
	if not _write_save_dictionary_temp(temp_path, data):
		return false
	var archive_absolute := ProjectSettings.globalize_path(archive_path)
	var backup_absolute := ProjectSettings.globalize_path(archive_backup)
	var temp_absolute := ProjectSettings.globalize_path(temp_path)
	if FileAccess.file_exists(archive_backup):
		var remove_backup_error := DirAccess.remove_absolute(backup_absolute)
		if remove_backup_error != OK:
			return false
	if FileAccess.file_exists(archive_path):
		var move_archive_error := DirAccess.rename_absolute(archive_absolute, backup_absolute)
		if move_archive_error != OK:
			return false
	var archive_error := DirAccess.rename_absolute(temp_absolute, archive_absolute)
	if archive_error != OK:
		if FileAccess.file_exists(archive_backup):
			DirAccess.rename_absolute(backup_absolute, archive_absolute)
		return false
	if FileAccess.file_exists(archive_backup):
		DirAccess.remove_absolute(backup_absolute)
	return true

func _restore_previous_save() -> void:
	var previous_data: Dictionary = _read_save_dictionary("user://savegame_previous.json")
	if previous_data.is_empty():
		_show_toast("لا توجد رحلة سابقة صالحة للاستعادة")
		return
	if is_game_started and has_save and not _save_game(false):
		_show_toast("تعذر حفظ الرحلة الحالية قبل الاستعادة")
		return
	var current_data: Dictionary = _read_save_dictionary("user://savegame.json")
	if current_data.is_empty():
		current_data = _read_save_dictionary("user://savegame.bak")
	var restore_temp := "user://savegame.restore.tmp"
	var current_temp := "user://savegame_previous.tmp"
	if not _write_save_dictionary_temp(restore_temp, previous_data):
		_show_toast("تعذر تجهيز ملف الاستعادة")
		return
	if not current_data.is_empty() and not _write_save_dictionary_temp(current_temp, current_data):
		_show_toast("تعذر حماية الرحلة الحالية قبل الاستعادة")
		return
	var save_absolute := ProjectSettings.globalize_path("user://savegame.json")
	var backup_absolute := ProjectSettings.globalize_path("user://savegame.bak")
	var restore_absolute := ProjectSettings.globalize_path(restore_temp)
	if FileAccess.file_exists("user://savegame.json"):
		if FileAccess.file_exists("user://savegame.bak"):
			var remove_backup_error := DirAccess.remove_absolute(backup_absolute)
			if remove_backup_error != OK:
				_show_toast("تعذر تهيئة نسخة الحفظ الاحتياطية")
				return
		var backup_error := DirAccess.rename_absolute(save_absolute, backup_absolute)
		if backup_error != OK:
			_show_toast("تعذر حماية الحفظ الحالي")
			return
	var restore_error := DirAccess.rename_absolute(restore_absolute, save_absolute)
	if restore_error != OK:
		if FileAccess.file_exists("user://savegame.bak"):
			DirAccess.rename_absolute(backup_absolute, save_absolute)
		_show_toast("فشلت الاستعادة؛ بقي الحفظ السابق محفوظًا")
		return
	if not current_data.is_empty():
		var archive_path := "user://savegame_previous.json"
		var archive_absolute := ProjectSettings.globalize_path(archive_path)
		var current_absolute := ProjectSettings.globalize_path(current_temp)
		if FileAccess.file_exists(archive_path):
			DirAccess.remove_absolute(archive_absolute)
		DirAccess.rename_absolute(current_absolute, archive_absolute)
	_load_game()
	_build_area(current_area, true)
	is_game_started = true
	_close_panel()
	_update_hud()
	_show_toast("تمت استعادة الرحلة السابقة؛ وحُفظت الرحلة التي كنت تلعبها")

func _new_game() -> void:
	if is_game_started and has_save and not _save_game(false):
		_show_toast("تعذر حفظ الرحلة الحالية؛ لم يبدأ عالم جديد")
		return
	if has_save and not _archive_current_save():
		_show_toast("تعذر حفظ نسخة الرحلة السابقة؛ أُوقف البدء من الصفر لحمايتها")
		return
	is_game_started = false
	gold = 0
	level = 1
	experience = 0
	skill_points = 0
	health_potions = 0
	mana_potions = 0
	wood = 0
	stone = 0
	arrows = 0
	herbs = 0
	ore = 0
	crystals = 0
	armor_tier = 0
	village_buildings = {"house": 0, "lumbermill": 0, "quarry": 0, "smithy": 0, "guild": 0, "stone_mine": 0, "iron_mine": 0, "warehouse": 0, "barracks": 0, "market": 0, "walls": 0, "arrow_tower": 0, "mage_tower": 0}
	defense_health = {"wall_north": 0, "wall_west": 0, "wall_east": 0, "wall_south_west": 0, "wall_south_east": 0, "arrow_tower": 0, "mage_tower": 0}
	workers_by_job = {"lumbermill": 0, "quarry": 0, "stone_mine": 0, "iron_mine": 0}
	idle_workers = 0
	production_timer = 0.0
	raid_timer = 0.0
	raid_wave = 0
	soldiers = 0
	guild_rune_owned = false
	frost_region_unlocked = false
	highlands_completed = false
	pending_respawns.clear()
	game_session_id += 1
	bonus_attack = 0
	bonus_armor = 0
	weapon_levels = {"sword": 1, "bow": 0, "spear": 0}
	equipped_weapon = "sword"
	unlocked_skills = ["fireball"]
	enemies_defeated = 0
	bosses_defeated = 0
	has_save = false
	saved_health = 150
	saved_mana = 60
	saved_player_x = 780.0
	saved_player_y = 790.0
	side_quests_accepted.clear()
	side_quests_claimed.clear()
	side_quest_kills = 0
	side_quest_herbs = 0
	side_quest_ore = 0
	_build_area("village", true)
	_close_panel()
	is_game_started = true
	_save_game()

func _continue_game() -> void:
	_load_game()
	_build_area(current_area, true)
	_close_panel()
	is_game_started = true
	_save_game(false)

func _enter_portal() -> void:
	if current_area == "forest":
		if enemies_defeated < quest_goal or bosses_defeated < 1:
			return
		enemies_defeated = 0
		bosses_defeated = 0
		_build_area("dungeon", false)
		if player != null:
			player.position = Vector2(180, 790)
	elif current_area == "dungeon":
		if not frost_region_unlocked:
			return
		enemies_defeated = 0
		bosses_defeated = 0
		_build_area("highlands", false)
		if player != null:
			player.position = Vector2(280, 790)
	elif current_area == "highlands":
		enemies_defeated = dungeon_quest_goal
		bosses_defeated = 3
		_build_area("dungeon", false)
		if player != null:
			player.position = Vector2(1320, 850)
	else:
		return
	_close_panel()
	_save_game()

func _return_to_forest() -> void:
	enemies_defeated = 0
	bosses_defeated = 0
	_build_area("forest", false)
	_close_panel()
	_save_game()

func _return_to_village() -> void:
	_build_area("village", false)
	if player != null:
		player.position = Vector2(780, 790)
	_close_panel()
	_save_game()

func _travel_to_forest() -> void:
	if current_area != "village":
		return
	_build_area("forest", false)
	if player != null:
		player.position = Vector2(250, 790)
	_close_panel()
	_save_game()

func _attack_button() -> void:
	if player == null:
		return
	if equipped_weapon == "bow" and arrows <= 0:
		_show_toast("انتهت السهام! اصنع حزمة جديدة عند الحداد.")
		return
	player.try_attack(equipped_weapon)

func _cast_fireball() -> void:
	if player == null or not unlocked_skills.has("fireball") or fireball_cooldown > 0.0:
		return
	var target_enemy: AdventureEnemy = null
	var best_distance := 330.0
	for enemy in enemies:
		if enemy == null or not is_instance_valid(enemy) or enemy.is_dead:
			continue
		var distance: float = player.global_position.distance_to(enemy.global_position)
		if distance < best_distance:
			best_distance = distance
			target_enemy = enemy
	if target_enemy == null:
		_show_toast("لا يوجد عدو قريب — لم تُستهلك المانا")
		return
	if not player.spend_mana(14):
		_show_toast("لا توجد مانا كافية")
		return
	fireball_cooldown = 3.5
	_spawn_visual_fx("fireball", target_enemy.global_position, 4, 0.065, 1.65)
	_spawn_visual_fx("hit_spark", target_enemy.global_position, 5, 0.045, 1.20)
	target_enemy.take_damage(24 + bonus_attack * 2)
	_show_toast("كرة نار! أصابت العدو")

func _cast_heal() -> void:
	if player == null or not unlocked_skills.has("heal") or heal_cooldown > 0.0:
		return
	if player.health >= player.max_health:
		_show_toast("صحتك ممتلئة — احتفظ بالمانا")
		return
	if not player.spend_mana(22):
		_show_toast("لا توجد مانا كافية")
		return
	heal_cooldown = 8.0
	_spawn_visual_fx("heal", player.global_position + Vector2(0, -22), 8, 0.085, 1.18)
	player.restore_health(45)
	_show_toast("استعدت 45 نقطة صحة")

func _cast_dash() -> void:
	if player == null or not unlocked_skills.has("dash") or dash_cooldown > 0.0:
		return
	if not player.spend_mana(8):
		_show_toast("لا توجد مانا كافية")
		return
	dash_cooldown = 5.0
	player.boost_speed(1.35)
	player.grant_invulnerability(0.65)
	_show_toast("اندفاع مراوغ! حماية مؤقتة")

func _learn_skill(skill_id: String, required_level: int, point_cost: int) -> void:
	if unlocked_skills.has(skill_id) or level < required_level or skill_points < point_cost:
		return
	skill_points -= point_cost
	unlocked_skills.append(skill_id)
	_save_game()
	_show_panel("skills")

func _buy_item(item_id: String) -> void:
	var cost := 0
	match item_id:
		"health": cost = 25
		"mana": cost = 20
		"sword": cost = 70
		"armor": cost = 60
	if gold < cost:
		_show_toast("ذهبك لا يكفي")
		return
	gold -= cost
	match item_id:
		"health": health_potions += 1
		"mana": mana_potions += 1
		"sword": bonus_attack += 3
		"armor":
			bonus_armor += 2
			armor_tier = maxi(armor_tier, 1)
	_apply_player_stats()
	_attach_equipment_visual()
	_save_game()
	_update_hud()
	_show_panel("shop")

func _use_health_potion() -> void:
	if health_potions <= 0 or player == null:
		_show_toast("لا توجد جرعة صحة")
		return
	if player.health >= player.max_health:
		_show_toast("صحتك ممتلئة — احتفظ بالجرعة")
		return
	health_potions -= 1
	player.restore_health(55)
	_save_game()
	_show_panel("inventory")

func _use_mana_potion() -> void:
	if mana_potions <= 0 or player == null:
		_show_toast("لا توجد جرعة مانا")
		return
	if player.mana >= player.max_mana:
		_show_toast("المانا ممتلئة — احتفظ بالجرعة")
		return
	mana_potions -= 1
	player.restore_mana(35)
	_save_game()
	_show_panel("inventory")

func _craft_health_potion() -> void:
	if herbs < 3:
		_show_toast("تحتاج إلى 3 أعشاب لصنع جرعة الصحة")
		return
	herbs -= 3
	health_potions += 1
	_save_game()
	_show_panel("inventory")

func _craft_mana_potion() -> void:
	if crystals < 2:
		_show_toast("تحتاج إلى بلورتين لصنع جرعة المانا")
		return
	crystals -= 2
	mana_potions += 1
	_save_game()
	_show_panel("inventory")

func _craft_arrows() -> void:
	var cost := {"wood": 5, "stone": 3}
	if not _can_afford_cost(cost):
		_show_toast("تحتاج إلى 5 خشب و3 حجر لصناعة السهام")
		return
	_pay_cost(cost)
	arrows = mini(9999, arrows + 12)
	_save_game(false)
	_update_hud()
	_show_toast("صنعت 12 سهمًا. رصيدك الآن %d سهمًا." % arrows)
	_show_panel("npc")

func _craft_sword_upgrade() -> void:
	if ore < 4 or wood < 2:
		_show_toast("تحتاج إلى 4 خام و2 خشب لتطوير السيف")
		return
	ore -= 4
	wood -= 2
	bonus_attack += 2
	_apply_player_stats()
	_save_game()
	_show_panel("inventory")

func _show_shop() -> void:
	_show_panel("shop")

func _open_market() -> void:
	_show_panel("market")

func _open_guild_shop() -> void:
	_show_panel("guild_shop")

func _open_warehouse() -> void:
	_show_panel("warehouse")

func _open_barracks() -> void:
	_show_panel("barracks")

func _show_skills() -> void:
	_show_panel("skills")

func _show_inventory() -> void:
	_show_panel("inventory")

func _show_settings() -> void:
	_show_panel("settings")

func _show_characters() -> void:
	_show_panel("character")

func _show_quest() -> void:
	_show_panel("quest")

func _show_home() -> void:
	_show_panel("home")

func _close_panel() -> void:
	if modal_root != null and is_instance_valid(modal_root):
		modal_root.queue_free()
	modal_root = null
	if world_root != null and is_instance_valid(world_root):
		world_root.process_mode = Node.PROCESS_MODE_INHERIT
	if player != null:
		player.virtual_direction = Vector2.ZERO

func _toggle_sound() -> void:
	sound_enabled = not sound_enabled
	_save_game()
	_show_panel("settings")

func _show_toast(message: String) -> void:
	if message.strip_edges().is_empty() or toast_label == null or toast_panel == null:
		return
	if message == last_toast_message and toast_timer > 0.5:
		return
	last_toast_message = message
	toast_label.text = message
	toast_timer = 2.6
	toast_panel.visible = true

func _update_hud() -> void:
	if hp_label == null or player == null or not is_instance_valid(player):
		return
	hp_label.text = "❤️ %d/%d" % [player.health, player.max_health]
	mana_label.text = "✦ %d/%d" % [player.mana, player.max_mana]
	gold_label.text = "◈ %d" % gold
	level_label.text = "م%d" % level
	if resource_summary_label != null:
		resource_summary_label.text = "خشب %d | حجر %d\nحديد %d | أعشاب %d\nبلورات %d | سهام %d" % [wood, stone, ore, herbs, crystals, arrows]
	if resource_capacity_label != null:
		resource_capacity_label.text = "المخزن %d / %d وحدة" % [_stored_resource_units(), _storage_capacity()]
	if fireball_button != null:
		fireball_button.disabled = not unlocked_skills.has("fireball")
		fireball_button.text = "نار" if fireball_cooldown <= 0.0 else "نار %.1f" % fireball_cooldown
	if heal_button != null:
		heal_button.disabled = not unlocked_skills.has("heal")
		heal_button.text = "شفاء" if heal_cooldown <= 0.0 else "شفاء %.1f" % heal_cooldown
	if dash_button != null:
		dash_button.disabled = not unlocked_skills.has("dash")
		dash_button.text = "اندفاع" if dash_cooldown <= 0.0 else "اندفاع %.1f" % dash_cooldown
func _save_game(show_feedback: bool = false) -> bool:
	var player_position := Vector2(780, 790)
	var hp := 150
	var mana := 60
	if player != null and is_instance_valid(player):
		player_position = player.position
		hp = player.health
		mana = player.mana
	var data := {
		"gold": gold,
		"level": level,
		"experience": experience,
		"skill_points": skill_points,
		"health_potions": health_potions,
		"mana_potions": mana_potions,
		"arrows": arrows,
		"wood": wood,
		"stone": stone,
		"herbs": herbs,
		"ore": ore,
		"crystals": crystals,
		"armor_tier": armor_tier,
		"weapon_levels": weapon_levels.duplicate(true),
		"equipped_weapon": equipped_weapon,
		"workers_by_job": workers_by_job.duplicate(true),
		"idle_workers": idle_workers,
		"production_timer": production_timer,
		"raid_timer": raid_timer,
		"raid_wave": raid_wave,
		"soldiers": soldiers,
		"guild_rune_owned": guild_rune_owned,
		"village_buildings": village_buildings.duplicate(true),
		"defense_health": defense_health.duplicate(true),
		"bonus_attack": bonus_attack,
		"bonus_armor": bonus_armor,
		"unlocked_skills": unlocked_skills,
		"current_area": current_area,
		"enemies_defeated": enemies_defeated,
		"bosses_defeated": bosses_defeated,
		"frost_region_unlocked": frost_region_unlocked,
		"highlands_completed": highlands_completed,
		"side_quests_accepted": side_quests_accepted,
		"side_quests_claimed": side_quests_claimed,
		"side_quest_kills": side_quest_kills,
		"side_quest_herbs": side_quest_herbs,
		"side_quest_ore": side_quest_ore,
		"health": hp,
		"mana": mana,
		"player_x": player_position.x,
		"player_y": player_position.y,
		"sound_enabled": sound_enabled
	}
	var save_path := "user://savegame.json"
	var temp_path := "user://savegame.tmp"
	var backup_path := "user://savegame.bak"
	var temp_file := FileAccess.open(temp_path, FileAccess.WRITE)
	if temp_file == null:
		if show_feedback:
			_show_toast("تعذر فتح ملف الحفظ")
		return false
	temp_file.store_string(JSON.stringify(data))
	temp_file.flush()
	var write_error := temp_file.get_error()
	temp_file.close()
	if write_error != OK:
		if show_feedback:
			_show_toast("تعذر كتابة ملف الحفظ")
		return false
	var save_absolute := ProjectSettings.globalize_path(save_path)
	var temp_absolute := ProjectSettings.globalize_path(temp_path)
	var backup_absolute := ProjectSettings.globalize_path(backup_path)
	var primary_exists := FileAccess.file_exists(save_path)
	var primary_is_valid := not _read_save_dictionary(save_path).is_empty() if primary_exists else false
	if primary_exists and primary_is_valid:
		if FileAccess.file_exists(backup_path):
			var remove_backup_error := DirAccess.remove_absolute(backup_absolute)
			if remove_backup_error != OK:
				if show_feedback:
					_show_toast("تعذر تجهيز النسخة الاحتياطية؛ الحفظ السابق لم يتغير")
				return false
		var backup_error := DirAccess.rename_absolute(save_absolute, backup_absolute)
		if backup_error != OK:
			if show_feedback:
				_show_toast("تعذر إنشاء نسخة احتياطية للحفظ")
			return false
	elif primary_exists:
		# Keep the previous known-good backup when the primary file is corrupt.
		var remove_corrupt_error := DirAccess.remove_absolute(save_absolute)
		if remove_corrupt_error != OK:
			if show_feedback:
				_show_toast("تعذر استبدال ملف الحفظ التالف")
			return false
	var save_error := DirAccess.rename_absolute(temp_absolute, save_absolute)
	if save_error != OK:
		if primary_is_valid and FileAccess.file_exists(backup_path):
			DirAccess.rename_absolute(backup_absolute, save_absolute)
		if show_feedback:
			_show_toast("لم يكتمل حفظ التقدم؛ النسخة السابقة محفوظة")
		return false
	has_save = true
	if show_feedback:
		_show_toast("تم حفظ تقدمك بنجاح")
	_update_hud()
	return true
func _read_save_dictionary(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) == TYPE_DICTIONARY:
		return parsed
	return {}

func _load_game() -> void:
	var data: Dictionary = _read_save_dictionary("user://savegame.json")
	if data.is_empty():
		data = _read_save_dictionary("user://savegame.bak")
	if data.is_empty():
		has_save = false
		return
	gold = maxi(0, int(data.get("gold", 120)))
	level = clampi(int(data.get("level", 1)), 1, 99)
	experience = maxi(0, int(data.get("experience", 0)))
	skill_points = maxi(0, int(data.get("skill_points", 2)))
	health_potions = maxi(0, int(data.get("health_potions", 2)))
	mana_potions = maxi(0, int(data.get("mana_potions", 1)))
	wood = maxi(0, int(data.get("wood", 0)))
	stone = maxi(0, int(data.get("stone", 0)))
	arrows = clampi(int(data.get("arrows", 0)), 0, 9999)
	herbs = maxi(0, int(data.get("herbs", 0)))
	ore = maxi(0, int(data.get("ore", 0)))
	crystals = maxi(0, int(data.get("crystals", 0)))
	bonus_attack = maxi(0, int(data.get("bonus_attack", 0)))
	bonus_armor = maxi(0, int(data.get("bonus_armor", 0)))
	armor_tier = clampi(int(data.get("armor_tier", 1 if bonus_armor > 0 else 0)), 0, 3)
	var saved_weapon_levels: Dictionary = data.get("weapon_levels", {})
	weapon_levels = {
		"sword": clampi(int(saved_weapon_levels.get("sword", 1)), 1, 3),
		"bow": clampi(int(saved_weapon_levels.get("bow", 0)), 0, 3),
		"spear": clampi(int(saved_weapon_levels.get("spear", 0)), 0, 3)
	}
	equipped_weapon = String(data.get("equipped_weapon", "sword"))
	if equipped_weapon not in ["sword", "bow", "spear"] or int(weapon_levels.get(equipped_weapon, 0)) <= 0:
		equipped_weapon = "sword"
	var saved_buildings: Dictionary = data.get("village_buildings", {})
	village_buildings.clear()
	for building_id in BUILDING_IDS:
		village_buildings[building_id] = clampi(int(saved_buildings.get(building_id, 0)), 0, 3)
	var saved_defense_health: Dictionary = data.get("defense_health", {})
	defense_health.clear()
	for target_id in DEFENSE_TARGET_IDS:
		var target_max := _defense_target_max_health(target_id)
		if saved_defense_health.has(target_id):
			defense_health[target_id] = clampi(int(saved_defense_health.get(target_id, 0)), 0, target_max)
		else:
			defense_health[target_id] = target_max
	var saved_workers: Dictionary = data.get("workers_by_job", {})
	workers_by_job.clear()
	var remaining_worker_beds := _worker_population_capacity()
	for job_id in WORKER_JOBS:
		var mine_capacity := _building_level(job_id) * 2
		var accepted_workers := mini(int(saved_workers.get(job_id, 0)), mini(mine_capacity, remaining_worker_beds))
		workers_by_job[job_id] = maxi(0, accepted_workers)
		remaining_worker_beds = maxi(0, remaining_worker_beds - workers_by_job[job_id])
	idle_workers = clampi(int(data.get("idle_workers", 0)), 0, remaining_worker_beds)
	production_timer = clampf(float(data.get("production_timer", 0.0)), 0.0, PRODUCTION_INTERVAL)
	raid_timer = clampf(float(data.get("raid_timer", 0.0)), 0.0, 120.0)
	raid_wave = maxi(0, int(data.get("raid_wave", 0)))
	soldiers = clampi(int(data.get("soldiers", 0)), 0, 6)
	guild_rune_owned = bool(data.get("guild_rune_owned", false))
	unlocked_skills.clear()
	for skill in data.get("unlocked_skills", ["fireball"]):
		var skill_name := String(skill)
		if skill_name in ["fireball", "heal", "dash"] and not unlocked_skills.has(skill_name):
			unlocked_skills.append(skill_name)
	if not unlocked_skills.has("fireball"):
		unlocked_skills.append("fireball")
	current_area = String(data.get("current_area", "village"))
	frost_region_unlocked = bool(data.get("frost_region_unlocked", false))
	highlands_completed = bool(data.get("highlands_completed", false))
	if current_area not in ["village", "forest", "dungeon", "highlands"]:
		current_area = "village"
	side_quests_accepted.clear()
	for quest_id in data.get("side_quests_accepted", []):
		var accepted_id := String(quest_id)
		if accepted_id in ["hunt", "herbs", "ore"] and not side_quests_accepted.has(accepted_id):
			side_quests_accepted.append(accepted_id)
	side_quests_claimed.clear()
	for quest_id in data.get("side_quests_claimed", []):
		var claimed_id := String(quest_id)
		if claimed_id in ["hunt", "herbs", "ore"] and not side_quests_claimed.has(claimed_id):
			side_quests_claimed.append(claimed_id)
	side_quest_kills = clampi(int(data.get("side_quest_kills", 0)), 0, 1000)
	side_quest_herbs = clampi(int(data.get("side_quest_herbs", 0)), 0, 1000)
	side_quest_ore = clampi(int(data.get("side_quest_ore", 0)), 0, 1000)
	enemies_defeated = clampi(int(data.get("enemies_defeated", 0)), 0, dungeon_quest_goal)
	bosses_defeated = clampi(int(data.get("bosses_defeated", 0)), 0, 3)
	var max_saved_health := 150 + (level - 1) * 12
	var max_saved_mana := 60 + (level - 1) * 5
	var loaded_health := int(data.get("health", max_saved_health))
	saved_health = clampi(loaded_health, 1, max_saved_health)
	saved_mana = clampi(int(data.get("mana", max_saved_mana)), 0, max_saved_mana)
	saved_player_x = clampf(float(data.get("player_x", 250.0)), 96.0, MAP_WIDTH * TILE_SIZE - 96.0)
	saved_player_y = clampf(float(data.get("player_y", 790.0)), 96.0, MAP_HEIGHT * TILE_SIZE - 96.0)
	if loaded_health <= 0:
		current_area = "village"
		enemies_defeated = 0
		bosses_defeated = 0
		saved_health = maxi(1, int(round(float(max_saved_health) * 0.65)))
		saved_mana = int(round(float(max_saved_mana) * 0.50))
		saved_player_x = 780.0
		saved_player_y = 790.0
	sound_enabled = bool(data.get("sound_enabled", true))
	has_save = true

func _show_home_from_game() -> void:
	_save_game()
	_show_panel("home")
