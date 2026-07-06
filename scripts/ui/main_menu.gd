extends Control


func _ready() -> void:
	Game.set_mode(&"main_menu")
	_build_ui()


func _build_ui() -> void:
	var background := ColorRect.new()
	background.color = Color(0.035, 0.047, 0.052)
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var root := VBoxContainer.new()
	root.anchor_left = 0.5
	root.anchor_top = 0.5
	root.anchor_right = 0.5
	root.anchor_bottom = 0.5
	root.offset_left = -240.0
	root.offset_top = -140.0
	root.offset_right = 240.0
	root.offset_bottom = 140.0
	root.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_theme_constant_override("separation", 16)
	add_child(root)

	var title := Label.new()
	title.text = "归岚镇的守护者"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 32)
	root.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "电脑 / Steam 版"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(subtitle)

	var start_button := Button.new()
	start_button.text = "新的旅程"
	start_button.pressed.connect(SceneRouter.go_to_opening)
	root.add_child(start_button)

	var continue_button := Button.new()
	continue_button.text = "继续"
	continue_button.disabled = true
	root.add_child(continue_button)

	var settings_button := Button.new()
	settings_button.text = "设置"
	settings_button.disabled = true
	root.add_child(settings_button)

	var quit_button := Button.new()
	quit_button.text = "退出"
	quit_button.pressed.connect(get_tree().quit)
	root.add_child(quit_button)
