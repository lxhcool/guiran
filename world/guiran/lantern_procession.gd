extends Node2D

const SPACING := 34.0
const WALK_SPEED := 68.0
const LANES := [9.0, -8.0, 10.0, -9.0]

@export var route: Curve2D

@onready var walkers := get_children()

var travelled := SPACING * 3.0
var speed := 0.0
var departure := false
var arrived := false


func _ready() -> void:
	_place_walkers(false)
	for walker in walkers:
		walker.face(Vector2.DOWN)


func depart() -> void:
	departure = true


func advance(delta: float) -> void:
	if not departure or arrived:
		return
	speed = move_toward(speed, WALK_SPEED, delta * 160.0)
	travelled = minf(route.get_baked_length(), travelled + delta * speed)
	_place_walkers(speed > 0.1)
	if is_equal_approx(travelled, route.get_baked_length()):
		arrived = true
		_place_walkers(false)


func _place_walkers(moving: bool) -> void:
	for index in walkers.size():
		var distance := maxf(0.0, travelled - index * SPACING)
		var tangent := route.sample_baked(distance + 4.0) - route.sample_baked(distance - 4.0)
		var offset: Vector2 = tangent.normalized().orthogonal() * LANES[index]
		walkers[index].take_step(route.sample_baked(distance) + offset, distance, moving)
