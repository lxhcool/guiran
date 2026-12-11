extends "res://world/guiran/town.gd"

const Home = preload("res://world/guiran/opening_home.tscn")
const WinterStreet = preload("res://world/guiran/winter_street.tscn")
const SacredGrove = preload("res://world/guiran/sacred_grove.tscn")
const ROOM_TONE = preload("res://art/guiran/opening/room.wav")
const BOARDS = preload("res://art/guiran/opening/boards.wav")
const COLD_WIND = preload("res://art/guiran/winter/cold_wind.wav")
const SNOW_STEP = preload("res://art/guiran/winter/snow_step.wav")
const SISTER_MORNING = preload("res://art/guiran/opening/sister_morning_walk.png")
const SISTER_COAT = preload("res://art/guiran/opening/sister_coat_walk.png")
const GRIPS = preload("res://art/guiran/opening/holding_points.gd")
const OPENING_SAVE := "user://guiran-chapter-one.cfg"
const TALK_DISTANCE := 43.0
const SCARF_HEIGHT := -36.0
const BASKET_HANDLE := Vector2(0, 3)
enum Winter { HOME, ASSEMBLY, PROCESSION, GROVE }

const VILLAGER_LINES := {
	&"ayu": ["阿榆", "新年好！我本想抢个前排，出来一看，阿梅婶已经把灯点好了。"],
	&"smith": ["铁叔", "过年好！往北走的石板有冰，手腾不出来就走慢些。"],
	&"mei": ["阿梅", "新年好。哎呀，还是两盏灯呢。待会儿一人挂一盏，别弄混了。"],
	&"mayor": ["村长", "人都到齐了。咱们沿街走到北村口。你们准备好了吗？"],
}
const FORGOTTEN_LAMPS := [
	["妹妹", "等一下，灯笼呢？布带在篮子里，灯还没拿。"],
	["哥哥", "……我把它们搁在床脚边了。你等等，我去拿。"],
]
const PORTRAITS := {
	"妹妹": preload("res://art/guiran/opening/sister_portrait.png"),
	"哥哥": preload("res://art/guiran/opening/brother_portrait.png"),
}
const OPENING_LINES := [
	{"speaker": "妹妹", "text": "快点快点！再磨蹭，\n神树底下好位置都要被阿梅婶她们占光了！"},
	{"speaker": "哥哥", "text": "……每年也就你抢在最前面。去年是谁在雪地里\n站不到一刻钟，冻得把冰手全塞我袖子里的？"},
	{"speaker": "妹妹", "text": "那是去年！今年我早早就把手炉塞篮子里了——而且你看天都\n快蒙蒙亮了，听说今天还要给满岁的村民祈来年的平安灯呢！"},
]
const HOME_DETAILS := {
	&"old_quilt": ["蓝被子", "被角有好几块补丁。最新那块的线还没磨毛。"],
	&"frosted_window": ["窗台", "积雪压弯了窗外的枝条。手贴上玻璃，寒气立刻渗进掌心。"],
	&"mending_stool": ["针线凳", "灰布只缝了一半。穿好线的针还别在布边。"],
	&"snow_boots": ["雪靴", "两只鞋尖朝着门，上面还沾着昨天带回来的雪泥。"],
	&"wardrobe": ["衣柜", "两件旧外套挨着挂在一起。上层叠好的布巾透着一点皂角味。"],
	&"washstand": ["洗漱架", "昨晚盛好的水凉透了。盆边的布巾是干的。"],
}

