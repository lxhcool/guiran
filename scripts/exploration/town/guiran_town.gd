extends Node3D

const HOUSE_DATA := [
	{
		"name": "餐厅",
		"pos": Vector3(-8.0, 0.0, -5.6),
		"size": Vector3(2.7, 1.5, 2.2),
		"color": Color(0.68, 0.42, 0.31),
		"roof": Color(0.45, 0.16, 0.14),
		"accent": Color(0.82, 0.62, 0.34),
		"type": "restaurant"
	},
	{
		"name": "材料店",
		"pos": Vector3(0.0, 0.0, -10.4),
		"size": Vector3(2.6, 1.4, 2.1),
		"color": Color(0.5, 0.43, 0.32),
		"roof": Color(0.26, 0.22, 0.18),
		"accent": Color(0.62, 0.56, 0.44),
		"type": "materials"
	},
	{
		"name": "卫所",
		"pos": Vector3(6.4, 0.0, -8.0),
		"size": Vector3(3.0, 1.6, 2.3),
		"color": Color(0.42, 0.45, 0.41),
		"roof": Color(0.19, 0.24, 0.26),
		"accent": Color(0.82, 0.52, 0.28),
		"type": "guard"
	},
	{
		"name": "训练场",
		"pos": Vector3(11.5, 0.0, -3.2),
		"size": Vector3(3.2, 0.7, 2.9),
		"color": Color(0.55, 0.43, 0.27),
		"roof": Color(0.4, 0.25, 0.16),
		"accent": Color(0.75, 0.3, 0.2),
		"type": "training"
	},
	{
		"name": "素材商店",
		"pos": Vector3(-5.8, 0.0, 0.6),
		"size": Vector3(2.9, 1.55, 2.3),
		"color": Color(0.54, 0.38, 0.3),
		"roof": Color(0.18, 0.34, 0.31),
		"accent": Color(0.38, 0.75, 0.66),
		"type": "shop"
	},
	{
		"name": "村长家",
		"pos": Vector3(4.2, 0.0, 0.8),
		"size": Vector3(3.0, 1.55, 2.4),
		"color": Color(0.62, 0.52, 0.38),
		"roof": Color(0.25, 0.28, 0.25),
		"accent": Color(0.86, 0.8, 0.58),
		"type": "elder"
	},
	{
		"name": "染坊",
		"pos": Vector3(-4.5, 0.0, 6.1),
		"size": Vector3(2.6, 1.35, 2.0),
		"color": Color(0.52, 0.36, 0.52),
		"roof": Color(0.22, 0.18, 0.32),
		"accent": Color(0.84, 0.44, 0.72),
		"type": "dye"
	},
	{
		"name": "主角家",
		"pos": Vector3(1.0, 0.0, 10.7),
		"size": Vector3(2.6, 1.45, 2.1),
		"color": Color(0.57, 0.44, 0.32),
		"roof": Color(0.36, 0.17, 0.12),
		"accent": Color(0.4, 0.64, 0.95),
		"type": "home"
	},
	{
		"name": "图鉴馆",
		"pos": Vector3(4.5, 0.0, 17.9),
		"size": Vector3(3.1, 1.65, 2.4),
		"color": Color(0.45, 0.48, 0.55),
		"roof": Color(0.18, 0.21, 0.33),
		"accent": Color(0.88, 0.86, 0.68),
		"type": "archive"
	}
]

const LABEL_DATA := [
	{"name": "村口 / 结界边缘", "pos": Vector3(0.0, 0.05, -16.0)},
	{"name": "广场 / 公告板", "pos": Vector3(0.0, 0.05, -5.4)},
	{"name": "河边 / 钓鱼点", "pos": Vector3(-4.5, 0.05, 15.0)}
]

@onready var xp_label: Label = %OutfitXpLabel
@onready var prompt_label: Label = %PromptLabel
@onready var player: CharacterBody3D = %PlayerExplorer
@onready var forest_gate: Area3D = %ForestGate
@onready var camera: Camera3D = %TownCamera

var can_enter_forest := false
var camera_offset := Vector3(7.2, 8.8, 7.2)


func _ready() -> void:
	Game.set_mode(&"exploration")
	_build_town_map()
	_snap_camera_to_player()
	_update_xp_label()
	_update_prompt()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"interact") and can_enter_forest:
		SceneRouter.go_to_battle()
	elif event.is_action_pressed(&"pause"):
		SceneRouter.go_to_main()


func _process(delta: float) -> void:
	_update_camera(delta)


func _physics_process(_delta: float) -> void:
	var distance := player.global_position.distance_to(forest_gate.global_position)
	var was_in_range := can_enter_forest
	can_enter_forest = distance < 3.0

	if was_in_range != can_enter_forest:
		_update_prompt()


func _on_return_button_pressed() -> void:
	SceneRouter.go_to_main()


func _update_camera(delta: float) -> void:
	var target := player.global_position + camera_offset
	target.x = clampf(target.x, -6.2, 15.0)
	target.z = clampf(target.z, -12.0, 24.0)
	camera.global_position = camera.global_position.lerp(target, 1.0 - exp(-5.5 * delta))
	_look_at_player()


