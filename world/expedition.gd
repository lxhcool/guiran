extends Node2D

const Progress = preload("res://world/act_progress.gd")
const Weather = preload("res://world/weather.gd")
const FieldPoint = preload("res://world/field_point.gd")
const MAPS: Array[PackedScene] = [
	preload("res://world/river_hamlet.tscn"),
	preload("res://world/woodland.tscn"),
	preload("res://world/sluice.tscn"),
]
const MASKS: Array[Texture2D] = [
	preload("res://art/chapter/village_water.png"),
	preload("res://art/chapter/woodland_water.png"),
	preload("res://art/chapter/sluice_water.png"),
]
const NAMES := ["渡口村", "苔溪林道", "旧河闸"]
const VILLAGE_GATE := Vector2(848, 339)
const WOODLAND_GATE := Vector2(61, 344)
const WOODLAND_FAR_GATE := Vector2(791, 314)
const SLUICE_GATE := Vector2(75, 291)
const FLOWS := [Vector2(0, 1), Vector2(0.65, 0.2), Vector2(-0.45, 1)]
const BATTLE = preload("res://battle/duel.tscn")
const MILL_WHEEL = preload("res://art/chapter/mill_wheel.png")
const OPEN_GATE = preload("res://art/chapter/sluice_open.png")
const Impact = preload("res://battle/impact_fx.gd")

const OPENING := [
	{"speaker": "兰姨", "text": "白芷要送一箱药去林道工棚。上个月你就说想自己接活，这趟你愿意去吗？"},
	{"speaker": "学徒", "text": "愿意。箱子交到谁手里？"},
	{"speaker": "兰姨", "text": "白芷在药铺等你。我放了一卷布在你包里。先去找齐叔，他留了件东西给你。拿回来，我教你做衣服。"},
]
const OPENING_SHOTS := [Vector2(285, 253), Vector2(308, 263), Vector2(372, 267)]


@onready var slot: Node2D = $Village
@onready var player = $Swordsman
@onready var camera: Camera2D = $Swordsman/Camera
@onready var scenery: CanvasLayer = $Interface
@onready var title: Label = $Interface/Location/Title
@onready var objective: Label = $Interface/Objective
@onready var prompt: PanelContainer = $Interface/Prompt
@onready var prompt_action: Label = $Interface/Prompt/Content/Action
@onready var status: Label = $Interface/Status
@onready var outfit: Button = $Interface/Outfit
@onready var inventory: Button = $Interface/Inventory
@onready var fade: ColorRect = $Transition/Curtain
@onready var field = $Interface/FieldPanel

var state := Progress.new()
var save_path := "user://wardrobe-act-one.json"
var busy := false
var duel
var points: Array[FieldPoint] = []
var nearby: FieldPoint
var wheel: Sprite2D
var weather: Node2D
var opening := false
var shot: Tween


func _ready() -> void:
	get_window().title = "渡口村 · 第一幕"
	field.closed.connect(_close_panel)
	field.bag_action.connect(_bag_action)
	field.wardrobe_requested.connect(_show_wardrobe)
	field.craft_requested.connect(_craft_outfit)
	field.inventory_requested.connect(_show_bag)
	field.dialogue_page.connect(_opening_shot)
	outfit.pressed.connect(_show_wardrobe)
	inventory.pressed.connect(_show_bag)
	var arrival := state.load_file(save_path)
	if state.zone != Progress.Zone.VILLAGE:
		_set_map(state.zone, arrival)
	else:
		player.position = arrival
		camera.reset_smoothing()
		camera.force_update_scroll()
		_connect_map()
	player.wear_outfit(state.outfit)
	_update_interface()
	if not state.opening_seen and state.step == Progress.Step.OPENING:
		_begin_opening()


func _process(_delta: float) -> void:
	if is_instance_valid(wheel) and wheel.visible:
		wheel.frame = int(Time.get_ticks_msec() / 105.0) % wheel.hframes
	if busy or field.has_modal():
		return
	nearby = null
	var closest := INF
	for point in points:
		if not point.visible:
			continue
		var distance: float = player.position.distance_to(point.position)
		if distance < point.reach and distance < closest:
			closest = distance
			nearby = point
	_update_prompt()


