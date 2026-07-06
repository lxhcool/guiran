extends CharacterBody3D

@export var speed := 4.0
@export var acceleration := 18.0
@export var min_x := -7.4
@export var max_x := 7.4
@export var min_z := -11.2
@export var max_z := 12.2
@export var visual_size := 0.72

@onready var visual: Node3D = $Visual


func _ready() -> void:
	visual.scale = Vector3(visual_size, visual_size, visual_size)


func _physics_process(delta: float) -> void:
	var input_vector := Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	var direction := Vector3(input_vector.x, 0.0, input_vector.y)

	if direction.length_squared() > 1.0:
		direction = direction.normalized()

	var target_velocity := direction * speed
	velocity.x = move_toward(velocity.x, target_velocity.x, acceleration * delta)
	velocity.z = move_toward(velocity.z, target_velocity.z, acceleration * delta)

	if absf(direction.x) > 0.01:
		visual.scale.x = -visual_size if direction.x < 0.0 else visual_size

	move_and_slide()
	global_position.x = clampf(global_position.x, min_x, max_x)
	global_position.z = clampf(global_position.z, min_z, max_z)
