extends Node2D

const MAP_SIZE := Vector2i(1536, 1024)
const PLAYER_START := Vector2(706.0, 760.0)
const GATE_CENTER := Vector2(704.0, 120.0)

const BUILDING_HOME_PATH := "res://art/environments/guiran_town_pixel_v2/buildings/env_guiran_building_home_front_v2.png"
const BUILDING_SHOP_PATH := "res://art/environments/guiran_town_pixel_v2/buildings/env_guiran_building_material_shop_front_v2.png"

const TILE_PLAZA_PATH := "res://art/environments/guiran_town_pixel_v2/tiles/env_guiran_tile_plaza_patch_v2.png"
const TILE_DOCK_PATH := "res://art/environments/guiran_town_pixel_v2/tiles/env_guiran_tile_riverside_dock_patch_v2.png"
const TILE_BRIDGE_RIVER_PATH := "res://art/environments/guiran_town_pixel_v2/tiles/env_guiran_tile_bridge_river_patch_v2.png"
const TILE_STAIR_RIVER_PATH := "res://art/environments/guiran_town_pixel_v2/tiles/env_guiran_tile_stair_river_patch_v2.png"
const TILE_STONE_SQUARE_PATH := "res://art/environments/guiran_town_pixel_v2/tiles/env_guiran_tile_stone_square_v2.png"
const TILE_DIRT_LANE_PATH := "res://art/environments/guiran_town_pixel_v2/tiles/env_guiran_tile_dirt_lane_v2.png"

const PROP_NOTICE_BOARD_PATH := "res://art/environments/guiran_town_pixel_v2/props/env_guiran_prop_notice_board_v2.png"
const PROP_STALL_FRUIT_PATH := "res://art/environments/guiran_town_pixel_v2/props/env_guiran_prop_market_stall_fruit_v2.png"
const PROP_TREE_PATH := "res://art/environments/guiran_town_pixel_v2/props/env_guiran_prop_tree_round_v2.png"
const PROP_LANTERN_SINGLE_PATH := "res://art/environments/guiran_town_pixel_v2/props/env_guiran_prop_lantern_post_single_v2.png"
const PROP_CLOTHESLINE_PATH := "res://art/environments/guiran_town_pixel_v2/props/env_guiran_prop_clothesline_v2.png"
const PROP_FENCE_PATH := "res://art/environments/guiran_town_pixel_v2/props/sprites/env_guiran_prop_v2_05.png"
const PROP_SHRUB_PINK_PATH := "res://art/environments/guiran_town_pixel_v2/props/sprites/env_guiran_prop_v2_12.png"
const PROP_SHRUB_GREEN_PATH := "res://art/environments/guiran_town_pixel_v2/props/sprites/env_guiran_prop_v2_13.png"
const PROP_STALL_BLUE_PATH := "res://art/environments/guiran_town_pixel_v2/props/sprites/env_guiran_prop_v2_09.png"

@onready var ground_layer: Node2D = %GroundLayer
@onready var structure_layer: Node2D = %StructureLayer
@onready var prop_layer: Node2D = %PropLayer
@onready var player: Node2D = %Player
@onready var player_sprite: Sprite2D = %PlayerSprite
@onready var camera: Camera2D = %TownCamera
@onready var xp_label: Label = %OutfitXpLabel
@onready var prompt_label: Label = %PromptLabel

var blocked_rects: Array[Rect2] = []
var walkable_polygons: Array[PackedVector2Array] = []
var can_enter_forest := false
var player_speed := 170.0
var textures: Dictionary = {}


func _ready() -> void:
	Game.set_mode(&"exploration")
	_load_textures()
	_build_scene()
	_configure_walkable_areas()
	_configure_camera_limits()
	player.position = PLAYER_START
	_update_xp_label()
	_update_prompt()
	_update_player_draw_order()
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, MAP_SIZE), Color(0.41, 0.50, 0.31), true)


func _physics_process(delta: float) -> void:
	_move_player(delta)
	_update_gate_state()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"interact") and can_enter_forest:
		SceneRouter.go_to_battle()
	elif event.is_action_pressed(&"pause"):
		SceneRouter.go_to_main()


func _on_return_button_pressed() -> void:
	SceneRouter.go_to_main()