@onready var card: Control = $Interface/OpeningCard
@onready var hint: Button = $Interface/OpeningHint
@onready var dialogue: Button = $Interface/OpeningDialogue
@onready var dialogue_portrait: TextureRect = $Interface/OpeningDialogue/Portrait
@onready var dialogue_text: Control = $Interface/OpeningDialogue/Text
@onready var departure_choices: Control = $Interface/OpeningDialogue/DepartureChoices
@onready var basket: Sprite2D = $Basket
@onready var lamp: Sprite2D = $Lantern
@onready var second_lamp: Sprite2D = $SecondLamp
@onready var scarf: Sprite2D = $Sibling/Scarf
@onready var wrapping: Sprite2D = $Wrapping
@onready var brother_reach: Node2D = $BrotherReach
@onready var sister_reach: Node2D = $SisterReach
@onready var brother_other_reach: Node2D = $BrotherOtherReach
@onready var ambience: AudioStreamPlayer = $Ambience
@onready var footsteps: AudioStreamPlayer = $Footsteps
@onready var door: AudioStreamPlayer = $Door
@onready var winter_objective: Label = $Interface/WinterObjective

var opening_seen := false
var door_unlatched := false
var winter_stage: int = Winter.HOME
var ritual_prompt := false
var grove_rescued := false
var forgotten_line := -1
var lamps_requested := false
var carrying_basket := false
var first_lamp_collected := false
var lamps_collected := false
var dressed := false
var line_index := -1
var hint_target: StringName
var stage_movement: Tween
var hearth_time := 0.0
var step_distance := 0.0
var last_step_at := Vector2.ZERO


func _init() -> void:
	save_path = OPENING_SAVE


func _ready() -> void:
	hint.pressed.connect(func(): _use(hint_target))
	dialogue.pressed.connect(_advance_dialogue)
	departure_choices.get_node("Wait").pressed.connect(_defer_departure)
	departure_choices.get_node("Go").pressed.connect(_depart_with_villagers)
	get_window().title = "归岚镇的守护者"
	var checkpoint := ConfigFile.new()
	if checkpoint.load(save_path) == OK:
		opening_seen = checkpoint.get_value("chapter", "ready_to_leave", false) == true
		door_unlatched = opening_seen and checkpoint.get_value("chapter", "door_unlatched", false) == true
		lamps_collected = door_unlatched or checkpoint.get_value("chapter", "lamps_collected", false) == true
		if door_unlatched:
			winter_stage = clampi(int(checkpoint.get_value("chapter", "winter_stage", Winter.HOME)), Winter.HOME, Winter.GROVE)
			grove_rescued = winter_stage == Winter.GROVE and checkpoint.get_value("chapter", "grove_rescued", false) == true

	if winter_stage != Winter.HOME:
		var arrival := &"assembly" if winter_stage == Winter.PROCESSION else &"home"
		_place(&"outside", &"clearing" if grove_rescued else arrival)
	elif opening_seen:
		_place(&"home", &"arrival")
	else:
		_place(&"home", &"wake")
		await _introduce_home()


func _room_scene(target: StringName) -> PackedScene:
	if target == &"home":
		return Home
	return SacredGrove if winter_stage == Winter.GROVE else WinterStreet


func _place(target: StringName, marker: StringName) -> void:
	super._place(target, marker)
	var outside := target == &"outside"
	title.visible = outside
	if outside:
		title.text = "神树林地" if winter_stage == Winter.GROVE else "归岚村"
	status.hide()
	var room_sound: AudioStreamWAV = (COLD_WIND if outside else ROOM_TONE).duplicate()
	room_sound.loop_end = roundi(room_sound.get_length() * room_sound.mix_rate)
	room_sound.loop_mode = AudioStreamWAV.LOOP_FORWARD
	ambience.stream = room_sound
	ambience.volume_db = -20.0 if outside else -16.0
	if DisplayServer.get_name() != "headless":
		ambience.play()
	footsteps.stream = SNOW_STEP if outside else BOARDS
	last_step_at = player.position
	step_distance = 0.0
	carrying_basket = opening_seen
	first_lamp_collected = lamps_collected
	dressed = opening_seen
	follower.get_node("Sprite").texture = SISTER_COAT
	player.visible = opening_seen
	if outside:
		_setup_winter_street()
		_update_props()
		return
	points.erase(space.get_node("Points/PickUpLanterns"))
	space.get_node("BrotherSleeping").visible = not opening_seen
	space.get_node("SisterSleeping").visible = not opening_seen
	if opening_seen:
		follower.position = player.position + Vector2(25, -9)
		follower.follow_from_here()
	else:
		follower.position = Vector2(505, 176)
		_pose(follower, 4)
	if door_unlatched:
		space.get_node("DoorLight").energy = 0.65
	_update_props()