func _update_prompt() -> void:
	if not nearby:
		prompt.hide()
		return
	var action := "对话" if nearby.caption.begins_with("和") else nearby.caption
	if action != prompt_action.text:
		prompt_action.text = action
		prompt.reset_size()
	var sprite := nearby.visual
	var bounds := sprite.get_rect()
	var attachment := sprite.get_global_transform_with_canvas() * Vector2(bounds.get_center().x, bounds.position.y)
	prompt.position = (attachment - Vector2(prompt.size.x * 0.5, prompt.size.y + 7.0)).round()
	prompt.show()


func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo or busy:
		return
	var key: Key = event.physical_keycode
	if field.dialogue.visible:
		if opening and key == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			field.finish_dialogue()
		elif key == KEY_E or key == KEY_SPACE:
			get_viewport().set_input_as_handled()
			field.advance()
		return
	match key:
		KEY_ESCAPE:
			if not field.has_modal():
				return
			field.close_panel()
		KEY_C:
			if field.wardrobe.visible:
				field.close_panel()
			else:
				_show_wardrobe()
		KEY_I:
			if field.bag.visible:
				field.close_panel()
			else:
				_show_bag()
		KEY_E, KEY_SPACE:
			if field.has_modal() or not nearby:
				return
			_interact(nearby)
		_:
			return
	get_viewport().set_input_as_handled()


func _show_bag() -> void:
	if busy or field.dialogue.visible:
		return
	player.set_walking_enabled(false)
	prompt.hide()
	field.open_bag(state)


func _show_wardrobe(received := "", workshop := false) -> void:
	if busy or field.dialogue.visible:
		return
	player.set_walking_enabled(false)
	prompt.hide()
	field.open_wardrobe(state, received, workshop)


func _connect_map() -> void:
	points.clear()
	nearby = null
	var extent := MASKS[state.zone].get_size()
	camera.limit_right = extent.x
	camera.limit_bottom = extent.y
	weather = Weather.new()
	slot.add_child(weather)
	weather.install(slot, MASKS[state.zone], FLOWS[state.zone], player, state.zone)
	wheel = null
	var mill := slot.get_node_or_null("Mill/Mill") as Sprite2D
	if mill:
		wheel = Sprite2D.new()
		wheel.texture = MILL_WHEEL
		wheel.hframes = 8
		wheel.centered = false
		wheel.position = Vector2(16, 75)
		mill.add_child(wheel)
	var exit: Area2D = slot.get_node("Exit")
	exit.body_entered.connect(_request_map_change)
	for child in slot.get_children():
		if child is FieldPoint:
			points.append(child)
		if not child.is_in_group("encounter"):
			continue
		var encounter := child as Area2D
		if state.defeated.has(str(encounter.name)):
			slot.remove_child(encounter)
			encounter.queue_free()
		else:
			encounter.body_entered.connect(_request_battle.bind(encounter))
	_refresh_points()


func _refresh_points() -> void:
	for point in points:
		var id := String(point.interaction_id)
		var seen := not state.gathered.has(id)
		match id:
			"foreman":
				seen = state.step >= Progress.Step.DELIVER
				point.caption = "交付药箱" if state.step == Progress.Step.DELIVER else "和工头岑叔说话"
			"old_guard":
				var needs_hilt := state.step == Progress.Step.FITTING and state.guard_hilt == 0 and Progress.SWORD not in state.outfits
				point.caption = "向齐叔取旧护手" if needs_hilt else "和齐叔说话"
		point.visible = seen
		var shape := point.get_node_or_null("Collision") as CollisionShape2D
		if shape:
			shape.set_deferred("disabled", not seen)


func _request_map_change(body: Node2D) -> void:
	if body != player or busy or field.has_modal():
		return
	match state.zone:
		Progress.Zone.VILLAGE:
			if state.step < Progress.Step.DELIVER:
				_tell("学徒", ["先到药铺取药箱。我答应了兰姨，这趟药由我送。"])
				player.position = VILLAGE_GATE
				return
			_queue_map_change(Progress.Zone.WOODS, WOODLAND_GATE)
		Progress.Zone.WOODS:
			_queue_map_change(Progress.Zone.VILLAGE, VILLAGE_GATE)
		Progress.Zone.SLUICE:
			_queue_map_change(Progress.Zone.WOODS, WOODLAND_FAR_GATE)


func _queue_map_change(zone: Progress.Zone, arrival: Vector2) -> void:
	busy = true
	prompt.hide()
	player.set_walking_enabled(false)
	_change_map.call_deferred(zone, arrival)


