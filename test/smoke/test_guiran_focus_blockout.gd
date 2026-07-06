extends "res://addons/gut/test.gd"

const BLOCKOUT_PATH := "res://data/regions/guiran_town_focus_blockout_v1.json"
const INTERACTION_PANEL_SCENE_PATH := "res://scenes/ui/exploration_interaction_panel.tscn"


func test_blockout_json_exists() -> void:
	assert_file_exists(BLOCKOUT_PATH)


func test_blockout_json_has_required_keys() -> void:
	var text := FileAccess.get_file_as_string(BLOCKOUT_PATH)
	var parsed: Variant = JSON.parse_string(text)

	assert_typeof(parsed, TYPE_DICTIONARY)

	var data := parsed as Dictionary
	assert_true(data.has("region_id"))
	assert_true(data.has("focus_area_id"))
	assert_true(data.has("map_size"))
	assert_true(data.has("tile_size"))
	assert_true(data.has("spawn_exit"))
	assert_true(data.has("ground"))
	assert_true(data.has("water"))
	assert_true(data.has("decoration_groups"))
	assert_true(data.has("object_groups"))
	assert_true(data.has("interaction"))
	assert_true(data.has("collision"))


func test_blockout_has_navigation_and_blocking_data() -> void:
	var text := FileAccess.get_file_as_string(BLOCKOUT_PATH)
	var data := JSON.parse_string(text) as Dictionary
	var collision := data.get("collision", {}) as Dictionary

	assert_gt((collision.get("walkable_polygons", []) as Array).size(), 0)
	assert_gt((collision.get("blocked_rects", []) as Array).size() + _count_props_with_blockers(data), 0)


func test_blockout_has_required_interaction_points() -> void:
	var text := FileAccess.get_file_as_string(BLOCKOUT_PATH)
	var data := JSON.parse_string(text) as Dictionary
	var ids := PackedStringArray()
	var interaction := data.get("interaction", {}) as Dictionary
	var references_ok := true

	for point_data in interaction.get("points", []) as Array:
		if point_data is Dictionary:
			var point := point_data as Dictionary
			ids.append(str(point.get("id", "")))
			if not point.has("position") and not point.has("position_ref"):
				references_ok = false

	assert_has(ids, "home_door")
	assert_has(ids, "shop_door")
	assert_has(ids, "board")
	assert_has(ids, "north_exit")
	assert_has(ids, "south_exit")
	assert_true(references_ok)


func test_blockout_uses_formal_layer_groups() -> void:
	var text := FileAccess.get_file_as_string(BLOCKOUT_PATH)
	var data := JSON.parse_string(text) as Dictionary
	var ground := data.get("ground", {}) as Dictionary
	var water := data.get("water", {}) as Dictionary
	var spawn_exit := data.get("spawn_exit", {}) as Dictionary

	assert_gt((ground.get("layers", []) as Array).size(), 0)
	assert_gt((water.get("channels", []) as Array).size(), 0)
	assert_gt((data.get("decoration_groups", []) as Array).size(), 0)
	assert_gt((data.get("object_groups", []) as Array).size(), 0)
	assert_true(spawn_exit.has("north_exit"))
	assert_true(spawn_exit.has("south_exit"))


func test_exploration_interaction_panel_scene_exists() -> void:
	assert_file_exists(INTERACTION_PANEL_SCENE_PATH)


func _count_props_with_blockers(data: Dictionary) -> int:
	var total := 0
	for group_data in data.get("object_groups", []) as Array:
		if group_data is Dictionary:
			for prop_data in (group_data as Dictionary).get("instances", []) as Array:
				if prop_data is Dictionary and (prop_data as Dictionary).has("blockers"):
					total += 1
	return total
