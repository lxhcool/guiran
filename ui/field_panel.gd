extends Control

signal closed
signal bag_action(action: String)
signal wardrobe_requested
signal craft_requested(id: String)
signal inventory_requested
signal dialogue_page(index: int)

const Progress = preload("res://world/act_progress.gd")
const PORTRAITS := {
	"兰姨": preload("res://art/chapter/miller.png"),
	"工头岑叔": preload("res://art/chapter/keeper.png"),
	"退役护卫齐叔": preload("res://art/chapter/keeper.png"),
	"小禾苗": preload("res://art/chapter/kid.png"),
	"井边的婆婆": preload("res://art/chapter/villager.png"),
	"药师白芷": preload("res://art/chapter/healer.png"),
}
const APPRENTICE = preload("res://art/chapter/apprentice_walk.png")
const SWORD = preload("res://art/battle/swordsman.png")
const RIVER = preload("res://art/chapter/scout_battle.png")

@onready var dialogue: Control = $Dialogue
@onready var speaker: Label = $Dialogue/Speaker
@onready var words: Label = $Dialogue/Words
@onready var next: Button = $Dialogue/Next
@onready var portrait: TextureRect = $Dialogue/Portrait
@onready var bag: Panel = $Bag
@onready var gear: VBoxContainer = $Bag/Gear
@onready var supplies: Label = $Bag/Supplies
@onready var feedback: Label = $Bag/Feedback
@onready var wardrobe = $Wardrobe
@onready var toast: Label = $Toast

var pages: Array = []
var page := 0
var after_dialogue: Callable
var last_dialogue_button := "完成"
var toast_tween: Tween
var line_tween: Tween
var hero_outfit := Progress.APPRENTICE


func _ready() -> void:
	next.pressed.connect(advance)
	$Bag/Close.pressed.connect(close_panel)
	$Dialogue/Skip.pressed.connect(finish_dialogue)
	$Bag/Save.pressed.connect(func(): bag_action.emit("save"))
	$Bag/ChangeOutfit.pressed.connect(func(): wardrobe_requested.emit())
	wardrobe.bag_requested.connect(func(): inventory_requested.emit())
	wardrobe.closed.connect(close_panel)
	wardrobe.equip.connect(_equip_clothes)
	wardrobe.make_requested.connect(func(id: String): craft_requested.emit(id))


func tell(name_text: String, lines: Array, after := Callable(), can_skip := false,
		final_button := "完成") -> void:
	pages = lines
	page = 0
	after_dialogue = after
	last_dialogue_button = final_button
	$Dialogue/Skip.visible = can_skip
	_build_pages()
	speaker.text = name_text
	dialogue.show()
	_page()
	next.grab_focus()


func advance() -> void:
	page += 1
	if page < pages.size():
		_page()
		return
	finish_dialogue()


func finish_dialogue() -> void:
	if not dialogue.visible:
		return
	var finished := after_dialogue
	after_dialogue = Callable()
	dialogue.hide()
	closed.emit()
	if finished.is_valid():
		finished.call()


func _page() -> void:
	var line: Variant = pages[page]
	if line is Dictionary:
		speaker.text = line.speaker
		words.text = line.text
	else:
		words.text = line
	_show_speaker()
	for i in $Dialogue/Pages.get_child_count():
		var mark: ColorRect = $Dialogue/Pages.get_child(i)
		mark.color = Color("e8c890") if i == page else Color("7f927e") if i < page else Color("3b5141")
	next.text = "继续    E →" if page + 1 < pages.size() else "%s    E →" % last_dialogue_button
	if line_tween and line_tween.is_valid():
		line_tween.kill()
	words.modulate.a = 0.25
	line_tween = create_tween()
	line_tween.tween_property(words, "modulate:a", 1.0, 0.16)
	dialogue_page.emit(page)