func _change_map(zone: Progress.Zone, arrival: Vector2) -> void:
	await _fade_to(1.0)
	_set_map(zone, arrival)
	_save()
	await _fade_to(0.0)
	player.set_walking_enabled(true)
	busy = false


func _set_map(zone: Progress.Zone, arrival: Vector2) -> void:
	remove_child(slot)
	slot.queue_free()
	state.zone = zone
	slot = MAPS[zone].instantiate()
	add_child(slot)
	move_child(slot, 0)
	_connect_map()
	player.position = arrival
	camera.reset_smoothing()
	camera.force_update_scroll()
	_update_interface()


func _interact(point: FieldPoint) -> void:
	match point.interaction_id:
		&"tailor":
			_talk_to_tailor()
		&"workbench":
			_open_workshop()
		&"old_guard":
			_talk_to_guard()
		&"trail_notice":
			_tell("东桥路标", ["东桥通往林道。过石拱门是工棚，沿林道走到尽头是旧闸吊桥。"])
		&"apothecary":
			_apothecary()
		&"foreman":
			_foreman()
		&"kid":
			_tell("小禾苗", ["白芷药箱上那根绳子是我系的。我多打了个结，免得它在路上松开。"])
		&"villager":
			var line := "桥开了，送面粉的车今天能回来了。你要是饿了，炉子边那盘饼自己拿。"
			if state.step < Progress.Step.RETURN:
				line = "东头的吊桥收起来了。工棚的人这几天绕远路，多走半个时辰。"
			_tell("井边的婆婆", [line])
		&"mill_wheel":
			_tell("磨坊", ["车轴刚换过。转起来之后，只能听见水声。"])
		&"stone_notice":
			_tell("林道石刻", ["西面是渡口村。工棚在石拱门旁，旧闸往东走。"])
		&"herb_pond", &"herb_trees", &"moss":
			state.herbs += 1
			_pick_up(point, "采到用来制药的溪边草叶")
		&"cache":
			state.unlocked_weapon = maxi(1, state.unlocked_weapon)
			_pick_up(point, "获得修好的河刀 · 行囊可装备")
		&"clasp":
			state.leaf_clasp = true
			_pick_up(point, "获得铜叶扣 · 行囊可装备")
		&"gate":
			_gate()
		&"rest":
			state.restore_vitals()
			_update_interface()
			_save()
			field.notify("已休整 · HP 与 TP 恢复")
		&"sluice_wall":
			_tell("巡路记录", ["雨后吊桥需收起检查。旧闸若卡住，先清干净靠闸板的泥沙，再试升降绳。"])
		&"save":
			field.notify("冒险已记录" if _save() else "记录失败，请重试")


func _talk_to_tailor() -> void:
	match state.step:
		Progress.Step.FITTING:
			if Progress.SWORD in state.outfits:
				_tell("兰姨", ["做好的剑士装已经放进行囊了。按 C 试穿一下，看看袖子还碍不碍手。"],
					_show_wardrobe.bind(Progress.SWORD))
			elif state.guard_hilt == 0:
				_tell("兰姨", ["铺子里有布。你先找门外的齐叔，他答应把用旧的剑护手给你。"])
			else:
				_tell("兰姨", ["齐叔练剑用了它好多年。我能把他用惯的动作织进衣服。来，把护手和布放上裁缝台。"],
					_open_workshop)
		Progress.Step.CRAFT:
			_tell("兰姨", ["这只旧绳扣是工棚用的。岑叔用它收过多少回缆，他自己都记不清。把白芷给你的布拿来，正好做件巡路服。"],
				_open_workshop)
		_:
			_tell("兰姨", ["从外面回来，衣服哪里磨破了就跟我说。我用你带回来的料补。"])


func _talk_to_guard() -> void:
	if state.step == Progress.Step.FITTING and state.guard_hilt == 0 and Progress.SWORD not in state.outfits:
		_tell("退役护卫齐叔", [
			"这个护手跟我跑了十几年。你要做剑士装，就把它拿给兰姨。",
			"真碰上苔壳虫，等它把头缩回去以前再出剑。你那身衣服里会有两招能用上。",
		], _take_guard_hilt, "收下旧护手")
	else:
		_tell("退役护卫齐叔", ["每次出镇前，我都先试试剑扣紧了没有。吃过一回亏，就记住了。"])