func _snap_camera_to_player() -> void:
	var target := player.global_position + camera_offset
	target.x = clampf(target.x, -6.2, 15.0)
	target.z = clampf(target.z, -12.0, 24.0)
	camera.global_position = target
	_look_at_player()


func _look_at_player() -> void:
	camera.look_at(player.global_position + Vector3(0.0, 0.45, 0.0), Vector3.UP)


func _build_town_map() -> void:
	_make_ground()
	_make_path(Vector3(0.0, 0.03, 0.3), Vector3(2.6, 0.08, 34.5), Color(0.5, 0.43, 0.34), true)
	_make_path(Vector3(-3.0, 0.04, -5.4), Vector3(12.0, 0.08, 1.8), Color(0.5, 0.43, 0.34), false)
	_make_path(Vector3(5.9, 0.04, -5.8), Vector3(1.8, 0.08, 6.7), Color(0.5, 0.43, 0.34), true)
	_make_path(Vector3(-3.8, 0.04, 2.9), Vector3(1.7, 0.08, 6.8), Color(0.5, 0.43, 0.34), true)
	_make_path_border(Vector3(0.0, 0.08, 0.3), Vector3(3.3, 0.12, 35.4))
	_make_path_border(Vector3(-3.0, 0.08, -5.4), Vector3(12.8, 0.12, 2.5))
	_make_path_border(Vector3(5.9, 0.08, -5.8), Vector3(2.5, 0.12, 7.4))
	_make_path_border(Vector3(-3.8, 0.08, 2.9), Vector3(2.4, 0.12, 7.5))
	_make_river()
	_make_square()
	_make_forest_gate()
	_make_grass_accents()
	_make_foreground_depth()

	for house in HOUSE_DATA:
		_make_house(house)

	for label in LABEL_DATA:
		_make_label(label["name"], label["pos"] + Vector3(0.0, 1.2, 0.0), 0.42)

	_make_notice_board(Vector3(0.0, 0.0, -5.1))
	_make_fishing_spot(Vector3(-7.8, 0.0, 15.0))
	_make_bridge(Vector3(-2.6, 0.12, 14.8))
	_make_town_props()
	_make_square_props()


func _make_ground() -> void:
	_make_box("草地基底", Vector3(0.0, -0.12, 0.3), Vector3(25.5, 0.24, 38.5), Color(0.28, 0.42, 0.31))
	_make_box(
		"远山雾色底", Vector3(0.0, -0.08, -20.3), Vector3(27.0, 0.18, 1.2), Color(0.36, 0.47, 0.45)
	)


func _make_square() -> void:
	_make_box("中央广场", Vector3(0.0, 0.02, -5.4), Vector3(7.2, 0.08, 5.4), Color(0.55, 0.5, 0.43))
	_make_box("广场石井", Vector3(0.0, 0.22, -5.4), Vector3(0.9, 0.4, 0.9), Color(0.42, 0.45, 0.45))
	_make_box(
		"广场边石左", Vector3(-3.55, 0.12, -5.4), Vector3(0.18, 0.22, 5.2), Color(0.41, 0.39, 0.35)
	)
	_make_box("广场边石右", Vector3(3.55, 0.12, -5.4), Vector3(0.18, 0.22, 5.2), Color(0.41, 0.39, 0.35))
	_make_box("广场边石上", Vector3(0.0, 0.12, -8.0), Vector3(7.0, 0.22, 0.18), Color(0.41, 0.39, 0.35))
	_make_box("广场边石下", Vector3(0.0, 0.12, -2.8), Vector3(7.0, 0.22, 0.18), Color(0.41, 0.39, 0.35))
	_make_square_paving()


func _make_river() -> void:
	_make_box("河流", Vector3(-4.8, 0.0, 14.9), Vector3(17.5, 0.08, 1.4), Color(0.28, 0.58, 0.62))
	_make_box("河岸上", Vector3(-4.8, 0.05, 13.9), Vector3(18.0, 0.08, 0.3), Color(0.49, 0.43, 0.31))
	_make_box("河岸下", Vector3(-4.8, 0.05, 15.9), Vector3(18.0, 0.08, 0.3), Color(0.49, 0.43, 0.31))
	_make_box(
		"浅水亮带", Vector3(-4.8, 0.045, 14.9), Vector3(17.2, 0.02, 0.45), Color(0.46, 0.76, 0.78)
	)
	_make_box(
		"深水带", Vector3(-4.8, 0.025, 14.9), Vector3(17.0, 0.035, 0.62), Color(0.18, 0.44, 0.54)
	)
	_make_collision_box("河流左段碰撞", Vector3(-8.7, 0.45, 14.9), Vector3(9.5, 0.9, 1.5))
	_make_collision_box("河流右段碰撞", Vector3(1.35, 0.45, 14.9), Vector3(5.2, 0.9, 1.5))
	_make_river_stones()
	_make_reeds(Vector3(-10.8, 0.0, 14.0), 4)
	_make_reeds(Vector3(5.8, 0.0, 15.9), 3)