func _build_scene() -> void:
	_clear_layer(ground_layer)
	_clear_layer(structure_layer)
	_clear_layer(prop_layer)

	# Ground composition follows the confirmed town slice: top road, central plaza, right river, lower board/stall corner.
	_spawn_sprite(ground_layer, textures["stone_square"], Vector2(616.0, 176.0))
	_spawn_sprite(ground_layer, textures["dirt_lane"], Vector2(642.0, 36.0))
	_spawn_sprite(ground_layer, textures["plaza_patch"], Vector2(142.0, 510.0))
	_spawn_sprite(ground_layer, textures["riverside_dock_patch"], Vector2(560.0, 494.0))
	_spawn_sprite(ground_layer, textures["bridge_river_patch"], Vector2(898.0, 520.0))
	_spawn_sprite(ground_layer, textures["stair_river_patch"], Vector2(1178.0, 420.0))

	_spawn_sprite(structure_layer, textures["home"], Vector2(122.0, 292.0), Vector2(0.56, 0.56))
	_spawn_sprite(structure_layer, textures["shop"], Vector2(770.0, 286.0), Vector2(0.56, 0.56))

	_spawn_sprite(prop_layer, textures["tree_round"], Vector2(522.0, 246.0))
	_spawn_sprite(prop_layer, textures["clothesline"], Vector2(1052.0, 380.0))
	_spawn_sprite(prop_layer, textures["stall_fruit"], Vector2(1118.0, 540.0))
	_spawn_sprite(prop_layer, textures["notice_board"], Vector2(980.0, 648.0))
	_spawn_sprite(prop_layer, textures["lantern_single"], Vector2(528.0, 456.0))
	_spawn_sprite(prop_layer, textures["lantern_single"], Vector2(1214.0, 718.0))
	_spawn_sprite(prop_layer, textures["fence"], Vector2(298.0, 632.0))
	_spawn_sprite(prop_layer, textures["fence"], Vector2(336.0, 654.0))
	_spawn_sprite(prop_layer, textures["shrub_pink"], Vector2(462.0, 822.0))
	_spawn_sprite(prop_layer, textures["shrub_green"], Vector2(1130.0, 866.0))


func _configure_walkable_areas() -> void:
	blocked_rects.clear()
	walkable_polygons.clear()

	walkable_polygons.append(
		PackedVector2Array(
			[
				Vector2(646.0, 0.0),
				Vector2(776.0, 0.0),
				Vector2(830.0, 214.0),
				Vector2(806.0, 438.0),
				Vector2(736.0, 526.0),
				Vector2(620.0, 510.0),
				Vector2(594.0, 342.0),
				Vector2(612.0, 110.0)
			]
		)
	)

	walkable_polygons.append(
		PackedVector2Array(
			[
				Vector2(218.0, 554.0),
				Vector2(956.0, 556.0),
				Vector2(1028.0, 670.0),
				Vector2(972.0, 864.0),
				Vector2(460.0, 906.0),
				Vector2(214.0, 816.0),
				Vector2(152.0, 660.0)
			]
		)
	)

	walkable_polygons.append(
		PackedVector2Array(
			[
				Vector2(896.0, 584.0),
				Vector2(1360.0, 584.0),
				Vector2(1452.0, 778.0),
				Vector2(1398.0, 1024.0),
				Vector2(948.0, 1024.0),
				Vector2(862.0, 826.0)
			]
		)
	)

	walkable_polygons.append(
		PackedVector2Array(
			[
				Vector2(548.0, 486.0),
				Vector2(908.0, 486.0),
				Vector2(932.0, 622.0),
				Vector2(660.0, 684.0),
				Vector2(518.0, 618.0)
			]
		)
	)

	blocked_rects.append(Rect2(184.0, 472.0, 290.0, 136.0))
	blocked_rects.append(Rect2(820.0, 470.0, 276.0, 132.0))
	blocked_rects.append(Rect2(974.0, 668.0, 112.0, 126.0))
	blocked_rects.append(Rect2(1124.0, 666.0, 118.0, 122.0))
	blocked_rects.append(Rect2(530.0, 444.0, 84.0, 126.0))
	blocked_rects.append(Rect2(1210.0, 702.0, 46.0, 82.0))
	blocked_rects.append(Rect2(1208.0, 0.0, 328.0, 1024.0))


func _configure_camera_limits() -> void:
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = MAP_SIZE.x
	camera.limit_bottom = MAP_SIZE.y


