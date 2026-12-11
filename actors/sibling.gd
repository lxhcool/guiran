extends CharacterBody2D

const MAX_SPEED := 107.0
const ACCELERATION := 735.0
const DIRECTION_COUNT := 8
const SPAWN_OFFSETS := [
	Vector2(-17, 9), Vector2(17, 9), Vector2(0, 20), Vector2(17, -9), Vector2(-17, -9),
]

@export var follow_gap := 19.0
@export var walk_cycle_distance := 38.0

@onready var leader: CharacterBody2D = $"../Player"
@onready var sprite: Sprite2D = $Sprite

var trail: Array[Vector2] = []
var trail_distance := 0.0
var speed := 0.0
var step_distance := 0.0
var facing := 2
var needs_placement := false


func _ready() -> void:
	add_collision_exception_with(leader)


func reset_following(at: Vector2, active: bool) -> void:
	position = at
	trail.assign([at])
	trail_distance = 0.0
	facing = 2
	_stop()
	needs_placement = active
	visible = false
	set_physics_process(active)


func follow_from_here() -> void:
	trail.assign([leader.position])
	trail_distance = position.distance_to(leader.position)
	needs_placement = false
	show()
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	if needs_placement:
		_place_near_leader()
		needs_placement = false
		show()
	if not leader.is_physics_processing():
		_stop()
		return

	var sample := trail[trail.size() - 1].distance_to(leader.position)
	if sample > 0.05:
		trail.append(leader.position)
		trail_distance += sample
	var available := maxf(trail_distance - follow_gap, 0.0)
	if available <= 0.075:
		_stop()
		return

	speed = move_toward(speed, MAX_SPEED, ACCELERATION * delta)
	var remaining := minf(available, speed * delta)
	var previous := position
	var travelled := 0.0
	# Follow each physics sample before advancing to the next one around a corner.
	while remaining > 0.005 and trail.size() > 1:
		var segment := trail[0] - position
		var length := segment.length()
		if length <= 0.005:
			trail.pop_front()
			continue
		var before := position
		var hit := move_and_collide(segment.limit_length(remaining))
		var actual := before.distance_to(position)
		remaining -= actual
		travelled += actual
		trail_distance = maxf(0.0, trail_distance - actual)
		if hit:
			break

	var movement := position - previous
	if travelled <= 0.075:
		_stop()
		return
	if movement.length_squared() > 0.005:
		facing = posmod(roundi(movement.angle() * DIRECTION_COUNT / TAU), DIRECTION_COUNT)
	step_distance = fposmod(step_distance + travelled, walk_cycle_distance)
	sprite.frame_coords = Vector2i(int(step_distance * (sprite.hframes - 1) / walk_cycle_distance), facing)


func _place_near_leader() -> void:
	var start := leader.position
	var origin := leader.global_transform
	for offset: Vector2 in SPAWN_OFFSETS:
		if not test_move(origin, offset):
			position = start + offset
			break
	trail.assign([start])
	trail_distance = position.distance_to(start)


func _stop() -> void:
	speed = 0.0
	step_distance = 0.0
	sprite.frame_coords = Vector2i(sprite.hframes - 1, facing)