func _setup_winter_street() -> void:
	for actor in [player, follower]:
		var sprite := actor.get_node("Sprite") as Sprite2D
		sprite.scale = Vector2(0.38, 0.38)
		sprite.position.y = -25.0
		actor.get_node("ContactShadow").scale = Vector2(0.94, 0.60)
	var in_grove := winter_stage == Winter.GROVE
	follower.position = player.position + (Vector2(-24, 15) if in_grove else Vector2(-25, 9))
	follower.follow_from_here()
	if not in_grove:
		_pose(player, 0)
		_pose(follower, 0)
	points.clear()
	winter_objective.show()
	match winter_stage:
		Winter.ASSEMBLY:
			winter_objective.text = "去广场和村民汇合"
			for villager in space.get_node("Procession").walkers:
				points.append(villager)
		Winter.PROCESSION:
			winter_objective.text = "沿街走向北村口"
			space.get_node("Procession").depart()
		Winter.GROVE:
			if grove_rescued:
				space.get_node("Blessing").restore(self)
				points.append(space.get_node("Points/Shen"))
				winter_objective.hide()
			else:
				winter_objective.text = "沿林间小路走到神树下"
				space.get_node("Procession").depart()


func _introduce_home() -> void:
	switching = true
	player.set_walking_enabled(false)
	prompt.hide()
	mask.color.a = 1.0
	card.modulate.a = 0.0
	card.show()
	var fade := create_tween()
	fade.tween_property(mask, "color:a", 0.0, 1.05)
	fade.parallel().tween_property(card, "modulate:a", 1.0, 0.52).set_delay(0.53)
	fade.tween_interval(1.45)
	fade.tween_property(card, "modulate:a", 0.0, 0.43)
	await fade.finished
	card.hide()
	await _sister_gets_ready()
	switching = false


func _sister_gets_ready() -> void:
	var sprite: Sprite2D = follower.get_node("Sprite")
	sprite.texture = SISTER_MORNING
	follower.show()
	sprite.modulate.a = 0.0
	var getting_up := create_tween()
	getting_up.tween_property(space.get_node("SisterSleeping"), "modulate:a", 0.0, 0.23)
	getting_up.parallel().tween_property(sprite, "modulate:a", 1.0, 0.26).set_delay(0.08)
	getting_up.tween_callback(space.get_node("SisterSleeping").hide)
	await getting_up.finished

	var wardrobe := Vector2(369, 159)
	var bedside := Vector2(155, 162)
	var open_cabinet: Sprite2D = space.get_node("WardrobeOpen")
	stage_movement = create_tween()
	_walk_to(stage_movement, follower.position, wardrobe, 1.10)
	stage_movement.tween_callback(func():
		_pose(follower, 6)
		open_cabinet.show())
	stage_movement.tween_interval(0.34)
	stage_movement.tween_callback(func(): sprite.texture = SISTER_COAT)
	stage_movement.tween_interval(0.28)
	stage_movement.tween_callback(open_cabinet.hide)
	var beside_cupboard := Vector2(415, 164)
	_walk_to(stage_movement, wardrobe, beside_cupboard, 0.58)
	stage_movement.tween_callback(func(): _pose(follower, 4))
	await stage_movement.finished

	var basket_at: Vector2 = space.get_node("HomeProps/Basket").global_position
	await _take_prop(sister_reach, _actor_hand(follower, GRIPS.SISTER, 0), basket_at - BASKET_HANDLE,
		func(): carrying_basket = true)
	stage_movement = create_tween()
	var stride := _walk_to(stage_movement, beside_cupboard, Vector2(264, 158), 1.86)
	_walk_to(stage_movement, Vector2(264, 158), bedside, 1.34, stride)
	stage_movement.tween_callback(func(): _face(follower, player.position))
	await stage_movement.finished


