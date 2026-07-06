extends "res://addons/gut/test.gd"


func test_scene_router_points_to_tilemap_work_scene() -> void:
	assert_eq(SceneRouter.GUIRAN_TOWN, "res://scenes/exploration/town/guiran_town_tilemap_work.tscn")
	assert_file_exists(SceneRouter.GUIRAN_TOWN)
