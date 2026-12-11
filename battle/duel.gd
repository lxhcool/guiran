extends CanvasLayer

signal closed(won: bool, escaped: bool, remaining_hp: int, remaining_tp: int, remaining_tonic: int)

const CommandTile = preload("res://battle/command_tile.tscn")
const Rules = preload("res://battle/tactics.gd")
const RIVER_POSES = preload("res://art/chapter/scout_battle.png")
const CRAB_POSES = preload("res://art/chapter/crab_battle.png")
const SKATER_POSES = preload("res://art/battle/skater.png")
const SLUICE_STAGE = preload("res://art/battle/sluice_arena.png")
const TURN_ICONS := {
	"hero": Rect2(34, 24, 24, 24),
	"mossback": Rect2(25, 31, 34, 34),
	"skater": Rect2(37, 48, 29, 29),
	"crab": Rect2(34, 29, 40, 40),
}
const TARGET_HEIGHT := {"mossback": 57.0, "skater": 38.0, "crab": 55.0}
const SKILL_COLOR := Color("a9e1db")
const GOLD := Color("f0ce95")
const DANGER := Color("ffc096")
const INPUT_KEYS := [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5]
enum View { MAIN, SKILLS, ITEMS, TARGET }

@onready var stage: Control = $Stage
@onready var motion = $Stage/Choreography
@onready var timeline = $Stage/TimelineCard/Timeline
@onready var log_label: Label = $Stage/Log
@onready var menu: Control = $Stage/Menu
@onready var menu_title: Label = $Stage/Menu/Title
@onready var rows: HBoxContainer = $Stage/Menu/Rows
@onready var detail_title: Label = $Stage/Readout/Title
@onready var detail: Label = $Stage/Readout/Detail
@onready var cursor: Polygon2D = $Stage/TargetCursor
@onready var result_panel = $Stage/Result
@onready var button: Button = $Stage/Result/Column/Continue
@onready var damage_number: Label = $Stage/Numbers/Damage

var rules := Rules.new()
var battle_data: Array = []
var actors: Array[Sprite2D] = []
var shadows: Array[Polygon2D] = []
var cards: Array[Panel] = []
var disposed: Array[int] = []
var base_badge: StyleBox
var selected_badge: StyleBox
var river_clothes := false
var guardian := false
var mixed := false
var backup_called := false
var awaiting_command := false
var won := false
var escaped := false
var boost := 0
var view: View
var previous_view: View
var options: Array = []
var described := -1
var queued_action: Dictionary
var current_action: Dictionary
var target_index := 0
var targets: Array[int] = []
var per_hit: Array[int] = []
var opponent_index := 0
var opponent_heavy := false
var projecting_delay := false


func configure(hp: int, tp: int, enemy_health: int, enemy_damage: int, display_name: String,
		wearing_river := false, bonus := 0, is_guardian := false, has_companion := false,
		tonic := 0, known := {}) -> void:
	rules.hero_hp = hp
	rules.tp = tp
	rules.bonus = bonus
	rules.tonic = tonic
	rules.known = known
	river_clothes = wearing_river
	guardian = is_guardian
	mixed = has_companion
	battle_data = Rules.encounter(enemy_health, enemy_damage, display_name, guardian, mixed)


func _ready() -> void:
	button.pressed.connect(_leave)
	motion.impact.connect(_on_impact)
	$Stage/PlayerStatus/Less.pressed.connect(_change_boost.bind(-1))
	$Stage/PlayerStatus/More.pressed.connect(_change_boost.bind(1))
	if river_clothes:
		motion.hero.texture = RIVER_POSES
	var portrait := AtlasTexture.new()
	portrait.atlas = motion.hero.texture
	portrait.region = Rect2(31, 23, 32, 34)
	$Stage/PlayerStatus/Portrait.texture = portrait
	if guardian:
		$Stage/Background.texture = SLUICE_STAGE
	if battle_data.is_empty():
		battle_data = Rules.encounter(31, 7, "苔壳虫", false, false)
	base_badge = $Stage/EnemyCard.get_theme_stylebox("panel")
	selected_badge = $Stage/EnemyCard.get_meta("selected")
	rules.begin(battle_data)
	for i in rules.foes.size():
		_add_actor(i, i == 0)
	if mixed:
		_place_enemy(0, Vector2(411, 214))
	menu.hide()
	_read("准备交手", "查看本轮顺序和敌人护盾。")
	_log("水声里传来一阵窸窣。" if not guardian else "泥壳蟹拦在桥上，举起了钳子。")
	_refresh()


