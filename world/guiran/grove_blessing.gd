extends Node2D

const SNAP = preload("res://art/guiran/winter/branch_snap.wav")
const RUSH = preload("res://art/battle/mossback_rush.wav")
const ARROW = preload("res://art/guiran/winter/light_arrow.wav")
const IMPACT = preload("res://art/guiran/winter/light_impact.wav")
const WALK_LEFT := [1, 2, 1, 0]
const BEAST_RUN := [1, 2, 3, 2]
const SHEN_WAITING := Vector2(530, 469)
const VILLAGER_NAMES := ["Mayor", "Smith", "Ayu", "Mei"]
const PRAYER_SPOTS := [
	Vector2(413, 431), Vector2(314, 457), Vector2(520, 452), Vector2(572, 473),
]
const REFUGE := [
	Vector2(487, 524), Vector2(382, 567), Vector2(553, 559), Vector2(494, 586),
]

@onready var shen: Sprite2D = $Shen/Visual
@onready var guard: Node2D = $Guard
@onready var leader: Sprite2D = $Leader/Visual
@onready var second: Sprite2D = $Second/Visual
@onready var third: Sprite2D = $Third/Visual
@onready var offerings: Node2D = $Offerings
@onready var arrow: Line2D = $Arrow
@onready var impact: Sprite2D = $Impact
@onready var sound: AudioStreamPlayer2D = $Sound

var lamps_placed := false
var aftermath := false


func play(chapter: Node) -> void:
	var village: Node2D = get_parent().get_node("Procession")
	var snow: ColorRect = get_parent().get_node("Weather/Snowfall/Air")
	var settle := create_tween().set_parallel()
	for i in VILLAGER_NAMES.size():
		_guide_villager(settle, village.get_node(VILLAGER_NAMES[i]), PRAYER_SPOTS[i], 0.80 + i * 0.09)
	_guide_sibling(settle, chapter, chapter.player, Vector2(427, 495), 0.76)
	_guide_sibling(settle, chapter, chapter.follower, Vector2(457, 503), 0.83)
	guard.show()
	await settle.finished
	for i in VILLAGER_NAMES.size():
		var villager := village.get_node(VILLAGER_NAMES[i])
		villager.face(Vector2.UP)
		villager.get_node("Lantern").hide()
		offerings.get_child(i).show()
		await _pause(0.095)

	_face_tree(chapter)
	lamps_placed = true
	offerings.get_child(4).show()
	await _pause(0.16)
	offerings.get_child(5).show()
	$Ribbons.show()
	var bows := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	for actor in [chapter.player, chapter.follower] + village.walkers:
		var sprite := actor.get_node("Sprite") as Sprite2D
		var standing_y := sprite.position.y
		var standing_scale := sprite.scale.y
		bows.tween_method(func(amount: float):
			var bow := sin(PI * amount)
			sprite.position.y = standing_y + 3.0 * bow
			sprite.scale.y = standing_scale * (1.0 - 0.096 * bow), 0.0, 1.0, 0.83)
	await bows.finished
	var hush := create_tween().set_parallel()
	hush.tween_property(snow, "modulate:a", 0.06, 0.88)
	hush.tween_property(chapter.ambience, "volume_db", -42.0, 0.70)
	hush.tween_property(chapter.camera, "offset:y", -51.0, 0.88).set_trans(Tween.TRANS_SINE)
	await hush.finished
	await _pause(0.92)

	_play_sound(SNAP, Vector2(165, 474), -10.0)
	var attention := create_tween()
	attention.tween_property(chapter.camera, "offset:y", 0.0, 0.37).set_trans(Tween.TRANS_SINE)
	await _pause(0.24)
	await _ambush(chapter, village)
	await _rescue(chapter)
	aftermath = true
	create_tween().tween_property(snow, "modulate:a", 0.46, 0.55)


func restore(chapter: Node) -> void:
	var village: Node2D = get_parent().get_node("Procession")
	lamps_placed = true
	aftermath = true
	for item in offerings.get_children():
		item.show()
	$Ribbons.show()
	for i in VILLAGER_NAMES.size():
		var villager := village.get_node(VILLAGER_NAMES[i]) as Node2D
		villager.position = REFUGE[i]
		villager.get_node("Lantern").hide()
		villager.face(Vector2.LEFT)
	guard.position = Vector2(322, 530)
	guard.show()
	shen.get_parent().position = SHEN_WAITING
	shen.frame = 5
	shen.get_parent().show()
	chapter.ambience.volume_db = -28.0
	get_parent().get_node("Weather/Snowfall/Air").modulate.a = 0.46


func _face_tree(chapter: Node) -> void:
	chapter._pose(chapter.player, 6)
	chapter._pose(chapter.follower, 6)