func _begin_conversation() -> void:
	line_index = 0
	player.set_walking_enabled(false)
	_face(player, follower.position)
	_face(follower, player.position)
	_show_story_line()


func _show_story_line() -> void:
	var line: Dictionary = OPENING_LINES[line_index]
	var next_label := "出发  ›" if line_index == OPENING_LINES.size() - 1 else "继续  ›"
	_show_dialogue(line.speaker, line.text, next_label)


func _show_dialogue(who: String, line: String, next_label: String) -> void:
	hint.hide()
	departure_choices.hide()
	dialogue_portrait.texture = PORTRAITS.get(who)
	dialogue_portrait.visible = dialogue_portrait.texture != null
	dialogue_text.position.x = 115.0 if dialogue_portrait.visible else 22.0
	dialogue_text.get_node("Speaker").text = who
	var words: Label = dialogue_text.get_node("Words")
	var next: Label = dialogue_text.get_node("Next")
	words.text = line
	next.text = next_label
	next.visible = not next_label.is_empty()
	var line_count := words.get_line_count()
	var line_spacing := words.get_theme_constant("line_spacing")
	words.size.y = line_count * words.get_line_height() + maxi(0, line_count - 1) * line_spacing + 2
	next.position.y = words.position.y + words.size.y + 8
	dialogue.size.y = maxf(111, dialogue_text.position.y + next.position.y + next.size.y + 7)
	dialogue_portrait.position.y = dialogue.size.y - dialogue_portrait.size.y - 5
	_position_dialogue()
	dialogue.show()
	dialogue.grab_focus()


func _position_dialogue() -> void:
	dialogue.position = Vector2(48.0, get_viewport_rect().size.y - dialogue.size.y - 9.0).round()


func _advance_dialogue() -> void:
	if not dialogue.visible:
		return
	if departure_choices.visible:
		return
	if ritual_prompt:
		_play_grove_blessing()
		return
	if forgotten_line >= 0:
		forgotten_line += 1
		if forgotten_line < FORGOTTEN_LAMPS.size():
			_show_forgotten_line()
		else:
			forgotten_line = -1
			dialogue.hide()
			_unlock()
		return
	if line_index < 0:
		dialogue.hide()
		_unlock()
	elif line_index == OPENING_LINES.size() - 1:
		dialogue.hide()
		line_index = -1
		_wrap_scarf()
	else:
		line_index += 1
		if line_index == 1:
			_wake_brother()
		_show_story_line()


func _show_forgotten_line() -> void:
	var line: Array = FORGOTTEN_LAMPS[forgotten_line]
	_show_dialogue(line[0], line[1], "去拿灯笼  ›" if forgotten_line == FORGOTTEN_LAMPS.size() - 1 else "继续  ›")


func _defer_departure() -> void:
	departure_choices.hide()
	dialogue.hide()
	_unlock()


func _depart_with_villagers() -> void:
	if not departure_choices.is_visible_in_tree() or winter_stage != Winter.ASSEMBLY:
		return
	_defer_departure()
	winter_stage = Winter.PROCESSION
	points.clear()
	winter_objective.text = "沿街走向北村口"
	space.get_node("Procession").depart()
	_save_opening()


func _wake_brother() -> void:
	var tucked_in: Sprite2D = space.get_node("BrotherSleeping")
	var bedside: Vector2 = player.position
	player.position -= Vector2(7, 0)
	player.show()
	player.modulate.a = 0.0
	stage_movement = create_tween().set_trans(Tween.TRANS_SINE)
	stage_movement.tween_property(tucked_in, "modulate:a", 0.0, 0.24)
	stage_movement.parallel().tween_property(player, "modulate:a", 1.0, 0.24).set_delay(0.08)
	stage_movement.parallel().tween_property(player, "position", bedside, 0.34)
	stage_movement.tween_callback(tucked_in.hide)


