extends Panel

signal equip(id: String)
signal make_requested(id: String)
signal bag_requested
signal closed

const Progress = preload("res://world/act_progress.gd")
const APPRENTICE = preload("res://art/chapter/apprentice_walk.png")
const SWORD = preload("res://art/battle/swordsman.png")
const RIVER = preload("res://art/chapter/scout_battle.png")
const SAND := Color("765334")
const AQUA := Color("174846")

@onready var preview: TextureRect = $Display/Preview
@onready var name_label: Label = $Outfit
@onready var style: Label = $Style
@onready var description: RichTextLabel = $Description
@onready var equip_button: Button = $Equip
@onready var sword_tab: Button = $Sword
@onready var river_tab: Button = $River

var state: Progress
var selected := Progress.APPRENTICE
var at_workbench := false
var atlas := AtlasTexture.new()
var outfit_tween: Tween


func _ready() -> void:
	preview.texture = atlas
	sword_tab.pressed.connect(_select.bind(Progress.SWORD))
	river_tab.pressed.connect(_select.bind(Progress.RIVER))
	equip_button.pressed.connect(_activate)
	$Bag.pressed.connect(func(): bag_requested.emit())
	$Close.pressed.connect(func(): closed.emit())


func open(progress: Progress, requested := "", workshop := false) -> void:
	state = progress
	at_workbench = workshop
	selected = requested if not requested.is_empty() else state.outfit
	show()
	_sync(true)
	if not requested.is_empty() and not equip_button.disabled:
		equip_button.grab_focus()
	else:
		_focus_tab()


func equipped(progress: Progress) -> void:
	state = progress
	selected = state.outfit
	_sync(false)
	_focus_tab()
	var pulse := create_tween()
	preview.modulate = Color(1.16, 1.16, 1.10)
	pulse.tween_property(preview, "modulate", Color.WHITE, 0.27)


func _select(id: String) -> void:
	selected = id
	_sync(true)


func _activate() -> void:
	if selected in state.outfits and selected != state.outfit:
		equip.emit(selected)
	elif at_workbench and state.can_make_outfit(selected):
		make_requested.emit(selected)


func _focus_tab() -> void:
	if selected == Progress.RIVER:
		river_tab.grab_focus()
	else:
		sword_tab.grab_focus()


func _sync(animate: bool) -> void:
	var owned := selected == Progress.APPRENTICE or selected in state.outfits
	var wearing := selected == state.outfit
	var accent := AQUA if selected == Progress.RIVER else SAND
	var outfit_name: String = Progress.OUTFIT_NAMES[selected]
	match selected:
		Progress.APPRENTICE:
			atlas.atlas = APPRENTICE
			atlas.region = Rect2(290, 102, 44, 41)
			style.text = "裁缝铺的日常衣服"
		Progress.SWORD:
			atlas.atlas = SWORD
			atlas.region = Rect2(20, 15, 54, 61)
			style.text = "剑技 · 连击破防"
		Progress.RIVER:
			atlas.atlas = RIVER
			atlas.region = Rect2(20, 15, 54, 61)
			style.text = "水技 · 推迟敌方行动"
	$Heading.text = "裁缝台" if at_workbench else "换装"
	preview.self_modulate = Color.WHITE if owned or at_workbench else Color("82988e")
	name_label.text = outfit_name
	name_label.add_theme_color_override("font_color", accent)
	$Worn.text = "穿着中" if wearing else "已获得" if owned else "待制作"
	$Worn.add_theme_color_override("font_color", accent if wearing else Color("566c60"))
	sword_tab.set_pressed_no_signal(selected == Progress.SWORD)
	river_tab.set_pressed_no_signal(selected == Progress.RIVER)
	sword_tab.text = "剑士装 · 穿着中" if state.outfit == Progress.SWORD else "剑士装"
	river_tab.text = "巡路服 · 穿着中" if state.outfit == Progress.RIVER else "巡路服"
	if selected == Progress.APPRENTICE:
		description.text = "平时在铺子里干活穿的衣服。\n选中一件职业服，可以查看做法和招式。"
	elif not owned:
		var recipe: Dictionary = Progress.RECIPES[selected]
		description.text = "%s\n粗布　%d / 1\n%s　%d / 1" % [
			recipe.use, state.cloth, recipe.detail, state.recipe_detail_count(selected),
		]
	elif selected == Progress.SWORD:
		description.text = "[color=#6d4d2e]回锋斩[/color]　连续挥剑两次，削减剑弱点护盾。\n[color=#6d4d2e]重斩[/color]　待敌人破防后蓄力劈下。\n[color=#6d4d2e]架剑[/color]　减轻本轮和下一轮受到的伤害。"
	else:
		description.text = "[color=#28594f]收缆[/color]　推迟敌人出手，也能操作吊桥。\n[color=#28594f]听潮斩[/color]　趁破防以水技反击。\n[color=#28594f]回流[/color]　恢复生命，可以用增幅加强。"
	var making := not owned and at_workbench
	equip_button.disabled = wearing or (not owned and not (making and state.can_make_outfit(selected)))
	if wearing:
		equip_button.text = "当前穿着"
	elif owned:
		equip_button.text = "换上%s   ↵" % outfit_name
	else:
		equip_button.text = "制作%s   ↵" % outfit_name if making else "前往裁缝铺制作"
	if outfit_tween and outfit_tween.is_valid():
		outfit_tween.kill()
	preview.position.y = 1.0
	preview.modulate.a = 1.0
	if animate:
		preview.position.y += 5.0
		preview.modulate.a = 0.42
		outfit_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		outfit_tween.tween_property(preview, "position:y", 1.0, 0.20)
		outfit_tween.tween_property(preview, "modulate:a", 1.0, 0.20)
