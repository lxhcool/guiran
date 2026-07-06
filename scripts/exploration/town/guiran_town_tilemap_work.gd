extends Node2D

const BACKDROP_DATA_PATH := "res://data/regions/guiran_town_focus_backdrop_v1.json"
const INTERACTION_PANEL_SCENE := preload("res://scenes/ui/exploration_interaction_panel.tscn")

const DEFAULT_SOURCE_SIZE := Vector2i(704, 563)
const DEFAULT_WORLD_SCALE := 2.0
const DEFAULT_PLAYER_SCALE := 2.6
const DEFAULT_PLAYER_SPEED := 210.0
const DEFAULT_CAMERA_OFFSET := Vector2(0.0, -96.0)
const DEFAULT_CAMERA_ZOOM := Vector2(0.84, 0.84)
const DEFAULT_HINT_TEXT := "归岚镇聚焦区：沿主路可前往主角家、素材商店、公告板与北侧村口。"
const INTERACTION_MESSAGE_DURATION := 2.4

var source_size := DEFAULT_SOURCE_SIZE
var world_scale := DEFAULT_WORLD_SCALE
var world_size := Vector2(DEFAULT_SOURCE_SIZE) * DEFAULT_WORLD_SCALE
var player_scale := DEFAULT_PLAYER_SCALE
var player_speed := DEFAULT_PLAYER_SPEED
var camera_offset := DEFAULT_CAMERA_OFFSET
var camera_zoom := DEFAULT_CAMERA_ZOOM
var player_start := Vector2.ZERO
var gate_center := Vector2.ZERO
var background_path := ""
var foreground_path := ""
var backdrop_data: Dictionary = {}

var blocked_rects: Array[Rect2] = []
var walkable_rects: Array[Rect2] = []
var walkable_polygons: Array[PackedVector2Array] = []
var interaction_points: Array[Dictionary] = []
var active_interaction: Dictionary = {}
var interaction_message := ""
var interaction_message_timer := 0.0
var interaction_panel: Control

@onready var background_layer: Node2D = %BackgroundLayer
@onready var foreground_layer: Node2D = %ForegroundLayer
@onready var player: Node2D = %Player
@onready var player_sprite: Sprite2D = %PlayerSprite
@onready var camera: Camera2D = %TownCamera
@onready var hint_label: Label = %Hint


func _ready() -> void:
	Game.set_mode(&"exploration")
	_load_backdrop_data()
	_build_backdrop_layers()
	_configure_navigation()
	_configure_interactions()
	_ensure_interaction_panel()
	_configure_player_sprite()
	_configure_camera()
	player.position = player_start
	player.z_index = int(player.position.y)
	hint_label.text = DEFAULT_HINT_TEXT


func _physics_process(delta: float) -> void:
	if _is_panel_open():
		_update_interaction_state(delta)
		return

	var input_vector := Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	if input_vector.length_squared() > 1.0:
		input_vector = input_vector.normalized()

	if absf(input_vector.x) > 0.01:
		player_sprite.flip_h = input_vector.x < 0.0

	var motion := input_vector * player_speed * delta
	_try_move(Vector2(motion.x, 0.0))
	_try_move(Vector2(0.0, motion.y))
	player.z_index = int(player.position.y)
	_update_interaction_state(delta)


func _unhandled_input(event: InputEvent) -> void:
	if _is_panel_open():
		if event.is_action_pressed(&"pause") or event.is_action_pressed(&"interact"):
			_close_interaction_panel()
		return

	if event.is_action_pressed(&"interact"):
		_trigger_interaction()
	elif event.is_action_pressed(&"pause"):
		SceneRouter.go_to_main()


func _on_return_button_pressed() -> void:
	SceneRouter.go_to_main()


func _load_backdrop_data() -> void:
	var json_text := FileAccess.get_file_as_string(BACKDROP_DATA_PATH)
	if json_text.is_empty():
		push_error("归岚镇底图数据为空: %s" % BACKDROP_DATA_PATH)
		return

	var parsed: Variant = JSON.parse_string(json_text)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("归岚镇底图数据格式错误: %s" % BACKDROP_DATA_PATH)
		return

	backdrop_data = parsed
	source_size = _vec2i_from_array(backdrop_data.get("source_size", [DEFAULT_SOURCE_SIZE.x, DEFAULT_SOURCE_SIZE.y]))
	world_scale = float(backdrop_data.get("world_scale", DEFAULT_WORLD_SCALE))
	world_size = Vector2(source_size) * world_scale

	var background_data := backdrop_data.get("background", {}) as Dictionary
	var foreground_data := backdrop_data.get("foreground", {}) as Dictionary
	background_path = str(background_data.get("path", ""))
	foreground_path = str(foreground_data.get("path", ""))

	var player_data := backdrop_data.get("player", {}) as Dictionary
	player_scale = float(player_data.get("scale", DEFAULT_PLAYER_SCALE))
	player_speed = float(player_data.get("speed", DEFAULT_PLAYER_SPEED))

	var camera_data := backdrop_data.get("camera", {}) as Dictionary
	camera_offset = _vec2_from_array(camera_data.get("offset", [DEFAULT_CAMERA_OFFSET.x, DEFAULT_CAMERA_OFFSET.y]))
	camera_zoom = _vec2_from_array(camera_data.get("zoom", [DEFAULT_CAMERA_ZOOM.x, DEFAULT_CAMERA_ZOOM.y]))

	var spawn_exit_data := backdrop_data.get("spawn_exit", {}) as Dictionary
	player_start = _source_to_world(spawn_exit_data.get("player_start", [336.0, 396.0]))
	gate_center = _source_to_world((spawn_exit_data.get("north_exit", {}) as Dictionary).get("center", [352.0, 42.0]))


