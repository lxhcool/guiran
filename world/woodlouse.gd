extends Area2D

@export var enemy_name := "苔壳虫"
@export var enemy_health := 31
@export var enemy_damage := 7
@export var guardian := false
@export var mixed_pack := false
@export var patrol_span := Vector2(16, 5)
@export var pace := 0.78

@onready var sprite: Sprite2D = $Sprite
@onready var center := position

var time := 0.0


func _physics_process(delta: float) -> void:
	time += delta
	position = center + patrol_span * sin(time * pace)
	sprite.frame = int(time * 6.0) % 2
	sprite.flip_h = cos(time * pace) > 0.0
