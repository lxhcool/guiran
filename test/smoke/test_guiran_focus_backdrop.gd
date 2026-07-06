extends "res://addons/gut/test.gd"

const BACKDROP_PATH := "res://data/regions/guiran_town_focus_backdrop_v1.json"


func test_backdrop_json_exists() -> void:
	assert_file_exists(BACKDROP_PATH)


func test_backdrop_json_has_required_keys() -> void:
	var text := FileAccess.get_file_as_string(BACKDROP_PATH)
	var parsed: Variant = JSON.parse_string(text)

	assert_typeof(parsed, TYPE_DICTIONARY)

	var data := parsed as Dictionary
	assert_true(data.has("region_id"))
	assert_true(data.has("focus_area_id"))
	assert_true(data.has("source_size"))
	assert_true(data.has("world_scale"))
	assert_true(data.has("background"))
	assert_true(data.has("foreground"))
	assert_true(data.has("spawn_exit"))
	assert_true(data.has("collision"))
	assert_true(data.has("interaction"))


func test_backdrop_has_walkable_and_interaction_data() -> void:
	var text := FileAccess.get_file_as_string(BACKDROP_PATH)
	var data := JSON.parse_string(text) as Dictionary
	var collision := data.get("collision", {}) as Dictionary
	var interaction := data.get("interaction", {}) as Dictionary

	assert_gt((collision.get("walkable_polygons", []) as Array).size(), 0)
	assert_gt((interaction.get("points", []) as Array).size(), 0)
