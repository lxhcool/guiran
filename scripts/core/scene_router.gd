extends Node

const MAIN := "res://scenes/main.tscn"
const OPENING_NARRATION := "res://scenes/opening/opening_narration.tscn"
const GUIRAN_TOWN := "res://scenes/exploration/town/guiran_town_tilemap_work.tscn"
const GUIRAN_TOWN_GATE := "res://scenes/exploration/guiran_town_gate.tscn"
const BATTLE_PROTO := "res://scenes/battle/battle_proto.tscn"


func go_to_main() -> void:
	_change_scene(MAIN)


func go_to_opening() -> void:
	_change_scene(OPENING_NARRATION)


func go_to_town_gate() -> void:
	_change_scene(GUIRAN_TOWN)


func go_to_battle() -> void:
	_change_scene(BATTLE_PROTO)


func _change_scene(path: String) -> void:
	var error := get_tree().change_scene_to_file(path)
	if error != OK:
		push_error("Failed to change scene to %s. Error: %s" % [path, error])