func _take_guard_hilt() -> void:
	if state.step != Progress.Step.FITTING or state.guard_hilt > 0 or Progress.SWORD in state.outfits:
		return
	state.guard_hilt = 1
	_refresh_points()
	_save()
	field.notify("取得制作材料 · 旧护手")
	_update_interface()


func _open_workshop() -> void:
	var recipe := Progress.SWORD if state.step == Progress.Step.FITTING else Progress.RIVER
	if state.step == Progress.Step.FITTING or state.step == Progress.Step.CRAFT:
		_show_wardrobe(recipe, true)
	else:
		_tell("裁缝台", ["布剪、木尺和一卷上过蜡的线。兰姨每天收铺前，都把它们放回同一个地方。"])


func _craft_outfit(id: String) -> void:
	if not field.wardrobe.visible or not field.wardrobe.at_workbench:
		return
	if not state.make_outfit(id):
		return
	if id == Progress.RIVER:
		_set_step(Progress.Step.GATE)
	else:
		_update_interface()
		_save()
	_show_wardrobe(id)


func _foreman() -> void:
	if state.step == Progress.Step.DELIVER:
		_tell("工头岑叔", [
			"你是兰姨家的孩子吧？白芷的药可算到了。我签个收条，你拿回去给她。",
			"这只绳扣是我以前用的。你要学收缆，可以带回铺子做件巡路服。",
		], _deliver_medicine, "交付药箱")
	else:
		_tell("工头岑叔", ["去吊桥前先看看绳子的结。会收缆的人，一眼就知道该拽哪一根。"])


func _deliver_medicine() -> void:
	if state.step == Progress.Step.DELIVER:
		state.buckle = 1
		_set_step(Progress.Step.REPORT)
		field.notify("取得工棚收条和旧绳扣")


func _apothecary() -> void:
	match state.step:
		Progress.Step.FITTING:
			_tell("药师白芷", ["箱子给你留着。等你换好剑士装再来，东路最近常有野兽挡道。"])
		Progress.Step.REQUEST:
			_tell("药师白芷", [
				"这箱药是给工棚的。过东桥沿着林道走，看到石拱就去找岑叔。",
				"请他在收条上签个字。药铺得凭收条入账，我在这里等你回来。",
			], _set_step.bind(Progress.Step.DELIVER), "接下送药委托")
		Progress.Step.DELIVER:
			_tell("药师白芷", ["箱子送到石拱旁的工棚，交给岑叔本人。"])
		Progress.Step.REPORT:
			_tell("药师白芷", [
				"签收了。八枚铜币是工钱，这卷布是我答应给兰姨留的，一并带回去吧。",
				"工棚还有车要从旧闸走。你要能把东头的吊桥放下来，他们就能把那车药送出去。",
			], _close_medicine_request, "交付收条")
		Progress.Step.RETURN:
			_tell("药师白芷", [
				"岑叔刚派人说桥能走了。工棚那辆车明天一早就能出发。",
				"北坡那边也托了人来找巡路的。你先回家吃口饭吧，下一份委托我给你留着。",
			], _complete_act, "完成委托")
		_:
			if state.herbs > 0:
				_tell("药师白芷", ["这草叶还能用。给你熬一瓶回气药，在行囊里就能喝。"], _brew)
			else:
				_tell("药师白芷", ["你在溪边看见带白花的草叶，就捎一株回来。我能用它熬回气药。"])


func _close_medicine_request() -> void:
	if state.step != Progress.Step.REPORT:
		return
	state.coins += 8
	state.cloth += 1
	_set_step(Progress.Step.CRAFT)
	field.notify("送药结算 · 铜币 +8 · 粗布 +1")


func _gate() -> void:
	if state.step < Progress.Step.GATE:
		_tell("吊桥的绞盘", ["绞盘的缆绳滑到了对面。要把它套回来，得有人会收缆。"])
	elif state.step == Progress.Step.GATE and state.outfit != Progress.RIVER:
		_tell("吊桥的绞盘", ["换上巡路服，就能用收缆把对岸那根绳子套回来。"], _show_wardrobe.bind(Progress.RIVER))
	elif state.step == Progress.Step.GATE:
		_tell("吊桥的绞盘", ["你把绳套抛过缺口，勾住了绞盘。缆绳一点点收紧，吊桥落到了石梁上。"],
			_open_sluice, "收缆放桥")
	else:
		_queue_map_change(Progress.Zone.SLUICE, SLUICE_GATE)


