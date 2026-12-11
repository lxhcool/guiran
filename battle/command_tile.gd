extends Button

const REST = preload("res://art/interface/tile.png")
const ACTIVE = preload("res://art/interface/tile_hot.png")
const INK := Color("183638")
const LIGHT := Color("f6edd9")

var caption := ""
var cost := ""
var keycap := ""
var portrait: Texture2D
var crop: Rect2


func _ready() -> void:
	$Caption.text = caption
	$Key.text = keycap
	$Cost.text = cost
	if portrait:
		var atlas := AtlasTexture.new()
		atlas.atlas = portrait
		atlas.region = crop
		$Portrait.texture = atlas
	set_selected(false)
	if disabled:
		modulate.a = 0.56


func set_selected(current: bool) -> void:
	$Surface.texture = ACTIVE if current else REST
	$Caption.add_theme_color_override("font_color", INK if current else LIGHT)
	var secondary := Color("496152") if current else Color("a9c1b4")
	$Key.add_theme_color_override("font_color", secondary)
	$Cost.add_theme_color_override("font_color", secondary)