func _wrap_scarf() -> void:
	switching = true
	player.set_walking_enabled(false)
	if stage_movement and stage_movement.is_running():
		await stage_movement.finished
	_face(follower, player.position)
	_face(player, follower.position)
	var brother_hand := _actor_hand(player, GRIPS.BROTHER, 1)
	var neck := follower.position + Vector2(-6, SCARF_HEIGHT)
	wrapping.show()
	stage_movement = create_tween().set_trans(Tween.TRANS_SINE)
	_reach(stage_movement, brother_reach, brother_hand, neck, 0.0, 1.0, 0.30)
	stage_movement.tween_interval(0.13)
	stage_movement.tween_callback(func():
		wrapping.hide()
		dressed = true)
	_reach(stage_movement, brother_reach, brother_hand, neck, 1.0, 0.0, 0.24)
	await stage_movement.finished
	follower.follow_from_here()
	opening_seen = true
	switching = false
	_save_opening()
	_unlock()


func _pick_up_lanterns() -> void:
	switching = true
	player.set_walking_enabled(false)
	var position_at_lamps := Vector2(139, 285)
	var walk := create_tween()
	var previous: Vector2 = player.position
	var heading := posmod(roundi(previous.direction_to(position_at_lamps).angle() * 8.0 / TAU), 8)
	walk.tween_method(func(amount: float):
		player.position = previous.lerp(position_at_lamps, amount)
		_pose(player, heading, int(amount * 7.0)), 0.0, 1.0, maxf(0.16, previous.distance_to(position_at_lamps) / 80.0))
	await walk.finished
	_pose(player, 4)
	var first: Vector2 = space.get_node("HomeProps/Lantern").global_position
	var second: Vector2 = space.get_node("HomeProps/SecondLamp").global_position
	await _take_prop(brother_reach, _actor_hand(player, GRIPS.BROTHER, 1), first, func(): first_lamp_collected = true)
	await _take_prop(brother_other_reach, _actor_hand(player, GRIPS.BROTHER, 0), second, func(): lamps_collected = true)
	points.erase(space.get_node("Points/PickUpLanterns"))
	winter_objective.text = "回到门口"
	switching = false
	_save_opening()
	_unlock()


func _take_prop(arm: Node2D, hand: Vector2, target: Vector2, take_item: Callable) -> void:
	stage_movement = create_tween().set_trans(Tween.TRANS_SINE)
	_reach(stage_movement, arm, hand, target, 0.0, 1.0, 0.24)
	stage_movement.tween_interval(0.07)
	stage_movement.tween_callback(take_item)
	_reach(stage_movement, arm, hand, target, 1.0, 0.0, 0.28)
	await stage_movement.finished


func _reach(tween: Tween, arm: Node2D, hand: Vector2, target: Vector2, start: float, finish: float, duration: float) -> void:
	tween.tween_method(func(amount: float): arm.place_grip(hand, target, amount), start, finish, duration)


func _actor_hand(actor: Node2D, grips: Array, side: int) -> Vector2:
	return _hand(actor.get_node("Sprite"), grips, side)


func _walk_to(tween: Tween, start: Vector2, destination: Vector2, duration: float, stride := 0.0) -> float:
	var direction := posmod(roundi(start.direction_to(destination).angle() * 8.0 / TAU), 8)
	var distance := start.distance_to(destination)
	var cycle: float = follower.walk_cycle_distance
	var poses: int = follower.get_node("Sprite").hframes - 1
	tween.tween_method(func(progress: float):
		follower.position = start.lerp(destination, progress)
		var phase := fposmod(stride + distance * progress, cycle)
		_pose(follower, direction, int(phase * poses / cycle)), 0.0, 1.0, maxf(duration, distance / 82.0))
	return fposmod(stride + distance, cycle)


func _face(actor: CharacterBody2D, target: Vector2) -> void:
	_pose(actor, posmod(roundi(actor.position.direction_to(target).angle() * 8.0 / TAU), 8))