func _tell(name_text: String, lines: Array, after := Callable(), final_button := "完成") -> void:
	player.set_walking_enabled(false)
	prompt.hide()
	field.hero_outfit = state.outfit
	field.tell(name_text, lines, after, false, final_button)


func _close_panel() -> void:
	if opening:
		return
	if not busy:
		player.set_walking_enabled(true)


func _begin_opening() -> void:
	opening = true
	player.set_walking_enabled(false)
	prompt.hide()
	status.hide()
	outfit.hide()
	inventory.hide()
	objective.hide()
	field.tell("", OPENING, _finish_opening, true, "去找齐叔")


func _opening_shot(index: int) -> void:
	if not opening:
		return
	var offset: Vector2 = to_global(OPENING_SHOTS[index]) - player.global_position
	if shot and shot.is_valid():
		shot.kill()
	if index == 0:
		camera.position = offset
		camera.reset_smoothing()
		camera.force_update_scroll()
	else:
		shot = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		shot.tween_property(camera, "position", offset, 0.62)


func _finish_opening() -> void:
	if shot and shot.is_valid():
		shot.kill()
	camera.position = Vector2.ZERO
	camera.reset_smoothing()
	camera.force_update_scroll()
	opening = false
	state.opening_seen = true
	state.cloth = 1
	_set_step(Progress.Step.FITTING)
	status.show()
	outfit.show()
	inventory.show()
	objective.show()
	_close_panel()
	field.notify("方向键或 WASD 移动")


func _set_step(step: Progress.Step) -> void:
	state.step = step
	_refresh_points()
	_update_interface()
	_save()


func _open_sluice() -> void:
	busy = true
	player.set_walking_enabled(false)
	var winch := slot.get_node("SluiceWinch") as Node2D
	var rope := Impact.new()
	rope.kind = Impact.Kind.ROPE
	rope.color = Color("d3af75")
	rope.lifetime = 0.62
	rope.z_index = 6
	rope.position = player.position - Vector2(0, 19)
	rope.line_end = winch.position - Vector2(0, 23) - rope.position
	slot.add_child(rope)
	await get_tree().create_timer(0.55).timeout
	state.restore_vitals()
	_set_step(Progress.Step.GUARDIAN)
	_queue_map_change(Progress.Zone.SLUICE, SLUICE_GATE)


func _complete_act() -> void:
	_set_step(Progress.Step.COMPLETE)
	field.notify("第一幕完成 · 裁缝铺的第一份委托")


func _brew() -> void:
	state.herbs -= 1
	state.tonic += 1
	field.notify("获得回气药 · HP +16 / TP +4")
	_save()


func _pick_up(point: FieldPoint, note: String) -> void:
	state.gathered[String(point.interaction_id)] = true
	_refresh_points()
	field.notify(note)
	_save()


func _bag_action(action: String) -> void:
	var note := "已装备"
	match action:
		"save":
			note = "冒险已记录" if _save() else "记录失败，请重试"
		"tonic":
			if state.tonic > 0 and (state.hp < Progress.MAX_HP or state.tp < Progress.MAX_TP):
				state.tonic -= 1
				state.hp = mini(Progress.MAX_HP, state.hp + 16)
				state.tp = mini(Progress.MAX_TP, state.tp + 4)
				note = "喝下回气药，恢复部分 HP 与 TP"
			else:
				note = "目前体力充足"
		"clasp":
			state.clasp_equipped = state.leaf_clasp and not state.clasp_equipped
			note = "已装备" if state.clasp_equipped else "已卸下"
		_:
			if action.begins_with("weapon_"):
				state.weapon = clampi(int(action.get_slice("_", 1)), 0, state.unlocked_weapon)
			elif action.begins_with("outfit_"):
				var selected := action.get_slice("_", 1)
				if selected in state.outfits:
					state.outfit = selected
					if selected == Progress.SWORD and state.step == Progress.Step.FITTING:
						_set_step(Progress.Step.REQUEST)

	player.wear_outfit(state.outfit)
	if field.wardrobe.visible:
		field.wardrobe.equipped(state)
	else:
		field.refresh_bag(state, note)
	_update_interface()
	if action != "save":
		_save()


