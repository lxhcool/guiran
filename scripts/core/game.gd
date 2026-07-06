extends Node

signal mode_changed(mode: StringName)
signal outfit_xp_changed(outfit_id: StringName, xp: int)
signal rest_completed(total_rests: int)
signal board_commission_updated(commission_id: StringName, status: StringName)

const TITLE := "归岚镇的守护者"

var current_mode: StringName = &"boot"
var sword_outfit_xp := 0
var home_rest_count := 0
var board_commissions: Dictionary = {}


func set_mode(mode: StringName) -> void:
	current_mode = mode
	mode_changed.emit(mode)


func add_sword_outfit_xp(amount: int) -> void:
	sword_outfit_xp = max(0, sword_outfit_xp + amount)
	outfit_xp_changed.emit(&"brother_swordsman", sword_outfit_xp)


func rest_at_home() -> void:
	home_rest_count += 1
	rest_completed.emit(home_rest_count)


func accept_board_commission(commission_id: StringName) -> bool:
	if commission_id.is_empty():
		return false
	if board_commissions.get(commission_id, &"") == &"accepted":
		return false

	board_commissions[commission_id] = &"accepted"
	board_commission_updated.emit(commission_id, &"accepted")
	return true


func has_board_commission(commission_id: StringName) -> bool:
	return board_commissions.get(commission_id, &"") == &"accepted"


func reset_run_state() -> void:
	current_mode = &"boot"
	sword_outfit_xp = 0
	home_rest_count = 0
	board_commissions.clear()
