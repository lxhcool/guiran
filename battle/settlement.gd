extends Control

@onready var column: Control = $Column
@onready var confirm: Button = $Column/Continue
@onready var xp_number: Label = $Column/Rewards/Experience/Amount
@onready var coin_number: Label = $Column/Rewards/Coins/Amount


func present(victory: bool, retreated: bool, reward: Dictionary, hp: int, tp: int) -> void:
	var guardian := bool(reward.weapon)
	$Column/Place.text = "旧河闸" if guardian else "苔溪林道"
	$Column/Title.text = "战斗胜利" if victory else "撤出林道" if retreated else "战斗失利"
	if victory:
		$Column/Aftermath.text = "闸板前的路清出来了，工棚的车可以过桥。" if guardian else ""
	else:
		$Column/Aftermath.text = "回到林道入口，保留剩余体力与物资。" if retreated else "回到休整点，恢复生命与 TP。"
	$Column/Rewards.visible = victory
	$Column/Drop.visible = victory and guardian
	$Column/Vitals.visible = victory
	$Column/Vitals.text = "HP %d / 40    TP %d / 12" % [hp, tp]
	confirm.text = "继续探索    ↵" if victory else "回到入口    ↵" if retreated else "返回休整点    ↵"
	xp_number.text = "+%d" % reward.experience
	coin_number.text = "+%d" % reward.coins
	show()
	confirm.grab_focus()

	column.position.x = 268.0
	column.modulate.a = 0.0
	var reveal := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	reveal.tween_property(column, "position:x", 252.0, 0.27)
	reveal.tween_property(column, "modulate:a", 1.0, 0.27)
	if victory:
		$Column/Rewards.modulate.a = 0.0
		reveal.tween_property($Column/Rewards, "modulate:a", 1.0, 0.24).set_delay(0.16)
	if victory and guardian:
		$Column/Drop.modulate.a = 0.0
		reveal.tween_property($Column/Drop, "modulate:a", 1.0, 0.26).set_delay(0.28)