func _build_backdrop_layers() -> void:
	_clear_layer(background_layer)
	_clear_layer(foreground_layer)

	_spawn_backdrop_sprite(background_layer, background_path, 0)
	_spawn_backdrop_sprite(foreground_layer, foreground_path, 2048)


func _configure_navigation() -> void:
	walkable_polygons.clear()
	walkable_rects.clear()
	blocked_rects.clear()

	var collision_data := backdrop_data.get("collision", {}) as Dictionary
	for polygon_data in _as_array(collision_data.get("walkable_polygons", [])):
		var polygon := _scaled_polygon_from_array(_as_array(polygon_data))
		if polygon.size() >= 3:
			walkable_polygons.append(polygon)

	for rect_data in _as_array(collision_data.get("walkable_rects", [])):
		var rect := _scaled_rect2_from_dict(rect_data as Dictionary)
		walkable_rects.append(rect)
		walkable_polygons.append(
			PackedVector2Array(
				[
					rect.position,
					rect.position + Vector2(rect.size.x, 0.0),
					rect.position + rect.size,
					rect.position + Vector2(0.0, rect.size.y)
				]
			)
		)

	for rect_data in _as_array(collision_data.get("blocked_rects", [])):
		blocked_rects.append(_scaled_rect2_from_dict(rect_data as Dictionary))


func _configure_interactions() -> void:
	interaction_points.clear()
	active_interaction.clear()
	for point_data in _as_array(backdrop_data.get("interaction", {}).get("points", [])):
		if typeof(point_data) == TYPE_DICTIONARY:
			interaction_points.append(point_data)


func _ensure_interaction_panel() -> void:
	if interaction_panel != null:
		return

	interaction_panel = INTERACTION_PANEL_SCENE.instantiate() as Control
	add_child(interaction_panel)
	interaction_panel.action_selected.connect(_on_interaction_panel_action_selected)


func _configure_player_sprite() -> void:
	player_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	player_sprite.scale = Vector2.ONE * player_scale
	if player_sprite.texture != null:
		var texture_size := player_sprite.texture.get_size()
		player_sprite.position = Vector2(-texture_size.x * player_scale * 0.5, -texture_size.y * player_scale)


func _configure_camera() -> void:
	camera.position = camera_offset
	camera.zoom = camera_zoom
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(world_size.x)
	camera.limit_bottom = int(world_size.y)
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 7.5


func _spawn_backdrop_sprite(layer: Node2D, path: String, z_index: int) -> void:
	if path.is_empty():
		return

	var texture := load(path) as Texture2D
	if texture == null:
		push_error("无法加载归岚镇底图资源: %s" % path)
		return

	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.centered = false
	sprite.scale = Vector2.ONE * world_scale
	sprite.z_index = z_index
	layer.add_child(sprite)


func _try_move(offset: Vector2) -> void:
	if offset == Vector2.ZERO:
		return

	var candidate := player.position + offset
	if _is_walkable(candidate):
		player.position = candidate


func _is_walkable(candidate: Vector2) -> bool:
	var foot_point := candidate
	var body_rect := Rect2(candidate + Vector2(-18.0, -24.0), Vector2(36.0, 24.0))
	var probe_points := [
		foot_point,
		foot_point + Vector2(-12.0, -4.0),
		foot_point + Vector2(12.0, -4.0),
		foot_point + Vector2(0.0, -16.0)
	]

	if foot_point.x < 18.0 or foot_point.y < 18.0:
		return false
	if foot_point.x > world_size.x - 18.0 or foot_point.y > world_size.y - 14.0:
		return false

	for rect in blocked_rects:
		if rect.intersects(body_rect):
			return false

	for polygon in walkable_polygons:
		var contains_all := true
		for point in probe_points:
			if not Geometry2D.is_point_in_polygon(point, polygon):
				contains_all = false
				break
		if contains_all:
			return true

	for rect in walkable_rects:
		var in_rect := true
		for point in probe_points:
			if not rect.has_point(point):
				in_rect = false
				break
		if in_rect:
			return true

	return false


func _update_interaction_state(delta: float) -> void:
	if interaction_message_timer > 0.0:
		interaction_message_timer = maxf(0.0, interaction_message_timer - delta)

	if _is_panel_open():
		_refresh_hint_label()
		return

	active_interaction = _find_active_interaction()
	_refresh_hint_label()