func _move_player(delta: float) -> void:
	var input_vector := Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	if input_vector.length_squared() > 1.0:
		input_vector = input_vector.normalized()

	if absf(input_vector.x) > 0.01:
		player_sprite.flip_h = input_vector.x < 0.0

	var motion := input_vector * player_speed * delta
	_try_move(Vector2(motion.x, 0.0))
	_try_move(Vector2(0.0, motion.y))
	_update_player_draw_order()


func _try_move(offset: Vector2) -> void:
	if offset == Vector2.ZERO:
		return

	var candidate := player.position + offset
	if _is_walkable(candidate):
		player.position = candidate


func _is_walkable(candidate: Vector2) -> bool:
	var foot_point := candidate
	var body_rect := Rect2(candidate + Vector2(-18.0, -54.0), Vector2(36.0, 54.0))

	if foot_point.x < 12.0 or foot_point.y < 8.0:
		return false
	if foot_point.x > MAP_SIZE.x - 12.0 or foot_point.y > MAP_SIZE.y - 10.0:
		return false

	for rect in blocked_rects:
		if rect.intersects(body_rect):
			return false

	var probe_points := [
		foot_point,
		foot_point + Vector2(-10.0, -4.0),
		foot_point + Vector2(10.0, -4.0),
		foot_point + Vector2(0.0, -18.0)
	]

	for polygon in walkable_polygons:
		var contains_all := true
		for point in probe_points:
			if not Geometry2D.is_point_in_polygon(point, polygon):
				contains_all = false
				break
		if contains_all:
			return true

	return false


func _update_gate_state() -> void:
	var was_in_range := can_enter_forest
	can_enter_forest = player.position.distance_to(GATE_CENTER) < 56.0
	if was_in_range != can_enter_forest:
		_update_prompt()


func _update_xp_label() -> void:
	xp_label.text = "哥哥·剑士熟练度：%s" % Game.sword_outfit_xp


func _update_prompt() -> void:
	if can_enter_forest:
		prompt_label.text = "按 E 前往初始之森。"
	else:
		prompt_label.text = "沿着北侧主路出镇，广场与河边已可探索。"


func _update_player_draw_order() -> void:
	player.z_index = int(player.position.y)


func _load_textures() -> void:
	textures["home"] = _load_png_texture(BUILDING_HOME_PATH)
	textures["shop"] = _load_png_texture(BUILDING_SHOP_PATH)
	textures["plaza_patch"] = _load_png_texture(TILE_PLAZA_PATH)
	textures["riverside_dock_patch"] = _load_png_texture(TILE_DOCK_PATH)
	textures["bridge_river_patch"] = _load_png_texture(TILE_BRIDGE_RIVER_PATH)
	textures["stair_river_patch"] = _load_png_texture(TILE_STAIR_RIVER_PATH)
	textures["stone_square"] = _load_png_texture(TILE_STONE_SQUARE_PATH)
	textures["dirt_lane"] = _load_png_texture(TILE_DIRT_LANE_PATH)
	textures["notice_board"] = _load_png_texture(PROP_NOTICE_BOARD_PATH)
	textures["stall_fruit"] = _load_png_texture(PROP_STALL_FRUIT_PATH)
	textures["tree_round"] = _load_png_texture(PROP_TREE_PATH)
	textures["lantern_single"] = _load_png_texture(PROP_LANTERN_SINGLE_PATH)
	textures["clothesline"] = _load_png_texture(PROP_CLOTHESLINE_PATH)
	textures["fence"] = _load_png_texture(PROP_FENCE_PATH)
	textures["shrub_pink"] = _load_png_texture(PROP_SHRUB_PINK_PATH)
	textures["shrub_green"] = _load_png_texture(PROP_SHRUB_GREEN_PATH)
	textures["stall_blue"] = _load_png_texture(PROP_STALL_BLUE_PATH)


func _clear_layer(layer: Node) -> void:
	for child in layer.get_children():
		child.queue_free()


func _spawn_sprite(
	layer: Node2D, texture: Texture2D, position: Vector2, scale := Vector2.ONE, z_bias := 0
) -> void:
	if texture == null:
		return

	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.centered = false
	sprite.position = position
	sprite.scale = scale
	sprite.z_index = int(position.y + texture.get_height() * scale.y + z_bias)
	layer.add_child(sprite)


func _load_png_texture(path: String) -> Texture2D:
	var image := Image.load_from_file(ProjectSettings.globalize_path(path))
	if image == null:
		push_error("Failed to load png image at %s" % path)
		return null

	return ImageTexture.create_from_image(image)
