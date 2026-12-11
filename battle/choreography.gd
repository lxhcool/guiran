extends Node

signal impact(to_player: bool, hit_index: int, at: Vector2)

const Effect = preload("res://battle/impact_fx.gd")
const SWING = preload("res://art/battle/sword_swing.wav")
const STEEL = preload("res://art/battle/steel_contact.wav")
const CHARGE = preload("res://art/battle/reversal_charge.wav")
const REVERSE = preload("res://art/battle/reversal_contact.wav")
const SCUTTLE = preload("res://art/battle/mossback_rush.wav")
const BODY_HIT = preload("res://art/battle/armor_contact.wav")
const VICTORY = preload("res://art/battle/victory.wav")
const DEFEAT = preload("res://art/battle/defeat.wav")

const HERO_HOME := Vector2(158, 246)
const FOE_HOME := Vector2(450, 234)
const HERO_MELEE := Vector2(350, 243)
const FOE_MELEE := Vector2(218, 244)
const ADVANCE: Array[int] = [18, 19, 20, 2]
const RETREAT: Array[int] = [21, 22, 23, 22, 21]

@onready var hero: Sprite2D = $"../PlayerActor"
@onready var foe: Sprite2D = $"../EnemyActor"
@onready var hero_shadow: Polygon2D = $"../PlayerShadow"
@onready var foe_shadow: Polygon2D = $"../EnemyShadow"
@onready var effects: Node2D = $"../ImpactFX"
@onready var sound: AudioStreamPlayer = $Sound
@onready var sound_layer: AudioStreamPlayer = $SoundLayer

var recoil: Tween
var foe_home := FOE_HOME
var melee := HERO_MELEE


func aim(actor: Sprite2D, shadow: Polygon2D) -> void:
	foe = actor
	foe_shadow = shadow
	foe_home = actor.position
	melee = foe_home + Vector2(-100, 6)


func empowered_attack(number_of_hits: int) -> void:
	hero.frame = 1
	await _pause(0.09)
	_spawn(Effect.Kind.DUST, HERO_HOME, Color("d8b987"))
	await _move(hero, melee - Vector2(18, 0), 0.36, Tween.EASE_IN_OUT, ADVANCE)
	for index in number_of_hits:
		hero.frame = 8 if index % 2 == 1 else 2
		_play(SWING)
		await _move(hero, melee + Vector2(index * 3, 0), 0.072, Tween.EASE_OUT)
		hero.frame = 9 if index % 2 == 1 else 3
		var style := Effect.Kind.REVERSE if index % 2 == 1 else Effect.Kind.STEEL
		_contact(false, index, style, Color("e1c789"), STEEL, 12.0)
		await _pause(0.114)
	hero.frame = 4
	await _pause(0.09)
	await _return_hero(5)


func rally(kind: String) -> void:
	hero.frame = 12
	var defensive := kind in ["defend", "ward"]
	var style := Effect.Kind.BARRIER if defensive else Effect.Kind.RESTORE
	var tint := Color("f1cd84") if defensive else Color("a7e3c2")
	_spawn(style, HERO_HOME - Vector2(0, 32), tint, 0.52)
	_play(CHARGE)
	await _pause(0.48)
	hero.frame = 0


func touch_all(at: Vector2, water: bool) -> void:
	_spawn(Effect.Kind.CURRENT if water else Effect.Kind.STEEL,
		at + Vector2(-22, -49), Color("90d6bd") if water else Color("b2dae4"))


func collapse(actor: Sprite2D) -> void:
	actor.frame = 9
	await _pause(0.075)
	actor.frame = 10
	await _pause(0.085)
	actor.frame = 11
	var fade := create_tween()
	fade.tween_property(actor, "modulate:a", 0.0, 0.24)
	await fade.finished


func sword_attack() -> void:
	hero.frame = 1
	await _pause(0.105)
	_spawn(Effect.Kind.DUST, HERO_HOME, Color("d8b987"))
	await _move(hero, melee - Vector2(19, 0), 0.36, Tween.EASE_IN_OUT, ADVANCE)
	_play(SWING)
	await _move(hero, melee, 0.061, Tween.EASE_OUT)
	hero.frame = 3
	_contact(false, 0, Effect.Kind.STEEL, Color("b2dae4"), STEEL, 12.0)
	await _pause(0.087)
	hero.frame = 4
	await _move(hero, melee + Vector2(8, 1), 0.088, Tween.EASE_OUT)
	await _return_hero(5)