func _build_pages() -> void:
	for mark in $Dialogue/Pages.get_children():
		$Dialogue/Pages.remove_child(mark)
		mark.queue_free()
	if pages.size() <= 1:
		return
	for _i in pages.size():
		var mark := ColorRect.new()
		mark.custom_minimum_size = Vector2(14, 3)
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		$Dialogue/Pages.add_child(mark)


func _show_speaker() -> void:
	var texture: Texture2D = PORTRAITS.get(speaker.text)
	if speaker.text == "学徒":
		if hero_outfit == Progress.APPRENTICE:
			texture = _head(APPRENTICE, Rect2(295, 106, 34, 33))
		else:
			texture = _head(RIVER if hero_outfit == Progress.RIVER else SWORD, Rect2(26, 22, 41, 45))
	portrait.texture = texture
	$Dialogue/PortraitWell.visible = texture != null
	portrait.visible = texture != null
	var left := 106.0 if texture else 33.0
	speaker.offset_left = left
	words.offset_left = left


func _head(texture: Texture2D, crop: Rect2) -> AtlasTexture:
	var head := AtlasTexture.new()
	head.atlas = texture
	head.region = crop
	return head


func has_modal() -> bool:
	return dialogue.visible or bag.visible or wardrobe.visible


func open_wardrobe(state: Progress, received := "", workshop := false) -> void:
	bag.hide()
	$Dim.show()
	toast.hide()
	wardrobe.open(state, received, workshop)


func _equip_clothes(id: String) -> void:
	bag_action.emit("outfit_" + id)


func open_bag(state: Progress) -> void:
	wardrobe.hide()
	if toast_tween and toast_tween.is_valid():
		toast_tween.kill()
	toast.hide()
	feedback.text = ""
	$Dim.show()
	bag.show()
	refresh_bag(state)
	if gear.get_child_count() > 0:
		(gear.get_child(0) as Button).grab_focus()


func refresh_bag(state: Progress, note := "") -> void:
	for child in gear.get_children():
		gear.remove_child(child)
		child.queue_free()
	for i in range(state.unlocked_weapon + 1):
		var bonus: int = Progress.BONUSES[i]
		_option("%s · 伤害 +%d" % [Progress.WEAPONS[i], bonus], "weapon_%d" % i, state.weapon == i)
	if state.leaf_clasp:
		_option("铜叶扣 · 受伤 −1", "clasp", state.clasp_equipped)
	if state.tonic > 0:
		_option("使用回气药 ×%d" % state.tonic, "tonic", false)
	supplies.text = "HP  %d / %d  ·  TP  %d / %d\n\n粗布   %d\n旧护手   %d\n旧绳扣   %d\n草叶   %d\n回气药   %d\n\n铜币   %d" % [
		state.hp, Progress.MAX_HP, state.tp, Progress.MAX_TP,
		state.cloth, state.guard_hilt, state.buckle, state.herbs, state.tonic, state.coins,
	]
	feedback.text = note
	if bag.visible and gear.get_child_count() > 0:
		(gear.get_child(0) as Button).grab_focus()


func _option(text: String, action: String, current: bool) -> void:
	var button := Button.new()
	button.custom_minimum_size = Vector2(0, 23)
	button.text = ("%s  ·  已装备" if current else "%s") % text
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	if current:
		button.add_theme_color_override("font_color", Color("d7cf8e"))
	button.pressed.connect(func(): bag_action.emit(action))
	gear.add_child(button)


func close_panel() -> void:
	wardrobe.hide()
	bag.hide()
	$Dim.hide()
	closed.emit()


func notify(text: String) -> void:
	if toast_tween and toast_tween.is_valid():
		toast_tween.kill()
	toast.text = text
	toast.modulate.a = 1.0
	toast.show()
	toast_tween = create_tween()
	toast_tween.tween_interval(2.1)
	toast_tween.tween_property(toast, "modulate:a", 0.0, 0.38)
	toast_tween.tween_callback(toast.hide)