func _pose(actor: CharacterBody2D, facing: int, column := -1) -> void:
	actor.set("facing", facing)
	var sprite: Sprite2D = actor.get_node("Sprite")
	sprite.frame_coords = Vector2i(sprite.hframes - 1 if column < 0 else column, facing)


func _process(delta: float) -> void:
	if dialogue.visible:
		_position_dialogue()
	if current == &"outside" and not switching:
		var procession := space.get_node("Procession")
		procession.advance(delta)
		if winter_stage == Winter.PROCESSION and procession.arrived and points.is_empty():
			points.append(space.get_node("Points/Gate"))
			winter_objective.text = "去北村口与村民会合"
		elif winter_stage == Winter.GROVE and not grove_rescued and procession.arrived and points.is_empty():
			points.append(space.get_node("Points/AncientTree"))
			winter_objective.text = "到神树前参加祈福"
	_update_hint()
	_update_props(delta)
	if current == &"home" and space:
		hearth_time += delta
		space.get_node("Firelight").energy = 0.39 + 0.022 * sin(hearth_time * 5.6)
	var walker: CharacterBody2D = follower if stage_movement and stage_movement.is_running() else player
	if (player.is_physics_processing() or walker == follower) and DisplayServer.get_name() != "headless":
		var distance := last_step_at.distance_to(walker.position)
		step_distance += distance if distance < 9.0 else 0.0
		var footfall: float = walker.walk_cycle_distance * 0.5
		if step_distance >= footfall:
			step_distance -= footfall
			footsteps.pitch_scale = randf_range(0.88, 1.1)
			footsteps.volume_db = -25.0 if current == &"outside" else -22.0
			footsteps.play()
	last_step_at = walker.position


func _update_props(delta := 0.0) -> void:
	basket.visible = carrying_basket
	var blessing := space.get_node_or_null("Blessing")
	var lamps_in_hand: bool = blessing == null or not blessing.lamps_placed
	lamp.visible = first_lamp_collected and lamps_in_hand
	second_lamp.visible = lamps_collected and lamps_in_hand
	scarf.visible = dressed
	var home_props := space.get_node_or_null("HomeProps") as Node2D
	if home_props:
		home_props.get_node("Basket").visible = not basket.visible
		home_props.get_node("Lantern").visible = not lamp.visible
		home_props.get_node("SecondLamp").visible = not second_lamp.visible
	var brother_sprite := player.get_node("Sprite") as Sprite2D
	var sister_sprite := follower.get_node("Sprite") as Sprite2D
	var brother_facing := brother_sprite.frame_coords.y
	var sister_facing := sister_sprite.frame_coords.y
	var sister_left := sister_facing in [3, 4, 5]
	var sister_near := _hand(sister_sprite, GRIPS.SISTER, 0)
	var brother_hand := _hand(brother_sprite, GRIPS.BROTHER, 1)
	var brother_other := _hand(brother_sprite, GRIPS.BROTHER, 0)
	lamp.global_position = brother_reach.held_at(brother_hand)
	second_lamp.global_position = brother_other_reach.held_at(brother_other)
	lamp.z_index = -1 if brother_facing in [5, 6, 7] else 1
	second_lamp.z_index = -1 if brother_facing in [0, 1, 3, 4, 5, 7] else 1
	var brother_step := brother_sprite.frame_coords.x
	var walk_frames := brother_sprite.hframes - 1
	var swing := 0.0 if brother_step == walk_frames else sin(TAU * brother_step / walk_frames) * 0.075
	lamp.rotation = lerp_angle(lamp.rotation, swing, minf(1.0, delta * 14.0))
	second_lamp.rotation = lerp_angle(second_lamp.rotation, -swing * 0.65, minf(1.0, delta * 14.0))
	basket.global_position = sister_reach.held_at(sister_near) + BASKET_HANDLE
	basket.z_index = -1 if sister_facing in [5, 6, 7] else 1
	var stride := sister_sprite.frame_coords.x
	if wrapping.visible:
		wrapping.global_position = brother_reach.held_at(brother_hand) + Vector2(0, 3)
		wrapping.rotation_degrees = 60.0
	scarf.position = Vector2(-2.0 if sister_left else 2.0, (SCARF_HEIGHT * 2.0 + GRIPS.BOB[stride]) * sister_sprite.scale.y)
	scarf.flip_h = sister_left
	scarf.z_index = -1 if sister_facing in [5, 6, 7] else 0