func _make_forest_gate() -> void:
	_make_box("结界柱左", Vector3(-1.6, 0.7, -17.1), Vector3(0.35, 1.4, 0.35), Color(0.3, 0.42, 0.38))
	_make_box("结界柱右", Vector3(1.6, 0.7, -17.1), Vector3(0.35, 1.4, 0.35), Color(0.3, 0.42, 0.38))
	_make_box("结界横梁", Vector3(0.0, 1.45, -17.1), Vector3(3.6, 0.28, 0.32), Color(0.32, 0.46, 0.42))


func _make_house(house: Dictionary) -> void:
	var label: String = house["name"]
	var pos: Vector3 = house["pos"]
	var size: Vector3 = house["size"]
	var color: Color = house["color"]
	var roof_color: Color = house["roof"]
	var accent: Color = house["accent"]
	var house_type: String = house["type"]
	var body_size := Vector3(size.x * 1.28, size.y * 1.9, size.z * 1.28)
	var roof_size := Vector3(body_size.x + 0.75, 0.75, body_size.z + 0.75)
	_make_box(label + "主体", pos + Vector3(0.0, body_size.y * 0.5, 0.0), body_size, color, true)
	_make_box(label + "屋顶", pos + Vector3(0.0, body_size.y + 0.38, 0.0), roof_size, roof_color)
	_make_box(
		label + "屋脊",
		pos + Vector3(0.0, body_size.y + 0.82, 0.0),
		Vector3(roof_size.x * 0.82, 0.14, 0.18),
		roof_color.lightened(0.12)
	)
	_make_box(
		label + "檐口左",
		pos + Vector3(-roof_size.x * 0.44, body_size.y + 0.06, 0.0),
		Vector3(0.12, 0.42, roof_size.z * 0.92),
		roof_color.darkened(0.1)
	)
	_make_box(
		label + "檐口右",
		pos + Vector3(roof_size.x * 0.44, body_size.y + 0.06, 0.0),
		Vector3(0.12, 0.42, roof_size.z * 0.92),
		roof_color.darkened(0.1)
	)
	_make_box(
		label + "檐影前",
		pos + Vector3(0.0, body_size.y + 0.06, roof_size.z * 0.42),
		Vector3(roof_size.x * 0.88, 0.14, 0.1),
		roof_color.darkened(0.22)
	)
	_make_box(
		label + "檐影后",
		pos + Vector3(0.0, body_size.y + 0.06, -roof_size.z * 0.42),
		Vector3(roof_size.x * 0.88, 0.14, 0.1),
		roof_color.darkened(0.22)
	)
	_make_roof_tiles(label, pos, body_size, roof_size, roof_color)
	_make_house_frame(label, pos, body_size, color, accent)
	_make_box(
		label + "门",
		pos + Vector3(0.0, 0.62, body_size.z * 0.5 + 0.04),
		Vector3(0.58, 1.22, 0.09),
		Color(0.18, 0.12, 0.08)
	)
	_make_box(
		label + "门框",
		pos + Vector3(0.0, 0.97, body_size.z * 0.5 + 0.08),
		Vector3(0.82, 0.14, 0.08),
		accent
	)
	_make_box(
		label + "窗左",
		pos + Vector3(-body_size.x * 0.26, 1.18, body_size.z * 0.5 + 0.06),
		Vector3(0.52, 0.52, 0.06),
		accent.lightened(0.18)
	)
	_make_box(
		label + "窗右",
		pos + Vector3(body_size.x * 0.26, 1.18, body_size.z * 0.5 + 0.06),
		Vector3(0.52, 0.52, 0.06),
		accent.lightened(0.18)
	)
	_make_box(
		label + "基座",
		pos + Vector3(0.0, 0.08, 0.0),
		Vector3(body_size.x * 1.05, 0.16, body_size.z * 1.05),
		color.darkened(0.18)
	)
	_make_house_front_props(label, pos, body_size, accent, house_type)
	_make_label(label, pos + Vector3(0.0, body_size.y + 1.25, 0.0), 0.3)


func _make_notice_board(pos: Vector3) -> void:
	_make_box(
		"公告板", pos + Vector3(0.0, 0.55, -1.25), Vector3(1.2, 0.8, 0.12), Color(0.45, 0.28, 0.17)
	)
	_make_collision_box("公告板碰撞", pos + Vector3(0.0, 0.5, -1.25), Vector3(1.3, 1.0, 0.35))
	_make_label("公告板", pos + Vector3(0.0, 1.45, -1.25), 0.3)


func _make_fishing_spot(pos: Vector3) -> void:
	_make_box(
		"钓鱼木台", pos + Vector3(0.0, 0.18, 0.0), Vector3(1.8, 0.18, 0.9), Color(0.43, 0.3, 0.18)
	)
	_make_collision_box("钓鱼木台碰撞", pos + Vector3(0.0, 0.25, 0.0), Vector3(1.9, 0.5, 1.0))
	_make_label("钓鱼点", pos + Vector3(0.0, 1.05, 0.0), 0.32)


