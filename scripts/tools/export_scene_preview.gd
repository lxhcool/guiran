extends SceneTree

const DEFAULT_SCENE_PATH := "res://scenes/exploration/town/guiran_town_tilemap_work.tscn"
const DEFAULT_OUTPUT_PATH := "res://.codex/previews/guiran_town_tilemap_work_preview.png"
const DEFAULT_WAIT_FRAMES := 8

var _scene_path := DEFAULT_SCENE_PATH
var _output_path := DEFAULT_OUTPUT_PATH
var _wait_frames := DEFAULT_WAIT_FRAMES
var _frame_count := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() >= 1 and not args[0].is_empty():
		_scene_path = args[0]
	if args.size() >= 2 and not args[1].is_empty():
		_output_path = args[1]
	if args.size() >= 3 and args[2].is_valid_int():
		_wait_frames = max(args[2].to_int(), 1)

	var packed_scene := load(_scene_path) as PackedScene
	if packed_scene == null:
		push_error("无法加载场景: %s" % _scene_path)
		quit(1)
		return

	var scene := packed_scene.instantiate()
	root.add_child(scene)


func _process(_delta: float) -> bool:
	_frame_count += 1
	if _frame_count < _wait_frames:
		return false

	var output_dir := _resolve_output_dir(_output_path)
	if DirAccess.make_dir_recursive_absolute(output_dir) != OK:
		push_error("无法创建预览目录: %s" % output_dir)
		quit(2)
		return true

	var image := root.get_texture().get_image()
	if image == null or image.is_empty():
		push_error("未能获取场景预览图像。")
		quit(3)
		return true

	var save_error := image.save_png(_resolve_output_path(_output_path))
	if save_error != OK:
		push_error("保存预览图失败: %s" % _output_path)
		quit(4)
		return true

	print("PREVIEW_SAVED:%s" % _resolve_output_path(_output_path))
	quit()
	return true


func _resolve_output_path(path: String) -> String:
	if path.begins_with("res://") or path.begins_with("user://"):
		return ProjectSettings.globalize_path(path)
	return path


func _resolve_output_dir(path: String) -> String:
	return _resolve_output_path(path).get_base_dir()