func _hand(sprite: Sprite2D, grips: Array, side: int) -> Vector2:
	var point: Vector2 = grips[sprite.frame_coords.y][side]
	point.y += GRIPS.BOB[sprite.frame_coords.x]
	return sprite.to_global(point)


func _can_talk() -> bool:
	if switching or opening_seen or not follower.visible or player.position.distance_to(follower.position) > TALK_DISTANCE:
		return false
	var trace := PhysicsRayQueryParameters2D.create(player.position - Vector2(0, 3),
		follower.position - Vector2(0, 3), 1, [player.get_rid(), follower.get_rid()])
	return get_world_2d().direct_space_state.intersect_ray(trace).is_empty()


func _update_hint() -> void:
	if switching or dialogue.visible:
		hint.hide()
		return
	var point := _closest()
	var near_sister := _can_talk()
	var anchor: Vector2
	if near_sister:
		hint_target = &"talk"
		hint.text = "说话"
		anchor = follower.get_global_transform_with_canvas().origin + Vector2(25, -6)
	elif point and (point.interaction_id != &"leave" or opening_seen):
		hint_target = point.interaction_id
		hint.text = "出门" if hint_target == &"leave" and door_unlatched else point.caption
		anchor = point.get_global_transform_with_canvas().origin - Vector2(0, 19) if hint_target == &"leave" else point.visual.get_global_transform_with_canvas().origin - Vector2(0, 5)
	else:
		hint.hide()
		return
	hint.reset_size()
	var alignment := Vector2(0, hint.size.y * 0.5) if near_sister else Vector2(hint.size.x * 0.5, hint.size.y)
	hint.position = (anchor - alignment).round()
	hint.show()


func _unhandled_input(event: InputEvent) -> void:
	if switching or dialogue.visible or not event is InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT or not event.pressed:
		return
	if _can_talk() and Rect2(-21, -64, 42, 65).has_point(follower.get_global_transform_with_canvas().affine_inverse() * event.position):
		_begin_conversation()
		get_viewport().set_input_as_handled()
	elif winter_stage == Winter.ASSEMBLY:
		for villager in points:
			var local_click: Vector2 = villager.get_global_transform_with_canvas().affine_inverse() * event.position
			if Rect2(-18, -50, 36, 51).has_point(local_click) and _villager_in_reach(villager):
				_use(villager.interaction_id)
				get_viewport().set_input_as_handled()
				return


func _unhandled_key_input(event: InputEvent) -> void:
	if switching or not event is InputEventKey or not event.pressed or event.echo:
		return
	if departure_choices.is_visible_in_tree():
		if event.physical_keycode == KEY_E:
			_depart_with_villagers()
		elif event.physical_keycode == KEY_ESCAPE:
			_defer_departure()
		else:
			return
		get_viewport().set_input_as_handled()
		return
	if event.physical_keycode == KEY_E or event.physical_keycode == KEY_SPACE:
		if dialogue.visible:
			_advance_dialogue()
		elif hint.visible and not hint.disabled:
			_use(hint_target)
		get_viewport().set_input_as_handled()
	elif event.physical_keycode == KEY_ESCAPE and dialogue.visible and line_index < 0 and forgotten_line < 0 and not ritual_prompt:
		_advance_dialogue()
		get_viewport().set_input_as_handled()


