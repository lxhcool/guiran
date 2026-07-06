extends Node2D

const MAP_DATA_PATH := "res://data/maps/guiran_town_focus_graybox_v1.tmj"
const DEFAULT_HINT_TEXT := "归岚镇灰盒结构稿：先确认路、桥、门前站位与阻挡关系。"
const LABEL_FONT_SIZE := 18

var map_data: Dictionary = {}
var backdrop_path := ""
var world_scale := 2.0
var source_size := Vector2.ZERO
var world_size := Vector2.ZERO

@onready var map_root: Node2D = %MapRoot
@onready var backdrop_layer: Node2D = %BackdropLayer
@onready var guide_layer: Node2D = %GuideLayer
@onready var hint_label: Label = %HintLabel


func _ready() -> void:
	_load_map_data()
	_build_backdrop()
	_build_guides()
	hint_label.text = DEFAULT_HINT_TEXT
	await get_tree().process_frame
	_fit_map_in_viewport()


func _load_map_data() -> void:
	var json_text := FileAccess.get_file_as_string(MAP_DATA_PATH)
	if json_text.is_empty():
		push_error("灰盒地图文件为空: %s" % MAP_DATA_PATH)
		return

	var parsed: Variant = JSON.parse_string(json_text)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("灰盒地图文件格式错误: %s" % MAP_DATA_PATH)
		return

	map_data = parsed
	source_size = Vector2(float(map_data.get("width", 0)), float(map_data.get("height", 0)))
	backdrop_path = _get_map_property("backdrop_path", "")
	world_scale = float(_get_map_property("world_scale", 2.0))
	world_size = source_size * world_scale


func _build_backdrop() -> void:
	for child in backdrop_layer.get_children():
		child.queue_free()

	if backdrop_path.is_empty():
		return

	var texture := load(backdrop_path) as Texture2D
	if texture == null:
		push_error("灰盒底图资源加载失败: %s" % backdrop_path)
		return

	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.centered = false
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.scale = Vector2.ONE * world_scale
	sprite.modulate = Color(1.0, 1.0, 1.0, 0.42)
	backdrop_layer.add_child(sprite)


func _build_guides() -> void:
	for child in guide_layer.get_children():
		child.queue_free()

	for layer_data in _as_array(map_data.get("layers", [])):
		if typeof(layer_data) != TYPE_DICTIONARY:
			continue

		var layer := layer_data as Dictionary
		if str(layer.get("type", "")) != "objectgroup":
			continue

		match str(layer.get("name", "")):
			"walkable":
				_build_walkable_layer(layer)
			"blockers":
				_build_blocker_layer(layer)
			"points":
				_build_point_layer(layer)


func _build_walkable_layer(layer: Dictionary) -> void:
	for object_data in _as_array(layer.get("objects", [])):
		if typeof(object_data) != TYPE_DICTIONARY:
			continue

		var object := object_data as Dictionary
		if not object.has("polygon"):
			continue

		var polygon := _object_polygon(object)
		_add_polygon(polygon, Color(0.38, 0.84, 0.53, 0.20), Color(0.48, 0.95, 0.62, 0.95), 5.0)
		_add_label(str(object.get("name", "")), _polygon_center(polygon), Color(0.88, 1.0, 0.90))


func _build_blocker_layer(layer: Dictionary) -> void:
	for object_data in _as_array(layer.get("objects", [])):
		if typeof(object_data) != TYPE_DICTIONARY:
			continue

		var object := object_data as Dictionary
		if object.has("polygon"):
			var polygon := _object_polygon(object)
			_add_polygon(polygon, Color(0.93, 0.32, 0.32, 0.20), Color(1.0, 0.43, 0.43, 0.96), 5.0)
			_add_label(str(object.get("name", "")), _polygon_center(polygon), Color(1.0, 0.90, 0.90))
		else:
			var rect := _object_rect(object)
			_add_rect(rect, Color(0.93, 0.32, 0.32, 0.20), Color(1.0, 0.43, 0.43, 0.96), 5.0)
			_add_label(str(object.get("name", "")), rect.get_center(), Color(1.0, 0.90, 0.90))


func _build_region_layer(layer: Dictionary) -> void:
	for object_data in _as_array(layer.get("objects", [])):
		if typeof(object_data) != TYPE_DICTIONARY:
			continue

		var object := object_data as Dictionary
		var rect := _object_rect(object)
		_add_rect(rect, Color(0.34, 0.58, 0.96, 0.06), Color(0.52, 0.72, 1.0, 0.38), 2.0)
		_add_label(
			str(object.get("name", "")), rect.position + Vector2(rect.size.x * 0.5, 18.0), Color(0.90, 0.95, 1.0)
		)