func begin() -> void:
	await _run_until_player()


func _unhandled_key_input(event: InputEvent) -> void:
	if not awaiting_command or not event is InputEventKey or not event.pressed or event.echo:
		return
	var key: Key = event.physical_keycode
	if key == KEY_Q or key == KEY_E:
		_change_boost(-1 if key == KEY_Q else 1)
	elif key == KEY_ESCAPE and view != View.MAIN:
		match view:
			View.TARGET:
				_go_back_from_target()
			_:
				_show_main()
	elif key in INPUT_KEYS:
		var index: int = INPUT_KEYS.find(key)
		if index < options.size() and not options[index].get("disabled", false):
			options[index].callable.call()
	else:
		return
	get_viewport().set_input_as_handled()


func _change_boost(delta: int) -> void:
	if not awaiting_command:
		return
	boost = clampi(boost + delta, 0, mini(rules.bp, Rules.MAX_BOOST))
	_refresh()
	if view == View.TARGET and described >= 0 and options[described].index >= 0:
		_target_preview(target_index)
	else:
		_describe_focused()


func _show_main() -> void:
	view = View.MAIN
	_menu("选择行动", [
		_option("普攻", "使用剑攻击。按 E 增幅，每级多打一击。", _choose_attack.bind(Rules.ATTACK), false, -1, "strike"),
		_option("职业技能", "查看当前服装的五项技能与 TP 消耗。", _show_skills, false, -1, "skills"),
		_option("防御", "减轻受伤，下轮优先行动。", _defend, false, -1, "defend"),
		_option("道具", "回气药可恢复 HP 与 TP。", _show_items, false, -1, "items"),
		_option("撤退", "泥壳蟹挡住了退路。" if guardian else "撤回林道入口，保留已经消耗的资源。",
			_flee, guardian, -1, "leave"),
	])


func _show_skills() -> void:
	view = View.SKILLS
	var list: Array = []
	for skill in (Rules.RIVER_SKILLS if river_clothes else Rules.SWORD_SKILLS):
		var choice: Dictionary = skill
		list.append(_option(choice.name, choice.note,
			_choose_skill.bind(choice), rules.tp < choice.tp, -1, choice.kind, "%d TP" % choice.tp))
	_menu("巡路服技能   /   Esc 返回" if river_clothes else "剑士装技能   /   Esc 返回", list)


func _show_items() -> void:
	view = View.ITEMS
	_menu("道具   /   Esc 返回", [
		_option("回气药 ×%d" % rules.tonic, "恢复 16 HP 与 4 TP，占用一次行动。",
			_use_tonic, rules.tonic == 0 or (rules.hero_hp >= 40 and rules.tp >= 12), -1, "items"),
		_option("返回指令", "回到行动菜单。", _show_main, false, -1, "back"),
	])


func _choose_skill(skill: Dictionary) -> void:
	if rules.tp < int(skill.tp):
		return
	if skill.has("hits"):
		_choose_attack(skill)
	else:
		_commit(skill, -1)


func _choose_attack(action: Dictionary) -> void:
	if action.get("all", false):
		_commit(action, -1)
		return
	queued_action = action
	previous_view = view
	view = View.TARGET
	var list: Array = []
	for i in actors.size():
		var foe := rules.foes[i]
		if foe.hp > 0:
			var target_name := "泥壳蟹" if foe.key == "crab" else foe.title
			list.append(_option(target_name, "对这个目标使用%s。" % action.name, _commit.bind(action, i), false, i))
	list.append(_option("返回指令", "保留 TP 与 BP。", _go_back_from_target, false, -1, "back"))
	_menu("%s  ·  选择目标" % action.name, list)


func _go_back_from_target() -> void:
	if previous_view == View.SKILLS:
		_show_skills()
	else:
		_show_main()


func _defend() -> void:
	_commit({"name": "防御", "kind": "defend", "tp": 0}, -1)


