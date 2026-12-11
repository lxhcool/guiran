extends Node2D

@export var hand_texture: Texture2D
@export var cuff_color: Color

@onready var sleeve: Line2D = $Sleeve
@onready var hand: Sprite2D = $Hand


func _ready() -> void:
	sleeve.default_color = cuff_color
	hand.texture = hand_texture


func place_grip(cuff: Vector2, grip: Vector2, amount: float) -> void:
	visible = amount > 0.01
	global_position = cuff
	hand.position = (grip - cuff) * amount
	sleeve.set_point_position(1, hand.position)


func held_at(rest: Vector2) -> Vector2:
	return hand.global_position if visible else rest
