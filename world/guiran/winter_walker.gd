extends "res://world/field_point.gd"

@export var outfit: Texture2D

@onready var lantern: Sprite2D = $Lantern

var direction := Vector2.DOWN


func _ready() -> void:
	super._ready()
	visual.texture = outfit
	_pose(Vector2.DOWN, 0.0, false)


func face(new_direction: Vector2) -> void:
	_pose(new_direction, 0.0, false)


func take_step(at: Vector2, distance: float, moving: bool) -> void:
	var motion := at - position
	position = at
	_pose(motion.normalized() if motion.length_squared() > 0.0001 else direction, distance, moving)


func _pose(heading: Vector2, distance: float, moving: bool) -> void:
	direction = heading
	var side := absf(heading.x) > absf(heading.y)
	var facing := 2 if side else (1 if heading.y < 0 else 0)
	var walk_frames := visual.hframes - 1
	var phase := fposmod(distance / 32.0, 1.0)
	visual.frame_coords = Vector2i(int(phase * walk_frames) if moving else walk_frames, facing)
	visual.flip_h = side and heading.x < 0
	var x := -11.0 if side and heading.x < 0 else 11.0
	lantern.position = Vector2(x, -17.0)
	lantern.z_index = -1 if facing == 1 else 0
	lantern.rotation = (sin(phase * TAU) * 0.07) if moving else 0.0