func _use_tonic() -> void:
	if rules.tonic > 0:
		_commit({"name": "回气药", "kind": "tonic", "tp": 0}, -1)


func _flee() -> void:
	if not awaiting_command or guardian:
		return
	awaiting_command = false
	escaped = true
	await _finish(false)


func _commit(action: Dictionary, target: int) -> void:
	if not awaiting_command or rules.tp < int(action.tp):
		return
	awaiting_command = false
	_clear_target()
	menu.hide()
	_read(action.name, action.get("note", ""))
	current_action = action
	var spend_boost := boost if action.kind not in ["defend", "tonic"] else 0
	rules.spend(action.tp, spend_boost)
	boost = 0
	_refresh()
	_log("%s · %s%s" % ["巡路人" if river_clothes else "剑士", action.name, "   增幅 %d" % spend_boost if spend_boost > 0 else ""])
	if action.has("hits"):
		await _play_player_attack(action, target, spend_boost)
	else:
		await _play_support(action, spend_boost)
	if guardian and not backup_called and rules.foes[0].hp > 0 and rules.foes[0].hp * 2 <= rules.foes[0].max_hp:
		await _reinforce()
	rules.advance()
	await _run_until_player()


func _play_player_attack(action: Dictionary, selected: int, amount: int) -> void:
	targets.clear()
	if action.get("all", false):
		for i in rules.foes.size():
			if rules.foes[i].hp > 0:
				targets.append(i)
	else:
		targets.append(selected)
	per_hit = rules.hit_list(action, amount)
	var primary := targets[0]
	motion.aim(actors[primary], shadows[primary])
	match action.kind:
		"double":
			await motion.reversal(true)
		"river":
			await motion.river_cut()
		"flood", "sweep":
			await motion.sweep(action.kind == "flood")
		"rope":
			await motion.cast_rope()
		"cleave", "bind":
			await motion.committed_cut(action.kind == "cleave")
		_:
			if per_hit.size() > 1:
				await motion.empowered_attack(per_hit.size())
			else:
				await motion.sword_attack()
	for id in targets:
		if rules.foes[id].hp <= 0 and not id in disposed:
			disposed.append(id)
			shadows[id].hide()
			cards[id].hide()
			await motion.collapse(actors[id])


func _play_support(action: Dictionary, amount: int) -> void:
	var before := rules.hero_hp
	match action.kind:
		"defend":
			rules.defend()
		"ward":
			rules.ward_through = rules.round + 1 + amount
		"heal":
			rules.hero_hp = mini(40, rules.hero_hp + 13 + amount * 5)
		"cleanse":
			rules.hero_hp = mini(40, rules.hero_hp + 4 + amount * 2)
			rules.wet_through = 0
		"tonic":
			rules.tonic -= 1
			rules.hero_hp = mini(40, rules.hero_hp + 16)
			rules.tp = mini(12, rules.tp + 4)
	_refresh()
	if before != rules.hero_hp:
		_popup("+%d" % (rules.hero_hp - before), Vector2(148, 131), Color("b7e28f"), 17)
	await motion.rally(action.kind)


func _run_until_player() -> void:
	while rules.hero_hp > 0 and not rules.all_defeated() and rules.current() >= 0:
		opponent_index = rules.current()
		var foe := rules.foes[opponent_index]
		opponent_heavy = rules.heavy_action(opponent_index, rules.round)
		_refresh()
		_log("泥壳蟹扬起钳子，重砸！" if opponent_heavy else "%s 逼近。" % foe.title, DANGER if opponent_heavy else Color.WHITE)
		motion.aim(actors[opponent_index], shadows[opponent_index])
		await get_tree().create_timer(0.10).timeout
		if opponent_heavy:
			await motion.sluice_slam()
		elif foe.key == "skater":
			await motion.skater_leap()
		else:
			await motion.mossback_ram()
		rules.advance()
	if rules.hero_hp <= 0 or rules.all_defeated():
		await _finish(rules.all_defeated())
		return
	rules.guarded = false
	awaiting_command = true
	_player_hint()
	_refresh()
	_show_main()