func _find_active_interaction() -> Dictionary:
	var nearest: Dictionary = {}
	var nearest_distance := INF
	for point in interaction_points:
		var position := _interaction_position(point)
		var radius := float(point.get("radius", 36.0)) * world_scale
		var distance := player.position.distance_to(position)
		if distance <= radius and distance < nearest_distance:
			nearest = point
			nearest_distance = distance
	return nearest


func _trigger_interaction() -> void:
	if active_interaction.is_empty():
		return

	var action := str(active_interaction.get("action", "show_message"))
	match action:
		"go_to_battle":
			SceneRouter.go_to_battle()
		"open_panel":
			_open_interaction_panel(active_interaction.get("panel", {}) as Dictionary)
		_:
			_show_interaction_message(str(active_interaction.get("message", "")))


func _show_interaction_message(text: String) -> void:
	if text.is_empty():
		return

	interaction_message = text
	interaction_message_timer = INTERACTION_MESSAGE_DURATION
	_refresh_hint_label()


func _refresh_hint_label() -> void:
	if interaction_message_timer > 0.0 and not interaction_message.is_empty():
		hint_label.text = interaction_message
		return

	if _is_panel_open():
		hint_label.text = "交互面板已打开。按 E 或 Esc 可关闭。"
		return

	if not active_interaction.is_empty():
		hint_label.text = str(active_interaction.get("prompt", DEFAULT_HINT_TEXT))
		return

	hint_label.text = DEFAULT_HINT_TEXT


func _open_interaction_panel(panel_data: Dictionary) -> void:
	if panel_data.is_empty():
		return

	interaction_panel.present(panel_data)
	_refresh_hint_label()


func _close_interaction_panel() -> void:
	if interaction_panel == null:
		return

	interaction_panel.close_panel()
	_refresh_hint_label()


func _is_panel_open() -> bool:
	return interaction_panel != null and interaction_panel.is_open()


func _on_interaction_panel_action_selected(_action_id: StringName, action_data: Dictionary) -> void:
	var action_kind := str(action_data.get("kind", "close_panel"))
	match action_kind:
		"rest_at_home":
			Game.rest_at_home()
			_close_interaction_panel()
			_show_interaction_message("好好休息了一会儿。当前已在主角家休息 %s 次。" % Game.home_rest_count)
		"accept_board_commission":
			var commission_id := StringName(str(action_data.get("commission_id", "")))
			_close_interaction_panel()
			if Game.accept_board_commission(commission_id):
				_show_interaction_message("已接下委托：%s。" % str(action_data.get("success_label", "公告板委托")))
			else:
				_show_interaction_message("这个委托已经记下了，先去把事情办好吧。")
		"show_message":
			_close_interaction_panel()
			_show_interaction_message(str(action_data.get("message", "")))
		"close_panel":
			_close_interaction_panel()
		_:
			_close_interaction_panel()


func _interaction_position(point_data: Dictionary) -> Vector2:
	if point_data.has("position_ref"):
		var reference := str(point_data.get("position_ref", ""))
		if reference.begins_with("landmark:"):
			var landmark_id := reference.trim_prefix("landmark:")
			var landmarks := backdrop_data.get("landmarks", {}) as Dictionary
			if landmarks.has(landmark_id):
				return _source_to_world(landmarks.get(landmark_id, []))
		elif reference.begins_with("spawn_exit:"):
			var exit_id := reference.trim_prefix("spawn_exit:")
			var spawn_exit := backdrop_data.get("spawn_exit", {}) as Dictionary
			if exit_id == "player_start":
				return _source_to_world(spawn_exit.get("player_start", []))
			var exit_data := spawn_exit.get(exit_id, {}) as Dictionary
			if not exit_data.is_empty():
				return _source_to_world(exit_data.get("center", []))

	return _source_to_world(point_data.get("position", [0.0, 0.0]))


func _source_to_world(values: Variant) -> Vector2:
	return _vec2_from_array(_as_array(values)) * world_scale


func _scaled_rect2_from_dict(data: Dictionary) -> Rect2:
	return Rect2(
		_source_to_world(data.get("position", [0.0, 0.0])),
		_vec2_from_array(_as_array(data.get("size", [0.0, 0.0]))) * world_scale
	)


func _scaled_polygon_from_array(points_data: Array) -> PackedVector2Array:
	var points := PackedVector2Array()
	for point_data in points_data:
		points.append(_source_to_world(point_data))
	return points


func _clear_layer(layer: Node) -> void:
	for child in layer.get_children():
		child.queue_free()


func _vec2_from_array(values: Array) -> Vector2:
	if values.size() < 2:
		return Vector2.ZERO
	return Vector2(float(values[0]), float(values[1]))


func _vec2i_from_array(values: Array) -> Vector2i:
	if values.size() < 2:
		return Vector2i.ZERO
	return Vector2i(int(values[0]), int(values[1]))


func _as_array(value: Variant) -> Array:
	if typeof(value) == TYPE_ARRAY:
		return value
	return []