func reversal(second_hit_lands: bool) -> void:
	hero.frame = 1
	await _pause(0.065)
	_spawn(Effect.Kind.DUST, HERO_HOME, Color("c6ded7"))
	await _move(hero, melee - Vector2(37, 0), 0.31, Tween.EASE_IN_OUT, ADVANCE)
	hero.frame = 6
	_play(CHARGE)
	_spawn(Effect.Kind.CHARGE, hero.position - Vector2(2, 42), Color("93e1e6"), 0.26)
	await _pause(0.19)
	await _move(hero, melee - Vector2(10, 0), 0.080, Tween.EASE_OUT)
	hero.frame = 7
	_contact(false, 0, Effect.Kind.RISING, Color("85e9f0"), REVERSE, 8.0)
	await _pause(0.078)
	hero.frame = 8
	await _move(hero, melee + Vector2(6, -4), 0.118, Tween.EASE_IN_OUT)
	hero.frame = 9
	if second_hit_lands:
		_contact(false, 1, Effect.Kind.REVERSE, Color("e9bd75"), STEEL, 21.0)
	else:
		_spawn(Effect.Kind.REVERSE, foe.position + Vector2(-49, -57), Color("e9bd75"))
	await _pause(0.105)
	hero.frame = 10
	await _move(hero, melee + Vector2(12, 1), 0.09, Tween.EASE_OUT)
	await _return_hero(11)

func river_cut() -> void:
	hero.frame = 1
	await _pause(0.065)
	await _move(hero, melee - Vector2(47, 0), 0.28, Tween.EASE_IN_OUT, ADVANCE)
	hero.frame = 6
	_play(CHARGE)
	_spawn(Effect.Kind.CHARGE, hero.position + Vector2(14, -25), Color("83d9c2"), 0.33)
	await _pause(0.24)
	hero.frame = 7
	await _move(hero, melee - Vector2(17, 0), 0.11, Tween.EASE_OUT)
	hero.frame = 9
	_contact(false, 0, Effect.Kind.CURRENT, Color("85dacc"), REVERSE, 24.0)
	await _pause(0.11)
	hero.frame = 10
	await _move(hero, melee - Vector2(9, -1), 0.10, Tween.EASE_OUT)
	await _return_hero(11)


func cast_rope() -> void:
	hero.frame = 6
	await _move(hero, HERO_HOME - Vector2(8, 0), 0.15, Tween.EASE_OUT)
	hero.frame = 7
	_play(SWING)
	var origin := hero.position + Vector2(27, -46)
	var tether = _spawn(Effect.Kind.ROPE, origin, Color("caa36a"), 0.61)
	tether.line_end = foe_home + Vector2(-15, -40) - origin
	await _pause(0.22)
	hero.frame = 4
	_contact(false, 0, Effect.Kind.RAM, Color("abdfcb"), BODY_HIT, -15.0)
	await _pause(0.14)
	await _move(hero, HERO_HOME, 0.22, Tween.EASE_OUT, [10, 11, 0])
	hero.frame = 0


func break_shield(at: Vector2) -> void:
	_spawn(Effect.Kind.SPLINTER, at - Vector2(0, 49), Color("b4f1e0"), 0.43)


func committed_cut(heavy: bool) -> void:
	hero.frame = 1
	await _move(hero, melee - Vector2(29, 0), 0.28, Tween.EASE_IN_OUT, ADVANCE)
	hero.frame = 6
	var tint := Color("f7b66e") if heavy else Color("a0c3a7")
	_spawn(Effect.Kind.CHARGE, hero.position + Vector2(14, -34), tint, 0.29)
	_play(CHARGE)
	await _pause(0.27 if heavy else 0.14)
	await _move(hero, melee + Vector2(11, 0), 0.085, Tween.EASE_IN)
	hero.frame = 3 if heavy else 7
	_contact(false, 0, Effect.Kind.REVERSE if heavy else Effect.Kind.RISING, tint, REVERSE, 26.0 if heavy else 8.0)
	await _pause(0.15)
	await _return_hero(10)


func sweep(flood: bool) -> void:
	var landing := Vector2(284, HERO_HOME.y)
	hero.frame = 1
	await _move(hero, landing, 0.27, Tween.EASE_IN_OUT, ADVANCE)
	hero.frame = 6
	var tint := Color("93ddd0") if flood else Color("efd49d")
	_spawn(Effect.Kind.CHARGE, landing + Vector2(7, -33), tint, 0.32)
	_play(CHARGE)
	await _pause(0.25)
	hero.frame = 9
	_spawn(Effect.Kind.SWEEP, landing + Vector2(15, -45), tint, 0.42)
	_play(REVERSE)
	await _pause(0.14)
	var contact := foe_home - Vector2(19, 52)
	_spawn(Effect.Kind.CURRENT if flood else Effect.Kind.STEEL, contact, tint)
	impact.emit(false, 0, contact)
	await _pause(0.19)
	await _return_hero(10)


func skater_leap() -> void:
	foe.frame = 1
	_spawn(Effect.Kind.CURRENT, foe_home + Vector2(16, -6), Color("92ccc5"), 0.24)
	await _pause(0.16)
	foe.frame = 2
	_play(SCUTTLE)
	var apex := foe_home.lerp(FOE_MELEE, 0.54) - Vector2(0, 66)
	await _move(foe, apex, 0.155, Tween.EASE_OUT)
	await _move(foe, FOE_MELEE - Vector2(3, 0), 0.19, Tween.EASE_IN)
	foe.frame = 3
	_contact(true, 0, Effect.Kind.CURRENT, Color("a0dacc"), BODY_HIT, 11.0)
	await _pause(0.15)
	foe.frame = 2
	await _move(foe, apex + Vector2(12, 17), 0.18, Tween.EASE_OUT)
	await _move(foe, foe_home, 0.23, Tween.EASE_IN)
	foe.frame = 0