func _player_hint() -> void:
	if guardian and 0 in rules.order and rules.heavy_action(0, rules.round):
		if rules.foes[0].delay_through >= rules.round and rules.foes[0].shield <= rules.bp + 1:
			_log("收缆奏效，你先行动。按 E 增幅普攻，连击可在重砸前破盾。", SKILL_COLOR)
		else:
			_log("泥壳蟹还没重砸。先破防可打断，防御可减伤。", DANGER)
		return
	if guardian and 0 in rules.forecast(rules.round + 1) and rules.heavy_action(0, rules.round + 1):
		var ready_to_bind := river_clothes and rules.tp >= 2 and rules.foes[0].delay_through < rules.round + 1
		_log("泥壳蟹下轮抢先重砸。按 2 打开技能，试试「收缆」。" if ready_to_bind
			else "下轮泥壳蟹准备重砸。可以先防御，争取下轮先手。", DANGER)
		return
	if guardian and river_clothes and rules.foes[0].hp > 0 and rules.foes[0].shield == 0:
		_log("泥壳蟹破防。趁它起身前，用「听潮斩」打出更高伤害。", SKILL_COLOR)
		return
	_log("轮到巡路人。" if river_clothes else "轮到剑士。")


func _reinforce() -> void:
	backup_called = true
	rules.add_foe(Rules.river_skater())
	_place_enemy(0, Vector2(396, 222))
	_add_actor(rules.foes.size() - 1, false)
	_log("泥壳蟹敲响木槽，一只溪跃蛙从水下赶来。")
	await get_tree().create_timer(0.43).timeout


func _on_impact(to_player: bool, index: int, at: Vector2) -> void:
	if to_player:
		var value := rules.foe_attack(opponent_index, opponent_heavy)
		_popup(str(value), at + Vector2(-14, -38), Color("f1ac7c"), 20)
	else:
		for id in targets:
			var answer := rules.hit_foe(id, per_hit[index], current_action.type, current_action)
			if answer.is_empty():
				continue
			var popup_at := actors[id].position + Vector2(-28 + index * 16, -112 + index * 5)
			_popup(str(answer.damage), popup_at, GOLD if answer.weak else Color("fff2d6"), 21)
			if id != targets[0]:
				motion.touch_all(actors[id].position, current_action.type == "水")
			if answer.broke:
				_popup("破防", popup_at + Vector2(10, -23), SKILL_COLOR, 13)
				motion.break_shield(actors[id].position)
				_log("%s的护盾破裂，本轮余下行动与下一轮行动取消。" % rules.foes[id].title)
			elif current_action.get("delay", false):
				_popup("行动推迟", popup_at + Vector2(10, -19), SKILL_COLOR, 11)
				_log("缆绳绊住了%s，行动延后。" % rules.foes[id].title, SKILL_COLOR)
			elif answer.weak:
				_popup("弱点", popup_at + Vector2(10, -19), SKILL_COLOR, 10)
	_refresh()


func _add_actor(index: int, first: bool) -> void:
	var actor := $Stage/EnemyActor as Sprite2D
	var shadow := $Stage/EnemyShadow as Polygon2D
	var card := $Stage/EnemyCard as Panel
	if not first:
		actor = actor.duplicate() as Sprite2D
		shadow = shadow.duplicate() as Polygon2D
		card = card.duplicate() as Panel
		stage.add_child(shadow)
		stage.move_child(shadow, $Stage/PlayerShadow.get_index() + 1)
		stage.add_child(actor)
		stage.move_child(actor, $Stage/PlayerActor.get_index() + 1)
		stage.add_child(card)
		card.position += Vector2(0, 55 * index)
		actor.scale = Vector2(1.65, 1.65)
		shadow.scale = Vector2(0.71, 0.74)
	actor.modulate = Color.WHITE
	actor.frame = 0
	var key := rules.foes[index].key
	actor.texture = CRAB_POSES if key == "crab" else (SKATER_POSES if key == "skater" else preload("res://art/battle/mossback.png"))
	actors.append(actor)
	shadows.append(shadow)
	cards.append(card)
	_place_enemy(index, Vector2(421, 218) if first else Vector2(536, 214))


func _place_enemy(index: int, where: Vector2) -> void:
	actors[index].position = where
	shadows[index].position = where + Vector2(0, 1)