func _request_battle(body: Node2D, encounter: Area2D) -> void:
	if body != player or busy or field.has_modal() or state.defeated.has(str(encounter.name)):
		return
	if encounter.guardian and not state.guardian_met:
		_tell("学徒", [
			"果然堵在闸板下面。难怪岑叔他们怎么也摇不动绞盘。",
			"它受了惊，一抬钳就往桥柱上砸。得把它引离桥墩，工棚的人才能过来修闸。",
		], _engage_battle.bind(encounter), "上前拦住泥壳蟹")
	else:
		_engage_battle(encounter)


func _engage_battle(encounter: Area2D) -> void:
	if encounter.guardian:
		state.guardian_met = true
	busy = true
	prompt.hide()
	player.set_walking_enabled(false)
	_start_battle.call_deferred(encounter)


func _start_battle(encounter: Area2D) -> void:
	slot.process_mode = Node.PROCESS_MODE_DISABLED
	await _fade_to(1.0)
	scenery.hide()
	duel = BATTLE.instantiate()
	var damage: int = maxi(1, encounter.enemy_damage - int(state.clasp_equipped))
	duel.configure(state.hp, state.tp, encounter.enemy_health, damage, encounter.enemy_name,
		state.outfit == Progress.RIVER, Progress.BONUSES[state.weapon], encounter.guardian,
		encounter.mixed_pack, state.tonic, state.known_weaknesses)
	duel.closed.connect(_battle_closed.bind(encounter))
	add_child(duel)
	await _fade_to(0.0)
	duel.begin()


func _battle_closed(won: bool, escaped: bool, remaining_hp: int, remaining_tp: int,
		remaining_tonic: int, encounter: Area2D) -> void:
	await _fade_to(1.0)
	var earned: Dictionary = duel.rewards()
	duel.queue_free()
	duel = null
	state.tonic = remaining_tonic
	if won or escaped:
		state.hp = remaining_hp
		state.tp = remaining_tp
	if won:
		state.experience += int(earned.experience)
		state.coins += int(earned.coins)
		state.defeated[str(encounter.name)] = true
		if earned.weapon:
			state.unlocked_weapon = 2
			state.step = Progress.Step.RETURN
		slot.remove_child(encounter)
		encounter.queue_free()
		slot.process_mode = Node.PROCESS_MODE_INHERIT
		_update_interface()
	elif escaped:
		_set_map(Progress.Zone.WOODS, WOODLAND_GATE)
		_update_interface()
	else:
		state.restore_vitals()
		if state.zone == Progress.Zone.SLUICE:
			_set_map(Progress.Zone.SLUICE, SLUICE_GATE)
		else:
			_set_map(Progress.Zone.VILLAGE, Progress.HOME)
	_save()
	scenery.show()
	await _fade_to(0.0)
	player.set_walking_enabled(true)
	busy = false


func _update_interface() -> void:
	title.text = NAMES[state.zone]
	objective.text = Progress.OBJECTIVES[state.step]
	if state.step == Progress.Step.FITTING:
		if Progress.SWORD in state.outfits:
			objective.text = "按 C 换上亲手做好的剑士装"
		elif state.guard_hilt > 0:
			objective.text = "回裁缝台，用粗布和旧护手做剑士装"
	if state.step == Progress.Step.GATE and state.outfit == Progress.RIVER:
		objective.text = "去林道东头，用收缆放下吊桥"
	outfit.text = "C   换装 · %s" % Progress.OUTFIT_NAMES[state.outfit]
	status.text = "HP %d/%d    TP %d/%d    %d 铜币" % [state.hp, Progress.MAX_HP, state.tp, Progress.MAX_TP, state.coins]
	var gate_open := state.step >= Progress.Step.RETURN
	if wheel:
		wheel.visible = true
	if weather:
		weather.update_water(gate_open)
	if state.zone == Progress.Zone.SLUICE and state.step >= Progress.Step.RETURN:
		var gate := slot.get_node("DamBuilding/Sprite") as Sprite2D
		gate.texture = OPEN_GATE


func _save() -> bool:
	return state.save_file(save_path, player.position)


func _fade_to(opacity: float) -> void:
	fade.mouse_filter = Control.MOUSE_FILTER_STOP
	var transition := create_tween()
	transition.tween_property(fade, "color:a", opacity, 0.19)
	await transition.finished
	if is_zero_approx(opacity):
		fade.mouse_filter = Control.MOUSE_FILTER_IGNORE

