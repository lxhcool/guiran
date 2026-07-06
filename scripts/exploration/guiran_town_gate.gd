extends Node3D

var can_enter_forest := false

@onready var xp_label: Label = %OutfitXpLabel
@onready var prompt_label: Label = %PromptLabel
@onready var player: CharacterBody3D = %PlayerExplorer
@onready var forest_gate: Area3D = %ForestGate


func _ready() -> void:
	Game.set_mode(&"exploration")
	_update_xp_label()
	_update_prompt()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"interact") and can_enter_forest:
		SceneRouter.go_to_battle()
	elif event.is_action_pressed(&"pause"):
		SceneRouter.go_to_main()


func _physics_process(_delta: float) -> void:
	var distance := player.global_position.distance_to(forest_gate.global_position)
	var was_in_range := can_enter_forest
	can_enter_forest = distance < 2.0

	if was_in_range != can_enter_forest:
		_update_prompt()


func _on_return_button_pressed() -> void:
	SceneRouter.go_to_main()


func _update_xp_label() -> void:
	xp_label.text = "哥哥·剑士熟练度：%s" % Game.sword_outfit_xp


func _update_prompt() -> void:
	if can_enter_forest:
		prompt_label.text = "按 E 进入森林遭遇。"
	else:
		prompt_label.text = "使用 WASD / 方向键移动，前往森林入口。"
