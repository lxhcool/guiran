extends Control

const LINES: Array[String] = [
	"归岚镇坐落在山风渐缓的地方。每一个清晨，都从炊烟升起开始。", "很久以前，神明曾将妖魔封在结界之外。许多年里，人们以为那就足够了。", "今天，在无人察觉结界松动之前，一个普通的哥哥推门走出了家。"
]

var line_index := 0

@onready var body_label: Label = %BodyLabel
@onready var continue_button: Button = %ContinueButton


func _ready() -> void:
	Game.reset_run_state()
	Game.set_mode(&"opening")
	_show_current_line()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"interact") or event.is_action_pressed(&"attack"):
		_advance()
	elif event.is_action_pressed(&"pause"):
		SceneRouter.go_to_main()


func _on_continue_button_pressed() -> void:
	_advance()


func _advance() -> void:
	line_index += 1
	if line_index >= LINES.size():
		SceneRouter.go_to_town_gate()
		return

	_show_current_line()


func _show_current_line() -> void:
	body_label.text = LINES[line_index]
	if line_index == LINES.size() - 1:
		continue_button.text = "开始"
	else:
		continue_button.text = "继续"
