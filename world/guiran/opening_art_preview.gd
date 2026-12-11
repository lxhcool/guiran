extends Node2D

@onready var brother: Sprite2D = $Brother/Sprite
@onready var sister: Sprite2D = $Sister/Sprite


func _ready() -> void:
	get_window().title = "归岚镇 · 兄妹八方向预览"


func _input(event: InputEvent) -> void:
	if not (event.is_action_pressed("walk_left") or event.is_action_pressed("walk_right")
			or event.is_action_pressed("walk_up") or event.is_action_pressed("walk_down")):
		return
	var direction := Input.get_vector("walk_left", "walk_right", "walk_up", "walk_down")
	if direction.is_zero_approx():
		return
	var facing := posmod(roundi(direction.angle() * 8 / TAU), 8)
	brother.frame = facing
	sister.frame = facing