func _make_bridge(pos: Vector3) -> void:
	_make_box("小桥", pos, Vector3(1.8, 0.22, 1.9), Color(0.5, 0.34, 0.2))
	_make_box(
		"桥栏左", pos + Vector3(-0.72, 0.42, 0.0), Vector3(0.08, 0.42, 1.82), Color(0.38, 0.24, 0.14)
	)
	_make_box(
		"桥栏右", pos + Vector3(0.72, 0.42, 0.0), Vector3(0.08, 0.42, 1.82), Color(0.38, 0.24, 0.14)
	)
	_make_box(
		"桥栏上横左", pos + Vector3(-0.72, 0.65, 0.0), Vector3(0.08, 0.08, 1.82), Color(0.56, 0.38, 0.22)
	)
	_make_box(
		"桥栏上横右", pos + Vector3(0.72, 0.65, 0.0), Vector3(0.08, 0.08, 1.82), Color(0.56, 0.38, 0.22)
	)


func _make_town_props() -> void:
	var trees := [
		Vector3(-10.9, 0.0, -14.1),
		Vector3(10.9, 0.0, -13.1),
		Vector3(-10.2, 0.0, 2.9),
		Vector3(10.4, 0.0, 3.8),
		Vector3(-9.3, 0.0, 10.9),
		Vector3(9.3, 0.0, 13.0),
		Vector3(-10.7, 0.0, 17.6),
		Vector3(10.9, 0.0, 19.5)
	]
	for pos in trees:
		_make_tree(pos)

	var lanterns := [
		Vector3(-2.8, 0.0, -11.0),
		Vector3(2.8, 0.0, -11.0),
		Vector3(-4.1, 0.0, -3.4),
		Vector3(4.1, 0.0, -3.4),
		Vector3(-2.3, 0.0, 6.4),
		Vector3(2.3, 0.0, 6.4),
		Vector3(-2.0, 0.0, 11.7),
		Vector3(2.0, 0.0, 11.7)
	]
	for pos in lanterns:
		_make_lantern(pos)

	var crates := [
		Vector3(-6.7, 0.0, 1.9),
		Vector3(-5.4, 0.0, 2.2),
		Vector3(6.2, 0.0, -10.8),
		Vector3(7.4, 0.0, -10.2),
		Vector3(4.1, 0.0, 15.8)
	]
	for pos in crates:
		_make_crate(pos)


func _make_tree(pos: Vector3) -> void:
	_make_box("树干", pos + Vector3(0.0, 0.45, 0.0), Vector3(0.25, 0.9, 0.25), Color(0.32, 0.2, 0.12))
	_make_box(
		"树冠下层", pos + Vector3(0.0, 1.08, 0.0), Vector3(0.9, 0.85, 0.9), Color(0.2, 0.42, 0.27)
	)
	_make_box(
		"树冠上层", pos + Vector3(0.0, 1.56, 0.0), Vector3(0.62, 0.58, 0.62), Color(0.23, 0.47, 0.3)
	)
	_make_collision_box("树木碰撞", pos + Vector3(0.0, 0.7, 0.0), Vector3(0.82, 1.4, 0.82))


func _make_lantern(pos: Vector3) -> void:
	_make_box("灯柱", pos + Vector3(0.0, 0.55, 0.0), Vector3(0.12, 1.1, 0.12), Color(0.25, 0.16, 0.1))
	_make_box(
		"灯笼", pos + Vector3(0.0, 1.2, 0.0), Vector3(0.32, 0.42, 0.32), Color(0.85, 0.42, 0.22)
	)
	_make_box(
		"灯笼顶", pos + Vector3(0.0, 1.48, 0.0), Vector3(0.12, 0.12, 0.12), Color(0.48, 0.3, 0.14)
	)
	_make_collision_box("灯柱碰撞", pos + Vector3(0.0, 0.55, 0.0), Vector3(0.38, 1.1, 0.38))


func _make_crate(pos: Vector3) -> void:
	_make_box(
		"木箱", pos + Vector3(0.0, 0.26, 0.0), Vector3(0.52, 0.52, 0.52), Color(0.46, 0.31, 0.18)
	)
	_make_collision_box("木箱碰撞", pos + Vector3(0.0, 0.26, 0.0), Vector3(0.56, 0.56, 0.56))


func _make_square_props() -> void:
	_make_bench(Vector3(-1.8, 0.0, -7.4), false)
	_make_bench(Vector3(1.85, 0.0, -7.4), true)
	_make_stall(Vector3(-5.6, 0.0, -4.1), Color(0.78, 0.45, 0.32))
	_make_stall(Vector3(5.5, 0.0, -4.0), Color(0.38, 0.58, 0.72))


func _make_bench(pos: Vector3, flipped: bool) -> void:
	var sign := -1.0 if flipped else 1.0
	_make_box(
		"长椅座面", pos + Vector3(0.0, 0.34, 0.0), Vector3(1.05, 0.1, 0.34), Color(0.48, 0.33, 0.18)
	)
	_make_box(
		"长椅靠背",
		pos + Vector3(0.0, 0.58, -0.12 * sign),
		Vector3(1.05, 0.28, 0.08),
		Color(0.4, 0.27, 0.15)
	)
	_make_box(
		"长椅腿左", pos + Vector3(-0.36, 0.18, 0.0), Vector3(0.08, 0.36, 0.08), Color(0.24, 0.18, 0.12)
	)
	_make_box(
		"长椅腿右", pos + Vector3(0.36, 0.18, 0.0), Vector3(0.08, 0.36, 0.08), Color(0.24, 0.18, 0.12)
	)
	_make_collision_box("长椅碰撞", pos + Vector3(0.0, 0.35, 0.0), Vector3(1.1, 0.72, 0.42))


