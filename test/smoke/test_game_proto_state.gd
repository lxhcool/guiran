extends "res://addons/gut/test.gd"


func before_each() -> void:
	Game.reset_run_state()


func after_each() -> void:
	Game.reset_run_state()


func test_rest_at_home_increments_count() -> void:
	Game.rest_at_home()
	Game.rest_at_home()

	assert_eq(Game.home_rest_count, 2)


func test_board_commission_can_only_be_accepted_once() -> void:
	var first_accept := Game.accept_board_commission(&"riverbarrels")
	var second_accept := Game.accept_board_commission(&"riverbarrels")

	assert_true(first_accept)
	assert_false(second_accept)
	assert_true(Game.has_board_commission(&"riverbarrels"))