func _build_point_layer(layer: Dictionary) -> void:
	for object_data in _as_array(layer.get("objects", [])):
		if typeof(object_data) != TYPE_DICTIONARY:
			continue

		var object := object_data as Dictionary
		var position := _object_position(object)
		var point_type := str(object.get("type", "point"))
		var color := Color(1.0, 0.87, 0.36)
		if point_type == "spawn":
			color = Color(0.99, 0.95, 0.40)
		elif point_type == "exit":
			color = Color(0.73, 0.60, 1.0)
		elif point_type == "interact":
			color = Color(1.0, 0.72, 0.34)

		_add_marker(position, color)
		_add_label(str(object.get("name", "")), position + Vector2(0.0, -22.0), color)


func _fit_map_in_viewport() -> void:
	var viewport_size := get_viewport_rect().size
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		return

	var display_scale := minf(viewport_size.x / world_size.x, viewport_size.y / world_size.y) * 0.92
	map_root.scale = Vector2.ONE * display_scale
	var scaled_size := world_size * display_scale
	map_root.position = (viewport_size - scaled_size) * 0.5


func _add_polygon(points: PackedVector2Array, fill: Color, stroke: Color, width: float) -> void:
	var polygon_node := Polygon2D.new()
	polygon_node.polygon = points
	polygon_node.color = fill
	guide_layer.add_child(polygon_node)

	var line := Line2D.new()
	line.default_color = stroke
	line.width = width
	line.closed = true
	line.joint_mode = Line2D.LINE_JOINT_ROUND
	line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	line.end_cap_mode = Line2D.LINE_CAP_ROUND
	line.points = points
	guide_layer.add_child(line)


func _add_rect(rect: Rect2, fill: Color, stroke: Color, width: float) -> void:
	var points := PackedVector2Array(
		[
			rect.position,
			rect.position + Vector2(rect.size.x, 0.0),
			rect.position + rect.size,
			rect.position + Vector2(0.0, rect.size.y)
		]
	)
	_add_polygon(points, fill, stroke, width)


func _add_marker(position: Vector2, color: Color) -> void:
	var size := 14.0
	var points := PackedVector2Array(
		[
			position + Vector2(0.0, -size),
			position + Vector2(size, 0.0),
			position + Vector2(0.0, size),
			position + Vector2(-size, 0.0)
		]
	)
	_add_polygon(points, color, Color(color, 1.0), 3.0)


func _add_label(text: String, position: Vector2, color: Color) -> void:
	if text.is_empty():
		return

	var label := Label.new()
	label.text = text
	label.position = position
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color(0.05, 0.07, 0.09, 0.95))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	label.add_theme_font_size_override("font_size", LABEL_FONT_SIZE)
	label.z_index = 200
	guide_layer.add_child(label)
	await get_tree().process_frame
	label.position.x -= label.size.x * 0.5


func _object_polygon(object: Dictionary) -> PackedVector2Array:
	var base := _object_position(object)
	var points := PackedVector2Array()
	for point_data in _as_array(object.get("polygon", [])):
		var point := point_data as Dictionary
		points.append(base + Vector2(float(point.get("x", 0.0)), float(point.get("y", 0.0))) * world_scale)
	return points


func _object_rect(object: Dictionary) -> Rect2:
	return Rect2(
		_object_position(object),
		Vector2(float(object.get("width", 0.0)), float(object.get("height", 0.0))) * world_scale
	)


func _object_position(object: Dictionary) -> Vector2:
	return Vector2(float(object.get("x", 0.0)), float(object.get("y", 0.0))) * world_scale


func _polygon_center(points: PackedVector2Array) -> Vector2:
	if points.is_empty():
		return Vector2.ZERO

	var sum := Vector2.ZERO
	for point in points:
		sum += point
	return sum / float(points.size())


func _get_map_property(name: String, fallback: Variant) -> Variant:
	for property_data in _as_array(map_data.get("properties", [])):
		if typeof(property_data) != TYPE_DICTIONARY:
			continue
		var property := property_data as Dictionary
		if str(property.get("name", "")) == name:
			return property.get("value", fallback)
	return fallback


func _on_return_button_pressed() -> void:
	SceneRouter.go_to_main()


func _as_array(value: Variant) -> Array:
	if typeof(value) == TYPE_ARRAY:
		return value
	return []