func _use(id: StringName) -> void:
	if switching or dialogue.visible:
		return
	if current == &"outside":
		_use_winter_point(id)
		return
	if id == &"talk" and _can_talk():
		_begin_conversation()
	elif id == &"leave" and opening_seen:
		if not lamps_collected:
			_remember_lanterns()
			return
		if door_unlatched:
			_leave_home()
			return
		door_unlatched = true
		follower.follow_from_here()
		hint.hide()
		if DisplayServer.get_name() != "headless":
			door.play()
		create_tween().tween_property(space.get_node("DoorLight"), "energy", 0.65, 0.44)
		_save_opening()
	elif id == &"pick_up_lanterns" and lamps_requested and not lamps_collected:
		_pick_up_lanterns()
	elif HOME_DETAILS.has(id):
		var detail: Array = HOME_DETAILS[id]
		var point := _closest()
		if point and point.interaction_id == id:
			player.set_walking_enabled(false)
			_show_dialogue(detail[0], detail[1], "收起  ›")


func _remember_lanterns() -> void:
	player.set_walking_enabled(false)
	if lamps_requested:
		_show_dialogue("妹妹", "灯笼在你床脚边，记得两盏。", "好  ›")
		return
	lamps_requested = true
	follower.set_physics_process(false)
	_face(follower, player.position)
	points.append(space.get_node("Points/PickUpLanterns"))
	winter_objective.text = "去床脚边拿灯笼"
	winter_objective.show()
	forgotten_line = 0
	_show_forgotten_line()


func _leave_home() -> void:
	winter_stage = Winter.ASSEMBLY
	await _travel(&"outside", &"home")
	_save_opening()


func _villager_in_reach(point: Node2D) -> bool:
	return player.position.distance_to(point.position) < point.reach and _has_clear_path_to(point)


func _use_winter_point(id: StringName) -> void:
	if winter_stage == Winter.ASSEMBLY and VILLAGER_LINES.has(id):
		for villager in points:
			if villager.interaction_id != id or not _villager_in_reach(villager):
				continue
			player.set_walking_enabled(false)
			_face(player, villager.position)
			villager.face(villager.position.direction_to(player.position))
			var line: Array = VILLAGER_LINES[id]
			_show_dialogue(line[0], line[1], "" if id == &"mayor" else "聊完  ›")
			departure_choices.visible = id == &"mayor"
			return
	elif id == &"winter_gate" and winter_stage == Winter.PROCESSION and space.get_node("Procession").arrived:
		winter_stage = Winter.GROVE
		await _travel(&"outside", &"home")
		_save_opening()
	elif id == &"sacred_tree" and winter_stage == Winter.GROVE and not grove_rescued:
		player.set_walking_enabled(false)
		ritual_prompt = true
		_show_dialogue("村长", "把灯挂好，系上祈福布带。来，给咱们归岚村祈个平安。", "祈福  ›")
	elif id == &"speak_with_shen" and grove_rescued:
		player.set_walking_enabled(false)
		_show_dialogue("沈曜", "我叫沈曜。是顺着结界异动，一路追着这群魔物过来的。", "收起  ›")


func _play_grove_blessing() -> void:
	ritual_prompt = false
	switching = true
	dialogue.hide()
	winter_objective.hide()
	follower.set_physics_process(false)
	points.clear()
	await space.get_node("Blessing").play(self)
	grove_rescued = true
	switching = false
	follower.follow_from_here()
	points.append(space.get_node("Points/Shen"))
	_save_opening()
	_show_dialogue("村民", "得救了……那位大人是什么人？这么凶的怪物，一照面就被打退了？", "继续  ›")


func _save_opening() -> void:
	var checkpoint := ConfigFile.new()
	checkpoint.set_value("chapter", "ready_to_leave", opening_seen)
	checkpoint.set_value("chapter", "door_unlatched", door_unlatched)
	checkpoint.set_value("chapter", "winter_stage", winter_stage)
	checkpoint.set_value("chapter", "lamps_collected", lamps_collected)
	checkpoint.set_value("chapter", "grove_rescued", grove_rescued)
	var temporary := "%s.%d.tmp" % [save_path, OS.get_process_id()]
	if checkpoint.save(temporary) != OK or DirAccess.rename_absolute(temporary, save_path) != OK:
		DirAccess.remove_absolute(temporary)
		field.notify("未能保存第一章进度")