func _make_stall(pos: Vector3, cloth_color: Color) -> void:
	_make_box(
		"摊位桌面", pos + Vector3(0.0, 0.62, 0.0), Vector3(1.25, 0.12, 0.88), Color(0.54, 0.37, 0.22)
	)
	_make_box(
		"摊位桌腿左前", pos + Vector3(-0.48, 0.3, 0.28), Vector3(0.08, 0.6, 0.08), Color(0.34, 0.22, 0.12)
	)
	_make_box(
		"摊位桌腿右前", pos + Vector3(0.48, 0.3, 0.28), Vector3(0.08, 0.6, 0.08), Color(0.34, 0.22, 0.12)
	)
	_make_box(
		"摊位桌腿左后",
		pos + Vector3(-0.48, 0.3, -0.28),
		Vector3(0.08, 0.6, 0.08),
		Color(0.34, 0.22, 0.12)
	)
	_make_box(
		"摊位桌腿右后", pos + Vector3(0.48, 0.3, -0.28), Vector3(0.08, 0.6, 0.08), Color(0.34, 0.22, 0.12)
	)
	_make_box("摊位棚布", pos + Vector3(0.0, 1.28, 0.0), Vector3(1.45, 0.16, 1.05), cloth_color)
	_make_box(
		"摊位棚柱左", pos + Vector3(-0.52, 0.95, 0.0), Vector3(0.08, 0.7, 0.08), Color(0.34, 0.22, 0.12)
	)
	_make_box(
		"摊位棚柱右", pos + Vector3(0.52, 0.95, 0.0), Vector3(0.08, 0.7, 0.08), Color(0.34, 0.22, 0.12)
	)
	_make_collision_box("摊位碰撞", pos + Vector3(0.0, 0.72, 0.0), Vector3(1.45, 1.45, 1.08))


func _make_reeds(origin: Vector3, count: int) -> void:
	for i in count:
		var offset := Vector3(float(i) * 0.28, 0.0, sin(float(i)) * 0.18)
		_make_box(
			"芦苇束",
			origin + offset + Vector3(0.0, 0.22, 0.0),
			Vector3(0.12, 0.45, 0.12),
			Color(0.52, 0.66, 0.28)
		)


func _make_square_paving() -> void:
	for x in range(-2, 3):
		for z in range(-1, 2):
			if x == 0 and z == 0:
				continue
			var slab_color := Color(0.61, 0.57, 0.49) if (x + z) % 2 == 0 else Color(0.5, 0.46, 0.4)
			var offset := Vector3(float(x) * 1.18, 0.08, -5.4 + float(z) * 1.1)
			_make_box("广场石板", offset, Vector3(0.92, 0.05, 0.78), slab_color)

	_make_box(
		"井边石圈上", Vector3(0.0, 0.12, -4.62), Vector3(1.35, 0.05, 0.16), Color(0.46, 0.43, 0.39)
	)
	_make_box(
		"井边石圈下", Vector3(0.0, 0.12, -6.18), Vector3(1.35, 0.05, 0.16), Color(0.46, 0.43, 0.39)
	)
	_make_box(
		"井边石圈左", Vector3(-0.74, 0.12, -5.4), Vector3(0.16, 0.05, 1.3), Color(0.46, 0.43, 0.39)
	)
	_make_box("井边石圈右", Vector3(0.74, 0.12, -5.4), Vector3(0.16, 0.05, 1.3), Color(0.46, 0.43, 0.39))


func _make_river_stones() -> void:
	var stone_xs: Array[float] = [-11.6, -9.8, -8.2, -6.4, -4.8, -1.2, 0.8, 2.9, 5.0]
	for x in stone_xs:
		_make_box(
			"上河岸石", Vector3(x, 0.11, 14.18), Vector3(0.68, 0.1, 0.22), Color(0.43, 0.41, 0.38)
		)
		_make_box(
			"下河岸石",
			Vector3(x + 0.22, 0.11, 15.62),
			Vector3(0.74, 0.1, 0.22),
			Color(0.39, 0.37, 0.34)
		)

	var sparkles: Array[Vector3] = [
		Vector3(-9.6, 0.07, 14.88),
		Vector3(-6.8, 0.07, 14.98),
		Vector3(-3.2, 0.07, 14.82),
		Vector3(2.6, 0.07, 15.02),
		Vector3(5.5, 0.07, 14.84)
	]
	for pos in sparkles:
		_make_box("水面高光", pos, Vector3(0.48, 0.015, 0.08), Color(0.72, 0.88, 0.86))


