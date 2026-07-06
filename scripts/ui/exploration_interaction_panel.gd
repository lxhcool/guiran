extends Control

signal action_selected(action_id: StringName, action_data: Dictionary)

@onready var title_label: Label = %TitleLabel
@onready var body_label: Label = %BodyLabel
@onready var actions_box: VBoxContainer = %ActionsBox
@onready var close_button: Button = %CloseButton


func _ready() -> void:
	visible = false
	close_button.pressed.connect(_on_close_button_pressed)


func present(panel_data: Dictionary) -> void:
	title_label.text = str(panel_data.get("title", "交互"))
	body_label.text = str(panel_data.get("body", ""))
	_rebuild_actions(panel_data.get("actions", []) as Array)
	visible = true


func close_panel() -> void:
	visible = false
	_clear_actions()


func is_open() -> bool:
	return visible


func _rebuild_actions(actions: Array) -> void:
	_clear_actions()

	for action_data in actions:
		if typeof(action_data) != TYPE_DICTIONARY:
			continue

		var button := Button.new()
		button.text = str(action_data.get("label", "继续"))
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(_emit_action.bind(action_data))
		actions_box.add_child(button)


func _clear_actions() -> void:
	for child in actions_box.get_children():
		child.queue_free()


func _emit_action(action_data: Dictionary) -> void:
	action_selected.emit(StringName(str(action_data.get("id", ""))), action_data)


func _on_close_button_pressed() -> void:
	close_panel()