func rewards() -> Dictionary:
	return {
		"experience": 44 if guardian else (18 if mixed else 12),
		"coins": 32 if guardian else (12 if mixed else 8),
		"weapon": guardian,
	}


func _finish(victory: bool) -> void:
	won = victory
	menu.hide()
	_clear_target()
	if not escaped:
		await motion.end_battle(won)
	for layer in [$Stage/TimelineCard, $Stage/Log, $Stage/Readout, $Stage/PlayerStatus]:
		layer.hide()
	for card in cards:
		card.hide()
	result_panel.present(victory, escaped, rewards(), rules.hero_hp, rules.tp)


func _leave() -> void:
	button.disabled = true
	closed.emit(won, escaped, rules.hero_hp, rules.tp, rules.tonic)


func _refresh() -> void:
	_refresh_timeline()
	for i in cards.size():
		var foe := rules.foes[i]
		var shield: Label = cards[i].get_node("Shield")
		var hp: ProgressBar = cards[i].get_node("HP")
		(cards[i].get_node("Name") as Label).text = "%s   %d/%d" % [foe.title, foe.hp, foe.max_hp]
		shield.text = "破防" if foe.shield == 0 else "护盾 %d" % foe.shield
		shield.add_theme_color_override("font_color", SKILL_COLOR if foe.shield == 0 else GOLD)
		hp.max_value = foe.max_hp
		hp.value = foe.hp
		var found: Array = rules.known.get(foe.key, [])
		var symbols := PackedStringArray()
		for weakness in foe.weaknesses:
			symbols.append(weakness if weakness in found else "?")
		(cards[i].get_node("Weaknesses") as Label).text = "弱点  %s%s" % [" / ".join(symbols),
			"   攻击下降" if foe.weakened_through >= rules.round else ""]
	$Stage/PlayerStatus/Name.text = "%s%s" % ["巡路人 · 巡路服" if river_clothes else "剑士",
		"   浸湿" if rules.wet_through >= rules.round else ""]
	$Stage/PlayerStatus/HPText.text = "HP %d/40" % rules.hero_hp
	$Stage/PlayerStatus/TPText.text = "TP %d/12" % rules.tp
	$Stage/PlayerStatus/HP.value = rules.hero_hp
	$Stage/PlayerStatus/TP.value = rules.tp
	var reserve := rules.bp - boost
	$Stage/PlayerStatus/Focus.text = "增幅  [color=#f6c172]%s[/color][color=#a7d2c0]%s[/color][color=#bcb795]%s[/color]" % [
		"◆".repeat(boost), "◆".repeat(reserve), "◇".repeat(Rules.MAX_BP - rules.bp),
	]
	$Stage/PlayerStatus/Less.disabled = not awaiting_command or boost == 0
	$Stage/PlayerStatus/More.disabled = not awaiting_command or boost >= mini(rules.bp, Rules.MAX_BOOST)


func _refresh_timeline(delay_preview := -2) -> void:
	var next_round := rules.round + 1
	projecting_delay = delay_preview >= 0
	timeline.show_round(rules.round, _turn_names(rules.order, rules.round),
		_turn_names(rules.forecast(next_round, delay_preview), next_round, delay_preview), projecting_delay)


func _turn_names(ids: Array[int], which_round: int, preview := -2) -> Array:
	var items: Array = []
	for id in ids:
		if id == Rules.PLAYER:
			items.append({"title": "巡路人" if river_clothes else "剑士", "texture": motion.hero.texture, "crop": TURN_ICONS.hero})
		else:
			var foe := rules.foes[id]
			var danger := rules.heavy_action(id, which_round)
			var delayed := id == preview or foe.delay_through >= which_round
			var title := "重砸" if danger else foe.title
			items.append({"title": title, "texture": actors[id].texture, "crop": TURN_ICONS[foe.key],
				"danger": danger, "delayed": delayed})
	return items


func _option(text: String, note: String, callback: Callable, inactive := false, index := -1,
		glyph := "strike", cost := "") -> Dictionary:
	return {
		"text": text, "note": note, "callable": callback, "disabled": inactive,
		"index": index, "glyph": glyph, "cost": cost,
	}