func _make_path_border(pos: Vector3, size: Vector3) -> void:
	_make_box(
		"路沿",
		pos + Vector3(-size.x * 0.5 - 0.08, 0.0, 0.0),
		Vector3(0.14, 0.12, size.z),
		Color(0.42, 0.39, 0.34)
	)
	_make_box(
		"路沿",
		pos + Vector3(size.x * 0.5 + 0.08, 0.0, 0.0),
		Vector3(0.14, 0.12, size.z),
		Color(0.42, 0.39, 0.34)
	)


func _make_house_front_props(
	label: String, pos: Vector3, body_size: Vector3, accent: Color, house_type: String
) -> void:
	var front := pos + Vector3(0.0, 0.0, body_size.z * 0.5 + 0.42)
	_make_box(
		label + "招牌柱",
		front + Vector3(-0.78, 0.8, 0.0),
		Vector3(0.09, 1.6, 0.09),
		Color(0.28, 0.18, 0.1)
	)
	_make_box(label + "招牌板", front + Vector3(-0.78, 1.34, 0.0), Vector3(0.42, 0.28, 0.08), accent)
	_make_box(
		label + "门前棚",
		front + Vector3(0.0, 1.54, -0.08),
		Vector3(1.45, 0.08, 0.58),
		accent.darkened(0.08)
	)
	_make_box(
		label + "门前棚柱左",
		front + Vector3(-0.58, 0.86, 0.0),
		Vector3(0.08, 1.16, 0.08),
		Color(0.34, 0.22, 0.12)
	)
	_make_box(
		label + "门前棚柱右",
		front + Vector3(0.58, 0.86, 0.0),
		Vector3(0.08, 1.16, 0.08),
		Color(0.34, 0.22, 0.12)
	)
	_make_collision_box(label + "前景碰撞", front + Vector3(0.0, 0.28, -0.18), Vector3(1.1, 0.56, 0.92))

	match house_type:
		"restaurant":
			_make_box(
				label + "棚布", front + Vector3(0.55, 1.12, 0.0), Vector3(0.92, 0.12, 0.58), accent
			)
			_make_box(
				label + "餐桌",
				front + Vector3(0.55, 0.42, 0.0),
				Vector3(0.72, 0.12, 0.48),
				Color(0.52, 0.34, 0.2)
			)
			_make_box(
				label + "灯牌",
				front + Vector3(-0.16, 1.0, 0.1),
				Vector3(0.32, 0.42, 0.08),
				Color(0.88, 0.62, 0.26)
			)
		"materials":
			_make_crate(front + Vector3(0.42, 0.0, -0.05))
			_make_crate(front + Vector3(0.92, 0.0, 0.1))
			_make_box(
				label + "木材堆",
				front + Vector3(-0.15, 0.28, 0.0),
				Vector3(0.58, 0.38, 0.34),
				Color(0.5, 0.35, 0.18)
			)
		"guard":
			_make_box(
				label + "旗帜", front + Vector3(0.65, 1.48, 0.0), Vector3(0.14, 0.54, 0.08), accent
			)
			_make_box(
				label + "岗哨鼓",
				front + Vector3(-0.12, 0.46, 0.0),
				Vector3(0.42, 0.42, 0.42),
				Color(0.42, 0.26, 0.15)
			)
		"training":
			_make_box(
				label + "木桩",
				front + Vector3(0.0, 0.5, 0.0),
				Vector3(0.26, 1.0, 0.26),
				Color(0.34, 0.22, 0.14)
			)
			_make_box(
				label + "木桩横杆",
				front + Vector3(0.42, 0.86, 0.0),
				Vector3(0.72, 0.12, 0.12),
				Color(0.42, 0.27, 0.15)
			)
		"shop":
			_make_stall(front + Vector3(0.7, 0.0, 0.0), accent)
			_make_box(
				label + "货架",
				front + Vector3(-0.1, 0.52, 0.0),
				Vector3(0.54, 0.84, 0.26),
				Color(0.46, 0.3, 0.18)
			)
		"elder":
			_make_box(
				label + "门牌", front + Vector3(0.65, 0.92, 0.0), Vector3(0.42, 0.46, 0.08), accent
			)
			_make_box(
				label + "石阶",
				front + Vector3(0.0, 0.14, -0.14),
				Vector3(1.24, 0.16, 0.54),
				Color(0.44, 0.42, 0.38)
			)
		"dye":
			_make_box(
				label + "染布杆",
				front + Vector3(0.58, 1.3, 0.0),
				Vector3(1.1, 0.08, 0.08),
				Color(0.36, 0.24, 0.16)
			)
			_make_box(
				label + "染布", front + Vector3(0.58, 0.96, 0.0), Vector3(0.48, 0.68, 0.08), accent
			)
			_make_box(
				label + "染桶",
				front + Vector3(-0.12, 0.26, 0.0),
				Vector3(0.34, 0.34, 0.34),
				Color(0.24, 0.2, 0.28)
			)
		"home":
			_make_box(
				label + "门前石阶",
				front + Vector3(0.0, 0.12, -0.18),
				Vector3(0.92, 0.18, 0.72),
				Color(0.42, 0.4, 0.36)
			)
			_make_box(
				label + "门前盆栽左",
				front + Vector3(-0.52, 0.22, 0.0),
				Vector3(0.28, 0.24, 0.28),
				accent
			)
			_make_box(
				label + "门前盆栽右", front + Vector3(0.52, 0.22, 0.0), Vector3(0.28, 0.24, 0.28), accent
			)
			_make_box(
				label + "晒台",
				front + Vector3(1.08, 0.16, 0.0),
				Vector3(0.68, 0.14, 0.58),
				Color(0.56, 0.42, 0.24)
			)
		"archive":
			_make_box(
				label + "石牌", front + Vector3(0.0, 0.56, 0.0), Vector3(0.78, 1.12, 0.12), accent
			)
			_make_box(
				label + "台阶",
				front + Vector3(0.0, 0.14, -0.12),
				Vector3(1.42, 0.16, 0.58),
				Color(0.46, 0.46, 0.48)
			)
			_make_box(
				label + "柱左",
				front + Vector3(-0.54, 0.86, 0.0),
				Vector3(0.16, 1.2, 0.16),
				Color(0.72, 0.72, 0.68)
			)
			_make_box(
				label + "柱右",
				front + Vector3(0.54, 0.86, 0.0),
				Vector3(0.16, 1.2, 0.16),
				Color(0.72, 0.72, 0.68)
			)


