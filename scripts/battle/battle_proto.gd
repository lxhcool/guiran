extends Control

const ATTACK_DAMAGE := 8
const SKILL_DAMAGE := 14
const VICTORY_XP := 12

var enemy_hp := 36

@onready var enemy_hp_label: Label = %EnemyHpLabel
@onready var log_label: Label = %LogLabel


func _ready() -> void:
	Game.set_mode(&"battle")
	_update_enemy_hp()
	_log("战斗开始。按 J 普攻，按 K 使用技能。")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"attack"):
		_hit_enemy(ATTACK_DAMAGE, "普攻")
	elif event.is_action_pressed(&"skill_primary"):
		_hit_enemy(SKILL_DAMAGE, "岚斩")
	elif event.is_action_pressed(&"pause"):
		SceneRouter.go_to_town_gate()


func _on_attack_button_pressed() -> void:
	_hit_enemy(ATTACK_DAMAGE, "普攻")


func _on_skill_button_pressed() -> void:
	_hit_enemy(SKILL_DAMAGE, "岚斩")


func _on_return_button_pressed() -> void:
	SceneRouter.go_to_town_gate()


func _hit_enemy(amount: int, source: String) -> void:
	if enemy_hp <= 0:
		return

	enemy_hp = max(0, enemy_hp - amount)
	_update_enemy_hp()

	if enemy_hp == 0:
		Game.add_sword_outfit_xp(VICTORY_XP)
		_log("%s击败了森林小兽。剑士熟练度 +%s。" % [source, VICTORY_XP])
	else:
		_log("%s造成了 %s 点伤害。" % [source, amount])


func _update_enemy_hp() -> void:
	enemy_hp_label.text = "森林小兽 HP：%s" % enemy_hp


func _log(message: String) -> void:
	log_label.text = message