func _menu(title: String, choices: Array) -> void:
	menu_title.text = title
	menu.show()
	options = choices
	for child in rows.get_children():
		rows.remove_child(child)
		child.queue_free()
	described = -1
	var available: Array[Button] = []
	for i in choices.size():
		var data: Dictionary = choices[i]
		var pick = CommandTile.instantiate()
		pick.caption = data.text
		if data.glyph == "skills":
			pick.caption = "技能"
		pick.keycap = str(i + 1)
		pick.cost = data.cost
		pick.custom_minimum_size = Vector2(70, 59)
		pick.accessibility_name = data.text
		pick.disabled = data.disabled
		if data.index >= 0:
			pick.portrait = actors[data.index].texture
			pick.crop = TURN_ICONS[rules.foes[data.index].key]
			pick.cost = "护盾 %d" % rules.foes[data.index].shield if rules.foes[data.index].shield > 0 else "破防"
		pick.pressed.connect(data.callable)
		pick.focus_entered.connect(_describe.bind(i))
		rows.add_child(pick)
		if not pick.disabled:
			pick.mouse_entered.connect(pick.grab_focus)
			available.append(pick)
		else:
			pick.tooltip_text = "TP 不足" if view == View.SKILLS else data.note
	if available.is_empty():
		_describe(0)
		return
	for i in available.size():
		var pick := available[i]
		pick.focus_neighbor_left = pick.get_path_to(available[posmod(i - 1, available.size())])
		pick.focus_neighbor_right = pick.get_path_to(available[(i + 1) % available.size()])
		pick.focus_neighbor_top = pick.get_path_to(pick)
		pick.focus_neighbor_bottom = pick.get_path_to(pick)
	available[0].grab_focus()


func _describe_focused() -> void:
	for i in rows.get_child_count():
		if (rows.get_child(i) as Button).has_focus():
			_describe(i)
			return


func _describe(index: int) -> void:
	if described >= 0:
		rows.get_child(described).set_selected(false)
	described = index
	rows.get_child(index).set_selected(true)
	var data: Dictionary = options[index]
	if data.index >= 0:
		_target_preview(data.index)
	else:
		_clear_target()
		_read(data.text, data.note)


func _clear_target() -> void:
	if projecting_delay:
		_refresh_timeline()
	cursor.hide()
	for card in cards:
		card.add_theme_stylebox_override("panel", base_badge)


func _target_preview(index: int) -> void:
	_clear_target()
	target_index = index
	cards[index].add_theme_stylebox_override("panel", selected_badge)
	var actor := actors[index]
	var foe := rules.foes[index]
	cursor.position = actor.position - Vector2(0, actor.scale.y * TARGET_HEIGHT[foe.key] + 8.0)
	cursor.show()
	var text := "护盾 %d" % foe.shield if foe.shield > 0 else "破防中"
	var element: String = queued_action.type
	var known_weak: bool = element in rules.known.get(foe.key, [])
	var hint := "命中已知%s弱点" % element if known_weak else "%s属性" % element
	var preview := "%s  ·  HP %d/%d  ·  %s  ·  增幅 ×%d" % [text, foe.hp, foe.max_hp, hint, boost]
	if queued_action.get("delay", false):
		_refresh_timeline(index)
		preview = "%s  ·  HP %d/%d  ·  上方显示收缆后的下轮顺序" % [text, foe.hp, foe.max_hp]
	_read(foe.title, preview)


func _read(heading: String, body: String) -> void:
	detail_title.text = heading
	detail.text = body


func _log(text: String, ink := Color.WHITE) -> void:
	log_label.text = text
	log_label.add_theme_color_override("font_color", ink)


func _popup(value: String, at: Vector2, ink: Color, size: int) -> void:
	var popup := damage_number.duplicate() as Label
	popup.position = at
	popup.modulate = ink
	popup.text = value
	popup.add_theme_font_size_override("font_size", size)
	popup.show()
	$Stage/Numbers.add_child(popup)
	var rise := create_tween().set_parallel()
	rise.tween_property(popup, "position:y", popup.position.y - 20, 0.51)
	rise.tween_property(popup, "modulate:a", 0.0, 0.19).set_delay(0.32)
	rise.chain().tween_callback(popup.queue_free)

