extends Control

const NORMAL = preload("res://art/interface/badge.png")
const ACTIVE = preload("res://art/interface/tile_hot.png")
const AQUA := Color("9ee5cf")
const ORANGE := Color("f9aa83")

var current_row: Array = []
var next_row: Array = []
var round_number := 1


func show_round(number: int, current: Array, upcoming: Array, preview: bool) -> void:
	round_number = number
	current_row = current
	next_row = upcoming
	$RoundNumber.text = str(number)
	$NextTitle.text = "预演" if preview else "下轮"
	$NextTitle.add_theme_color_override("font_color", AQUA if preview else Color("adc6bb"))
	_fill_row($Current, current, true)
	_fill_row($Next, upcoming, false)


func _fill_row(row: HBoxContainer, entries: Array, live: bool) -> void:
	for i in row.get_child_count():
		var chip := row.get_child(i) as Control
		chip.visible = i < entries.size()
		if not chip.visible:
			continue
		var entry: Dictionary = entries[i]
		var picture := AtlasTexture.new()
		picture.atlas = entry.texture
		picture.region = entry.crop
		(chip.get_node("Portrait") as TextureRect).texture = picture
		var warning: bool = entry.get("danger", false)
		var delayed: bool = entry.get("delayed", false)
		var active := live and i == 0 and not warning
		(chip.get_node("Surface") as TextureRect).texture = ACTIVE if active else NORMAL
		var name_label := chip.get_node("Name") as Label
		name_label.text = entry.title + (" ↓" if delayed else "")
		var ink := Color("24443f") if active else ORANGE if warning else AQUA if delayed else Color("e8ebdc")
		name_label.add_theme_color_override("font_color", ink)
