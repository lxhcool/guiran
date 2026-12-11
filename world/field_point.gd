extends StaticBody2D

@export var interaction_id: StringName
@export var caption: String
@export var reach := 35.0
@export var breathing := false

@onready var visual: Sprite2D = $Sprite

var elapsed := 0.0


func _ready() -> void:
	set_process(breathing)


func _process(delta: float) -> void:
	elapsed += delta
	visual.offset.y = -1.0 if fposmod(elapsed, 3.2) < 0.44 else 0.0
