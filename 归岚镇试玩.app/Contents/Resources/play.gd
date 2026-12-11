extends SceneTree

const Chapter = preload("res://world/guiran/chapter_one.tscn")

var playthrough := 0


func _initialize() -> void:
	root.window_input.connect(_on_window_input)
	call_deferred("_start")


func _on_window_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.meta_pressed and event.physical_keycode == KEY_R:
		call_deferred("_start")


func _start() -> void:
	if is_instance_valid(current_scene):
		var previous := current_scene
		root.remove_child(previous)
		previous.queue_free()
	playthrough += 1
	var chapter := Chapter.instantiate()
	chapter.save_path = "user://guiran-opening-play-%d-%d.cfg" % [OS.get_process_id(), playthrough]
	root.add_child(chapter)
	current_scene = chapter
	root.title = "归岚镇的守护者 · 开场试玩"
	print("开场试玩第 %d 次启动，从头开始" % playthrough)