func sluice_slam() -> void:
	foe.frame = 1
	_spawn(Effect.Kind.SLAM_WARNING, HERO_HOME, Color("ff9b6c"), 0.63)
	_spawn(Effect.Kind.CHARGE, foe_home - Vector2(32, 52), Color("e8a75b"), 0.35)
	_play(SCUTTLE)
	await _move(foe, foe_home + Vector2(13, 0), 0.20, Tween.EASE_OUT)
	await _pause(0.18)
	foe.frame = 2
	await _move(foe, FOE_MELEE + Vector2(16, -1), 0.22, Tween.EASE_IN)
	foe.frame = 3
	_contact(true, 0, Effect.Kind.RAM, Color("f8a965"), BODY_HIT, 26.0)
	_spawn(Effect.Kind.DUST, FOE_MELEE - Vector2(17, 1), Color("e0bf86"), 0.42)
	await _pause(0.15)
	await _move(foe, foe_home, 0.40, Tween.EASE_IN_OUT, [4, 5, 1, 0])
	foe.frame = 0


func mossback_ram() -> void:
	foe.frame = 1
	_play(SCUTTLE)
	await _move(foe, foe_home + Vector2(13, 0), 0.17, Tween.EASE_OUT)
	await _pause(0.055)
	foe.frame = 2
	_spawn(Effect.Kind.DUST, foe_home + Vector2(25, 0), Color("d5bc89"))
	await _move(foe, FOE_MELEE, 0.24, Tween.EASE_IN)
	foe.frame = 3
	_contact(true, 0, Effect.Kind.RAM, Color("efb369"), BODY_HIT, 17.0)
	await _pause(0.08)
	foe.frame = 4
	_spawn(Effect.Kind.DUST, FOE_MELEE, Color("ceac78"))
	await _move(foe, FOE_MELEE + Vector2(10, 0), 0.09, Tween.EASE_OUT)
	await _move(foe, foe_home, 0.35, Tween.EASE_IN_OUT, [5, 1, 5, 0])
	foe.frame = 0


func end_battle(won: bool) -> void:
	if won:
		_play(VICTORY)
	else:
		hero.frame = 15
		await _pause(0.11)
		hero.frame = 16
		await _pause(0.12)
		hero.frame = 17
		_play(DEFEAT)
	await _pause(0.33)


func _contact(to_player: bool, index: int, style: Effect.Kind, hue: Color, audio: AudioStream,
		push: float) -> void:
	var target := hero if to_player else foe
	var home := HERO_HOME if to_player else foe_home
	var at := target.position + (Vector2(14, -49) if to_player else Vector2(-41, -57))
	if recoil and recoil.is_valid():
		recoil.kill()
	target.frame = 13 if to_player else 7
	_spawn(style, at, hue)
	_play(audio)
	impact.emit(to_player, index, at)

	# Recoil runs under the attacker's follow-through instead of pausing the action.
	var offset := Vector2(-push if to_player else push, 0)
	recoil = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	recoil.tween_interval(0.037)
	_track_position(recoil, target, home + offset, 0.10)
	recoil.tween_callback(target.set_frame.bind(14 if to_player else 8))
	_track_position(recoil, target, home, 0.17)
	recoil.tween_callback(target.set_frame.bind(0))


func _return_hero(frame: int) -> void:
	hero.frame = frame
	await _pause(0.071)
	await _move(hero, HERO_HOME, 0.41, Tween.EASE_IN_OUT, RETREAT)
	hero.frame = 0


func _move(actor: Sprite2D, destination: Vector2, time: float, ease: Tween.EaseType,
		frames: Array[int] = []) -> void:
	var tween := create_tween().set_parallel()
	tween.set_trans(Tween.TRANS_SINE).set_ease(ease)
	_track_position(tween, actor, destination, time)
	for i in frames.size():
		tween.tween_callback(actor.set_frame.bind(frames[i])).set_delay(time * i / frames.size())
	await tween.finished


func _track_position(tween: Tween, actor: Sprite2D, destination: Vector2, time: float) -> void:
	var shadow := hero_shadow if actor == hero else foe_shadow
	tween.tween_property(actor, "position", destination, time)
	tween.parallel().tween_property(shadow, "position", destination + Vector2(0, 1), time)


func _spawn(kind: Effect.Kind, at: Vector2, hue: Color, lifetime := 0.34) -> Effect:
	var effect = Effect.new()
	effect.kind = kind
	effect.lifetime = lifetime
	effect.color = hue
	effect.position = at.round()
	effects.add_child(effect)
	return effect


func _play(stream: AudioStream) -> void:
	var channel := sound_layer if sound.playing else sound
	channel.stream = stream
	channel.play()


func _pause(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
