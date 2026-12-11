extends CharacterBody2D

const ACCELERATION := 790.0
const BRAKING := 1050.0
const IDLE_COLUMN := 6
const DIRECTION_COUNT := 8
const FIGHTER = preload("res://art/swordsman.png")
const RIVER_FIGHTER = preload("res://art/chapter/scout_walk.png")
const APPRENTICE = preload("res://art/chapter/apprentice_walk.png")

@export var walk_speed := 90.0
@export var walk_cycle_distance := 48.0

@onready var sprite: Sprite2D = $Sprite

var facing := 2
var walked_in_cycle := 0.0
var animated_column := IDLE_COLUMN


func _physics_process(delta: float) -> void:
	var intent := Input.get_vector("walk_left", "walk_right", "walk_up", "walk_down")
	var response := ACCELERATION if intent != Vector2.ZERO else BRAKING
	if intent != Vector2.ZERO:
		facing = _direction_index(intent)
	velocity = velocity.move_toward(intent * walk_speed, response * delta)

	var from := position
	move_and_slide()
	var distance := position.distance_to(from)
	var walk_frames := sprite.hframes - 1
	if distance < 0.075:
		walked_in_cycle = 0.0
		animated_column = walk_frames
	else:
		# The feet advance with ground covered, including when a collision slows the body.
		walked_in_cycle = fposmod(walked_in_cycle + distance, walk_cycle_distance)
		animated_column = int(walked_in_cycle * walk_frames / walk_cycle_distance)
	sprite.frame_coords = Vector2i(animated_column, facing)

func set_walking_enabled(enabled: bool) -> void:
	set_physics_process(enabled)
	velocity = Vector2.ZERO
	walked_in_cycle = 0.0
	animated_column = sprite.hframes - 1
	sprite.frame_coords = Vector2i(animated_column, facing)


func wear_outfit(id: String) -> void:
	match id:
		"sword":
			sprite.texture = FIGHTER
		"river":
			sprite.texture = RIVER_FIGHTER
		_:
			sprite.texture = APPRENTICE


func _direction_index(direction: Vector2) -> int:
	# Atlas rows start at east and proceed clockwise around the compass.
	return posmod(roundi(direction.angle() * DIRECTION_COUNT / TAU), DIRECTION_COUNT)
