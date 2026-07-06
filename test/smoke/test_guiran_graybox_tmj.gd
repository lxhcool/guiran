extends "res://addons/gut/test.gd"

const GRAYBOX_MAP_PATH := "res://data/maps/guiran_town_focus_graybox_v1.tmj"


func test_graybox_tmj_exists() -> void:
	assert_file_exists(GRAYBOX_MAP_PATH)


func test_graybox_tmj_has_required_layers() -> void:
	var text := FileAccess.get_file_as_string(GRAYBOX_MAP_PATH)
	var parsed := JSON.parse_string(text) as Dictionary
	var layer_names := PackedStringArray()

	for layer_data in parsed.get("layers", []) as Array:
		if layer_data is Dictionary:
			layer_names.append(str((layer_data as Dictionary).get("name", "")))

	assert_has(layer_names, "walkable")
	assert_has(layer_names, "blockers")
	assert_has(layer_names, "regions")
	assert_has(layer_names, "points")