func _make_house_frame(
	label: String, pos: Vector3, body_size: Vector3, wall_color: Color, accent: Color
) -> void:
	var beam_color := wall_color.darkened(0.24)
	var side_z := body_size.z * 0.46
	var side_x := body_size.x * 0.46
	_make_box(
		label + "角柱左前",
		pos + Vector3(-side_x, body_size.y * 0.5, side_z),
		Vector3(0.12, body_size.y, 0.12),
		beam_color
	)
	_make_box(
		label + "角柱右前",
		pos + Vector3(side_x, body_size.y * 0.5, side_z),
		Vector3(0.12, body_size.y, 0.12),
		beam_color
	)
	_make_box(
		label + "角柱左后",
		pos + Vector3(-side_x, body_size.y * 0.5, -side_z),
		Vector3(0.12, body_size.y, 0.12),
		beam_color
	)
	_make_box(
		label + "角柱右后",
		pos + Vector3(side_x, body_size.y * 0.5, -side_z),
		Vector3(0.12, body_size.y, 0.12),
		beam_color
	)
	_make_box(
		label + "腰线前",
		pos + Vector3(0.0, body_size.y * 0.54, body_size.z * 0.5 + 0.01),
		Vector3(body_size.x * 0.88, 0.08, 0.08),
		accent.darkened(0.18)
	)
	_make_box(
		label + "檐梁前",
		pos + Vector3(0.0, body_size.y * 0.88, body_size.z * 0.5 + 0.01),
		Vector3(body_size.x * 0.92, 0.08, 0.08),
		beam_color
	)
	_make_box(
		label + "窗台左",
		pos + Vector3(-body_size.x * 0.26, 0.88, body_size.z * 0.5 + 0.08),
		Vector3(0.58, 0.08, 0.08),
		beam_color
	)
	_make_box(
		label + "窗台右",
		pos + Vector3(body_size.x * 0.26, 0.88, body_size.z * 0.5 + 0.08),
		Vector3(0.58, 0.08, 0.08),
		beam_color
	)
	_make_box(
		label + "侧窗左",
		pos + Vector3(-body_size.x * 0.5 - 0.04, 1.06, 0.0),
		Vector3(0.06, 0.52, 0.68),
		accent.lightened(0.08)
	)
	_make_box(
		label + "侧窗右",
		pos + Vector3(body_size.x * 0.5 + 0.04, 1.06, 0.0),
		Vector3(0.06, 0.52, 0.68),
		accent.lightened(0.08)
	)


func _make_path(pos: Vector3, size: Vector3, color: Color, vertical: bool) -> void:
	_make_box("石板路基底", pos, size, color)

	var long_axis := size.z if vertical else size.x
	var short_axis := size.x if vertical else size.z
	var slab_len := 1.45
	var slab_gap := 0.18
	var start := -long_axis * 0.5 + slab_len * 0.5 + 0.22
	var count := int(floor((long_axis - 0.3) / (slab_len + slab_gap)))

	for i in count:
		var offset := start + float(i) * (slab_len + slab_gap)
		var slab_color := color.lightened(0.05) if i % 2 == 0 else color.darkened(0.04)
		var slab_size := (
			Vector3(short_axis * 0.82, 0.045, slab_len)
			if vertical
			else Vector3(slab_len, 0.045, short_axis * 0.82)
		)
		var slab_pos := (
			pos + (Vector3(0.0, 0.06, offset) if vertical else Vector3(offset, 0.06, 0.0))
		)
		_make_box("石板块", slab_pos, slab_size, slab_color)

	var edge_strip_size := (
		Vector3(short_axis * 0.12, 0.03, long_axis * 0.95)
		if vertical
		else Vector3(long_axis * 0.95, 0.03, short_axis * 0.12)
	)
	if vertical:
		_make_box(
			"石板路磨损左",
			pos + Vector3(-short_axis * 0.26, 0.05, 0.0),
			edge_strip_size,
			color.darkened(0.08)
		)
		_make_box(
			"石板路磨损右",
			pos + Vector3(short_axis * 0.26, 0.05, 0.0),
			edge_strip_size,
			color.darkened(0.08)
		)
	else:
		_make_box(
			"石板路磨损上",
			pos + Vector3(0.0, 0.05, -short_axis * 0.26),
			edge_strip_size,
			color.darkened(0.08)
		)
		_make_box(
			"石板路磨损下",
			pos + Vector3(0.0, 0.05, short_axis * 0.26),
			edge_strip_size,
			color.darkened(0.08)
		)