func _ambush(chapter: Node, village: Node2D) -> void:
	_play_sound(RUSH, Vector2(260, 498), -15.0)
	var burst := create_tween().set_parallel()
	_glide(burst, leader, Vector2(325, 490), 0.68, BEAST_RUN)
	_glide(burst, second, Vector2(280, 454), 0.76, BEAST_RUN)
	_glide(burst, third, Vector2(250, 524), 0.89, BEAST_RUN)
	burst.tween_property(guard, "position", Vector2(320, 527), 0.62).set_delay(0.21)
	for i in VILLAGER_NAMES.size():
		_guide_villager(burst, village.get_node(VILLAGER_NAMES[i]), REFUGE[i], 0.65 + i * 0.10, 0.34)
	_guide_sibling(burst, chapter, chapter.follower, Vector2(461, 516), 0.32)
	_guide_sibling(burst, chapter, chapter.player, Vector2(399, 497), 0.31, 0.34)
	await burst.finished
	chapter._pose(chapter.player, 4)
	chapter._pose(chapter.follower, 4)
	for beast in [leader, second, third]:
		beast.frame = 0


func _rescue(chapter: Node) -> void:
	shen.get_parent().show()
	shen.frame = 3
	await _pause(0.17)
	shen.frame = 4
	await _shoot(Vector2(372, 487))
	for beast in [leader, second, third]:
		beast.frame = 4
	var entrance := create_tween()
	_glide(entrance, shen, Vector2(552, 487), 0.57, WALK_LEFT)
	await entrance.finished
	shen.frame = 3
	await _pause(0.27)
	shen.frame = 4
	await _shoot(Vector2(328, 474))
	leader.frame = 5
	var retreat := create_tween().set_parallel()
	second.flip_h = true
	third.flip_h = true
	_glide(retreat, second, Vector2(122, 449), 0.79, BEAST_RUN)
	_glide(retreat, third, Vector2(130, 524), 0.89, BEAST_RUN)
	await retreat.finished
	second.get_parent().hide()
	third.get_parent().hide()
	var calm := create_tween().set_parallel()
	calm.tween_property(leader.get_parent(), "modulate:a", 0.0, 0.84)
	_glide(calm, shen, SHEN_WAITING, 0.58, WALK_LEFT)
	calm.tween_property(chapter.ambience, "volume_db", -28.0, 0.75)
	await calm.finished
	leader.get_parent().hide()
	shen.frame = 5
	chapter._face(chapter.player, SHEN_WAITING)
	chapter._face(chapter.follower, SHEN_WAITING)


func _shoot(target: Vector2) -> void:
	var origin: Vector2 = shen.get_parent().position + Vector2(-26, -30)
	arrow.position = origin
	arrow.rotation = origin.angle_to_point(target)
	arrow.show()
	_play_sound(ARROW, origin, -9.0)
	var flight := create_tween()
	flight.tween_property(arrow, "position", target, 0.22)
	await flight.finished
	arrow.hide()
	_play_sound(IMPACT, target, -9.0)
	impact.position = target
	impact.modulate.a = 0.92
	impact.scale = Vector2(0.20, 0.14)
	impact.show()
	var bloom := create_tween().set_parallel()
	bloom.tween_property(impact, "scale", Vector2(1.0, 0.58), 0.34).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	bloom.tween_property(impact, "modulate:a", 0.0, 0.36)
	await bloom.finished
	impact.hide()


func _guide_villager(tween: Tween, actor: Node2D, target: Vector2, duration: float, delay := 0.0) -> void:
	var start := actor.position
	var distance := start.distance_to(target)
	tween.tween_method(func(amount: float):
		actor.take_step(start.lerp(target, amount), distance * amount, amount < 1.0),
		0.0, 1.0, duration).set_delay(delay)


func _guide_sibling(tween: Tween, chapter: Node, actor: CharacterBody2D, target: Vector2, duration: float, delay := 0.0) -> void:
	var start := actor.position
	var direction := posmod(roundi(start.direction_to(target).angle() * 8.0 / TAU), 8)
	var stride := start.distance_to(target) / 3.6
	tween.tween_method(func(amount: float):
		actor.position = start.lerp(target, amount)
		chapter._pose(actor, direction, posmod(int(stride * amount), 10) if amount < 1.0 else 10),
		0.0, 1.0, duration).set_delay(delay)


func _glide(tween: Tween, sprite: Sprite2D, target: Vector2, duration: float, frames: Array) -> void:
	var body := sprite.get_parent() as Node2D
	var start := body.position
	body.show()
	tween.tween_method(func(amount: float):
		body.position = start.lerp(target, amount)
		sprite.frame = frames[posmod(int(amount * duration * 13.0), frames.size())],
		0.0, 1.0, duration)


func _play_sound(stream: AudioStream, location: Vector2, volume: float) -> void:
	if DisplayServer.get_name() == "headless":
		return
	sound.position = location
	sound.stream = stream
	sound.volume_db = volume
	sound.play()


func _pause(seconds: float) -> void:
	var pause := create_tween()
	pause.tween_interval(seconds)
	await pause.finished