func _make_box(
	label: String, pos: Vector3, size: Vector3, color: Color, add_collision := false
) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.86

	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material

	var instance := MeshInstance3D.new()
	instance.name = label
	instance.mesh = mesh
	instance.position = pos
	add_child(instance)

	if add_collision:
		var body := StaticBody3D.new()
		body.name = label + "碰撞"
		body.position = pos
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = size
		shape.shape = box
		body.add_child(shape)
		add_child(body)

	return instance


func _make_roof_tiles(
	label: String, pos: Vector3, body_size: Vector3, roof_size: Vector3, roof_color: Color
) -> void:
	var row_count: int = 4
	for i in row_count:
		var t: float = float(i) / float(max(1, row_count - 1))
		var row_z: float = lerpf(-roof_size.z * 0.36, roof_size.z * 0.36, t)
		var row_y: float = body_size.y + 0.5 - absf(t - 0.5) * 0.12
		var row_color: Color = (
			roof_color.lightened(0.08) if i % 2 == 0 else roof_color.darkened(0.05)
		)
		_make_box(
			label + "瓦片行",
			pos + Vector3(0.0, row_y, row_z),
			Vector3(roof_size.x * 0.9, 0.08, 0.18),
			row_color
		)


func _make_grass_accents() -> void:
	var tufts: Array[Vector3] = [
		Vector3(-6.3, 0.0, -1.2),
		Vector3(-7.1, 0.0, 4.2),
		Vector3(-0.9, 0.0, 7.5),
		Vector3(3.1, 0.0, 3.9),
		Vector3(7.8, 0.0, 1.5),
		Vector3(8.6, 0.0, 9.1),
		Vector3(-8.9, 0.0, 12.0),
		Vector3(2.4, 0.0, 18.4)
	]
	for pos in tufts:
		_make_grass_tuft(pos)


func _make_grass_tuft(pos: Vector3) -> void:
	_make_box(
		"草丛低", pos + Vector3(0.0, 0.1, 0.0), Vector3(0.42, 0.18, 0.28), Color(0.26, 0.47, 0.24)
	)
	_make_box(
		"草丛高", pos + Vector3(0.06, 0.2, 0.03), Vector3(0.28, 0.24, 0.2), Color(0.34, 0.56, 0.29)
	)


func _make_foreground_depth() -> void:
	var shrub_positions: Array[Vector3] = [
		Vector3(-9.8, 0.0, 20.2),
		Vector3(-7.8, 0.0, 19.6),
		Vector3(-2.5, 0.0, 20.5),
		Vector3(2.2, 0.0, 20.6),
		Vector3(7.0, 0.0, 20.0),
		Vector3(10.1, 0.0, 19.3)
	]
	for pos in shrub_positions:
		_make_box(
			"前景灌木低",
			pos + Vector3(0.0, 0.18, 0.0),
			Vector3(0.95, 0.32, 0.54),
			Color(0.22, 0.41, 0.22)
		)
		_make_box(
			"前景灌木高", pos + Vector3(0.1, 0.32, 0.0), Vector3(0.62, 0.34, 0.42), Color(0.3, 0.5, 0.26)
		)

	var fence_xs: Array[float] = [-6.8, -5.4, -4.0, 4.4, 5.8, 7.2]
	for x in fence_xs:
		_make_box("前景矮桩", Vector3(x, 0.32, 18.6), Vector3(0.1, 0.64, 0.1), Color(0.34, 0.24, 0.14))

	_make_box("前景绳索左", Vector3(-5.4, 0.58, 18.6), Vector3(2.9, 0.05, 0.05), Color(0.55, 0.46, 0.28))
	_make_box("前景绳索右", Vector3(5.8, 0.58, 18.6), Vector3(2.9, 0.05, 0.05), Color(0.55, 0.46, 0.28))


func _make_collision_box(label: String, pos: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = label
	body.position = pos

	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	add_child(body)

	return body


func _make_label(text: String, pos: Vector3, size: float) -> Label3D:
	var label := Label3D.new()
	label.name = text + "标牌"
	label.text = text
	label.position = pos
	label.font_size = 48
	label.pixel_size = 0.012 * size
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = Color(0.94, 0.9, 0.78)
	label.outline_modulate = Color(0.08, 0.08, 0.07)
	label.outline_size = 8
	add_child(label)
	return label


func _update_xp_label() -> void:
	xp_label.text = "哥哥·剑士熟练度：%s" % Game.sword_outfit_xp


func _update_prompt() -> void:
	if can_enter_forest:
		prompt_label.text = "按 E 从村口前往初始之森。"
	else:
		prompt_label.text = "归岚镇原型场景：探索镇中设施，向北到村口。"
