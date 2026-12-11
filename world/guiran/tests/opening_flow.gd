extends SceneTree

const Chapter = preload("res://world/guiran/chapter_one.tscn")
const ChapterStory = preload("res://world/guiran/chapter_one.gd")
const Grips = preload("res://art/guiran/opening/holding_points.gd")
var checkpoint := "user://opening-flow-%d.cfg" % OS.get_process_id()
var failed := false


func _initialize() -> void:
	call_deferred("_test")


func _test() -> void:
	var chapter := _start()
	await process_frame
	_check(chapter.current == &"home", "A new game starts at home.")
	_check(chapter.card.visible and not chapter.player.is_physics_processing(), "The chapter card precedes control.")
	_check(chapter.card.get_node("Title").text == "祈福" and chapter.card.get_node("Time").text == "新年 · 祈神前夕",
		"The opening displays the approved chapter title and time.")
	_check(chapter.player.get_node("Sprite").texture.resource_path.ends_with("brother_winter_walk.png"),
		"The opening uses the winter outfit on the walking character.")
	var big_brother: Sprite2D = chapter.player.get_node("Sprite")
	var sister: Sprite2D = chapter.follower.get_node("Sprite")
	_check(big_brother.hframes == 11 and sister.hframes == 11, "Each walk has ten poses followed by an idle pose.")
	for facing in range(8):
		var brother_bounds := _standing_bounds(big_brother, facing)
		var sister_bounds := _standing_bounds(sister, facing)
		_check(brother_bounds.size.y == 126 and sister_bounds.size.y == 126,
			"The siblings stand at the same 63-pixel height, direction %d." % facing)
		_check(brother_bounds.end.y == sister_bounds.end.y and big_brother.position == sister.position,
			"The siblings share a foot baseline, direction %d." % facing)
		_check(_upper_body_is_stable(big_brother, facing) and _upper_body_is_stable(sister, facing),
			"Walking reuses the same upper-body artwork, direction %d." % facing)
	_check(chapter.space.get_node("BrotherSleeping").visible and chapter.space.get_node("SisterSleeping").visible,
		"Both siblings start in their beds.")
	if DisplayServer.get_name() != "headless" and not OS.get_cmdline_user_args().is_empty():
		await create_timer(1.09).timeout
		await _capture("00-兄妹睡着")
	var flame: AnimatedSprite2D = chapter.space.get_node("HearthFlame")
	var first_frame := flame.frame
	await create_timer(0.34).timeout
	_check(flame.is_playing() and flame.frame != first_frame, "The hearth cycles through actual flame frames.")
	await _until(func(): return chapter.space.get_node("WardrobeOpen").visible)
	_check(not chapter.player.visible and chapter.follower.visible, "The sister gets dressed while her brother is still asleep.")
	_check(chapter.follower.get_node("Sprite").texture.resource_path.ends_with("sister_morning_walk.png"),
		"The sister reaches the wardrobe in her morning clothes.")
	await _capture("01-妹妹准备换外套")
	await _until(func(): return chapter.sister_reach.visible)
	_check(chapter.space.get_node("HomeProps/Basket").visible, "The basket stays by the wardrobe until the hand arrives.")
	if DisplayServer.get_name() != "headless" and not OS.get_cmdline_user_args().is_empty():
		await create_timer(0.14).timeout
		await _capture("01a-伸手拿篮子")
	await _until(func(): return chapter.carrying_basket)
	await process_frame
	_check(chapter.basket.global_position.distance_to(chapter.sister_reach.get_node("Hand").global_position) < 4.0,
		"The basket attaches to the sister's moving hand on pickup.")
	await _until(func(): return not chapter.switching)
	_check(not chapter.dialogue.visible and not chapter.player.is_physics_processing(),
		"The brother waits in bed until the player responds to his sister.")
	_check(chapter.follower.get_node("Sprite").texture.resource_path.ends_with("sister_coat_walk.png"),
		"The sister is dressed when she visits the brother's bed.")
	_check(chapter.carrying_basket and not chapter.space.get_node("HomeProps/Basket").visible,
		"The sister takes the basket from beside the wardrobe.")
	_check(chapter.basket.is_visible_in_tree() and not chapter.lamp.visible and not chapter.second_lamp.visible,
		"The sister brings the basket while both lanterns are still by the bed.")
	_check(chapter.space.get_node("HomeProps/Lantern").visible and chapter.space.get_node("HomeProps/SecondLamp").visible,
		"Both lanterns are still at the foot of the bed.")
	_check(chapter.basket.global_position.distance_to(chapter.follower.global_position) < 45.0,
		"The basket is at the sister's hand when she calls her brother.")
	await _until(func(): return chapter.hint.visible and chapter.hint.text == "说话")
	_check(chapter.hint.visible and chapter.hint.text == "说话" and chapter.hint.get_node("Keycap/Key").text == "E",
		"The opening offers a compact talk hint next to the sister.")
	await _capture("02-说话提示")
	_click(chapter.hint.get_global_rect().get_center())
	await _until(func(): return chapter.dialogue.visible)
	_check(chapter.dialogue_text.get_node("Speaker").text == "妹妹", "Clicking the sister starts her first authored line.")
	_check(chapter.dialogue_portrait.visible, "The sister's portrait appears with her line.")
	var sister_portrait: Texture2D = chapter.dialogue_portrait.texture
	var dialogue_bottom: float = chapter.dialogue.get_global_rect().end.y
	await create_timer(0.4).timeout
	_check(chapter.line_index == 0, "Dialogue waits on the current line without user input.")
	await _capture("02-妹妹来叫哥哥")
	_press(KEY_ESCAPE)
	await process_frame
	_check(chapter.line_index == 0 and chapter.dialogue.visible, "Escape cannot bypass the opening conversation.")
	_click(chapter.dialogue.get_global_rect().get_center())
	await process_frame
	_check(chapter.line_index == 1 and chapter.player.visible,
		"The click after the wake-up call advances one line and gets the brother out of bed.")
	_check(chapter.dialogue_text.get_node("Speaker").text == "哥哥" and chapter.dialogue_portrait.texture != sister_portrait,
		"Portrait and name switch together.")
	_check(chapter.dialogue.get_global_rect().end.y == dialogue_bottom, "Dialogue stays docked when the speaker changes.")
	await _until(func(): return not chapter.space.get_node("BrotherSleeping").visible)
	await _capture("03-哥哥说话")
	_click(chapter.dialogue.get_global_rect().get_center())
	await process_frame
	_check(chapter.line_index == 2 and chapter.dialogue.visible, "The next line also waits for a click.")
	_check(chapter.dialogue_portrait.texture == sister_portrait, "The sister portrait returns with her reply.")
	var words: Label = chapter.dialogue_text.get_node("Words")
	var next: Label = chapter.dialogue_text.get_node("Next")
	_check(words.get_line_count() == words.get_visible_line_count() and words.position.y + words.size.y < next.position.y,
		"The full reply fits above the advance prompt.")
	_check(chapter.dialogue.position.y >= 226.0, "Even the longest opening line leaves the siblings and upper room clear.")
	await _capture("04-妹妹的台词")
	_click(chapter.dialogue.get_global_rect().get_center())
	await _until(func(): return chapter.opening_seen)
	_check(chapter.dressed and chapter.player.is_physics_processing(), "The scarf is on and manual movement has resumed.")
	_check(chapter.basket.global_position.distance_to(chapter.follower.global_position) < 45.0,
		"The basket stays with the sister.")
	_check(not chapter.first_lamp_collected and not chapter.lamps_collected and not chapter.door_unlatched,
		"At the end of the conversation the lamps are still by the bed and the door is shut.")

	Input.action_press("walk_down")
	await _until(func(): return chapter.player.position.y >= 213.0)
	Input.action_release("walk_down")
	Input.action_press("walk_left")
	await create_timer(0.36).timeout
	Input.action_release("walk_left")
	_check(chapter.player.position.x >= 109.0, "The bed blocks indoor movement.")
	await _until(func(): return big_brother.frame_coords.x == big_brother.hframes - 1)
	_press(KEY_E)
	await process_frame
	_check(chapter.dialogue.visible and chapter.dialogue_text.get_node("Speaker").text == "蓝被子", "The player can examine the old quilt.")
	_check(not chapter.dialogue_portrait.visible, "Objects have no speaker portrait.")
	_click(chapter.dialogue.get_global_rect().get_center())
	Input.action_press("walk_down")
	await _until(func(): return chapter.player.position.y >= 297.0)
	Input.action_release("walk_down")
	Input.action_press("walk_right")
	await _until(func(): return chapter.player.position.x >= 401.0)
	var worst_grip_error := 0.0
	for tick in range(18):
		await process_frame
		chapter._update_props()
		var pose := sister.frame_coords
		var grip: Vector2 = Grips.SISTER[pose.y][0] + Vector2(0, Grips.BOB[pose.x])
		var expected := sister.to_global(grip) + ChapterStory.BASKET_HANDLE
		worst_grip_error = maxf(worst_grip_error, expected.distance_to(chapter.basket.global_position))
	_check(worst_grip_error <= 0.2, "The basket grip stays on the same hand throughout a stride.")
	Input.action_release("walk_right")
	_check(sister.frame_coords.y == 0, "The sister uses the rebuilt east-facing row when following right.")
	await _capture("05-人物与靴子比例")
	Input.action_press("walk_left")
	await _until(func(): return chapter.player.position.x <= 321.0)
	Input.action_release("walk_left")
	Input.action_press("walk_down")
	await _until(func(): return chapter.player.position.y >= 324.0)
	Input.action_release("walk_down")
	await physics_frame
	_check(chapter.hint_target == &"leave", "Walking to the visible threshold exposes the door interaction.")
	_check(chapter.hint.visible and chapter.hint.text == "拨开门闩", "The door hint is a clickable action.")
	_click(chapter.hint.get_global_rect().get_center())
	_check(chapter.dialogue.visible and chapter.forgotten_line == 0 and not chapter.door_unlatched,
		"The sister notices the missing lanterns at the door.")
	for line in range(2):
		_click(chapter.dialogue.get_global_rect().get_center())
		await process_frame
	_check(not chapter.follower.is_physics_processing(), "The sister waits near the door.")
	chapter.player.position = Vector2(147, 288)
	await _until(func(): return chapter.hint.visible and chapter.hint_target == &"pick_up_lanterns")
	_press(KEY_E)
	await _until(func(): return chapter.first_lamp_collected)
	await process_frame
	_check(chapter.lamp.visible and not chapter.second_lamp.visible,
		"The brother picks up the lanterns one by one.")
	await _capture("06a-哥哥先拿一盏灯")
	await _until(func(): return not chapter.switching and chapter.lamps_collected)
	_check(chapter.lamp.global_position.distance_to(chapter.player.global_position) < 45.0 and
		chapter.second_lamp.visible and not chapter.space.get_node("HomeProps/SecondLamp").visible,
		"Both lanterns are in the brother's hands after he returns for them.")
	chapter.player.position = Vector2(320, 324)
	await _until(func(): return chapter.hint.visible and chapter.hint_target == &"leave")
	await _capture("06-拨门闩前")
	_click(chapter.hint.get_global_rect().get_center())
	await _until(func(): return chapter.door_unlatched)
	await create_timer(0.5).timeout
	_check(chapter.current == &"home" and chapter.space.get_node("DoorLight").energy > 0.6,
		"Unlatching the door reveals the dawn light at the threshold.")
	chapter.queue_free()
	await process_frame

	chapter = _start()
	await process_frame
	_check(chapter.current == &"home" and chapter.door_unlatched, "Loading the checkpoint keeps the door unlatched.")
	_check(not chapter.dialogue.visible and chapter.dressed, "The checkpoint keeps the props and scarf equipped.")
	_check(chapter.follower.get_node("Sprite").texture.resource_path.ends_with("sister_coat_walk.png"),
		"Continuing at the threshold restores the sister's outdoor outfit.")
	Input.action_press("walk_down")
	await _until(func(): return chapter.player.position.y >= 324.0)
	Input.action_release("walk_down")
	await _until(func(): return chapter.hint.text == "出门" and chapter.hint.visible)
	await _capture("07-出门")
	_press(KEY_E)
	await _until(func(): return chapter.current == &"outside" and not chapter.switching)
	_check(chapter.winter_stage == ChapterStory.Winter.ASSEMBLY, "The home door leads to the snowy street.")
	var arrival: Vector2 = chapter.space.get_node("Arrivals/home").position
	_check(chapter.player.position.distance_to(arrival) < 5.0 and chapter.lamps_collected,
		"The siblings arrive at their own doorstep with their lanterns.")
	await _capture("08-兄妹家门外")

	var street_boundary: CollisionPolygon2D = chapter.space.get_node("Terrain/WalkBoundary")
	var plaza: Vector2 = chapter.space.get_node("Arrivals/assembly").position
	var gate: Vector2 = chapter.space.get_node("Points/Gate").position
	_check(arrival.x < plaza.x and plaza.x < gate.x,
		"The house, square and gate follow each other along the horizontal street.")
	Input.action_press("walk_down")
	await _until(func(): return chapter.player.position.y >= plaza.y + 19.0)
	Input.action_release("walk_down")
	for step in range(17):
		await physics_frame
	var walking_row: float = chapter.player.position.y
	Engine.time_scale = 3.0
	Input.action_press("walk_right")
	await _until(func(): return chapter.player.position.x >= plaza.x)
	Input.action_release("walk_right")
	Engine.time_scale = 1.0
	_check(absf(chapter.player.position.y - walking_row) < 5.0,
		"The player can walk east from home to the square on the same street.")
	await physics_frame
	var field_state: PhysicsDirectSpaceState2D = chapter.player.get_world_2d().direct_space_state
	var wall_trace := PhysicsRayQueryParameters2D.create(arrival + Vector2(0, 16), arrival - Vector2(0, 85), 1)
	_check(not field_state.intersect_ray(wall_trace).is_empty(), "The facade blocks movement out of the street.")
	Input.action_press("walk_up")
	await _until(func(): return chapter.player.position.y <= plaza.y)
	Input.action_release("walk_up")
	var procession: Node2D = chapter.space.get_node("Procession")
	for villager_name in ["Ayu", "Smith", "Mei", "Mayor"]:
		var villager: StaticBody2D = procession.get_node(villager_name)
		chapter.player.position = villager.position + Vector2(0, 29)
		await _until(func(): return chapter.hint.visible and chapter.hint_target == villager.interaction_id)
		_press(KEY_E)
		_check(chapter.dialogue.visible and chapter.dialogue_text.get_node("Speaker").text in villager.caption,
			"Each villager responds individually.")
		if villager_name == "Mayor":
			_check(chapter.departure_choices.is_visible_in_tree(), "The mayor offers a departure choice.")
			await _capture("08a-村长确认出发")
			_click(chapter.departure_choices.get_node("Wait").get_global_rect().get_center())
			await process_frame
			_check(not chapter.dialogue.visible and not procession.departure, "Choosing to wait keeps the group at the square.")
			await _until(func(): return chapter.hint.visible and chapter.hint_target == &"mayor")
			_press(KEY_E)
			await _until(func(): return chapter.departure_choices.is_visible_in_tree())
			_click(chapter.departure_choices.get_node("Go").get_global_rect().get_center())
			await process_frame
		else:
			_check(not chapter.departure_choices.visible, "A greeting offers no departure choice.")
			_click(chapter.dialogue.get_global_rect().get_center())
			await process_frame
			_check(not procession.departure, "Finishing a greeting does not send the party away.")
	_check(chapter.winter_stage == ChapterStory.Winter.PROCESSION and procession.departure,
		"The villagers depart after the player confirms with the mayor.")
	chapter.player.position = arrival
	await _wait_for_procession(procession, street_boundary)
	_check(chapter.player.position.distance_to(arrival) < 0.2,
		"The villagers reach the gate while the player stays behind.")

	chapter.player.position = gate + Vector2(0, 23)
	await _until(func(): return chapter.hint.visible and chapter.hint_target == &"winter_gate")
	_press(KEY_E)
	await _until(func(): return chapter.winter_stage == ChapterStory.Winter.GROVE and not chapter.switching)
	_check(chapter.space.name == &"SacredGrove", "The north gate leads to a separate woodland.")
	procession = chapter.space.get_node("Procession")
	await _wait_for_procession(procession, chapter.space.get_node("Terrain/WalkBoundary"))
	chapter.player.position = Vector2(430, 463)
	await _until(func(): return chapter.hint.visible and chapter.hint_target == &"sacred_tree")
	_press(KEY_E)
	_check(chapter.ritual_prompt and chapter.dialogue.visible, "Approaching the tree invites the siblings to join the blessing.")
	_press(KEY_E)
	var event: Node2D = chapter.space.get_node("Blessing")
	await _until(func(): return event.lamps_placed and not chapter.lamp.visible)
	_check(not chapter.second_lamp.visible and event.get_node("Offerings/Lamp0").visible, "The characters place their lanterns at the shrine.")
	await _capture("09-神树祈福")
	await _until(func(): return event.get_node("Leader").visible)
	await _capture("10-林边遇袭")
	await _until(func(): return event.get_node("Arrow").visible)
	await _capture("11-沈曜的光箭")
	await _until(func(): return chapter.grove_rescued and chapter.dialogue.visible)
	_check(event.get_node("Shen").visible and not event.get_node("Leader").visible,
		"Shen's intervention ends the scripted ambush.")
	await _capture("12-沈曜救场后")
	_press(KEY_E)
	_check(chapter.player.is_physics_processing(), "Control returns after the witness's dialogue.")
	chapter.queue_free()
	await process_frame

	chapter = _start()
	await process_frame
	_check(chapter.winter_stage == ChapterStory.Winter.GROVE and chapter.grove_rescued and
		chapter.space.get_node("Blessing/Shen").visible,
		"Loading the latest checkpoint restores the grove after the rescue.")
	chapter.queue_free()
	await process_frame
	DirAccess.remove_absolute(checkpoint)
	print("Opening flow passed." if not failed else "Opening flow failed.")
	quit(int(failed))


func _wait_for_procession(procession: Node2D, boundary: CollisionPolygon2D) -> void:
	var timed_out := false
	var was_walking := false
	var leader := procession.get_child(0) as StaticBody2D
	var sprite := leader.get_node("Sprite") as Sprite2D
	Engine.time_scale = 3.0
	var deadline := Time.get_ticks_msec() + 12000
	while not procession.arrived:
		was_walking = was_walking or sprite.frame_coords.x < 10
		if Time.get_ticks_msec() >= deadline:
			timed_out = true
			break
		await process_frame
	Engine.time_scale = 1.0
	_check(not timed_out and was_walking, "The procession advances with walking frames and reaches the end.")
	var stopped_at := leader.position
	await create_timer(0.25).timeout
	_check(leader.position == stopped_at and sprite.frame_coords.x == sprite.hframes - 1,
		"The leader waits in an idle pose at the end of the route.")
	for point in procession.route.get_baked_points():
		_check(Geometry2D.is_point_in_polygon(point, boundary.polygon),
			"The villagers' path stays within the playable area.")
	for index in range(1, procession.get_child_count()):
		var previous := procession.get_child(index - 1) as StaticBody2D
		var walker := procession.get_child(index) as StaticBody2D
		_check(previous.position.distance_to(walker.position) > 12.0,
			"Villagers keep space between each other at the end of the route.")


func _start() -> Node:
	var chapter := Chapter.instantiate()
	chapter.save_path = checkpoint
	root.add_child(chapter)
	current_scene = chapter
	return chapter


func _standing_bounds(sprite: Sprite2D, facing: int) -> Rect2i:
	var frame_size := Vector2i(sprite.texture.get_size()) / Vector2i(sprite.hframes, sprite.vframes)
	var frame_rect := Rect2i(Vector2i(sprite.hframes - 1, facing) * frame_size, frame_size)
	return sprite.texture.get_image().get_region(frame_rect).get_used_rect()


func _upper_body_is_stable(sprite: Sprite2D, facing: int) -> bool:
	var image := sprite.texture.get_image()
	var cell := Vector2i(image.get_size()) / Vector2i(sprite.hframes, sprite.vframes)
	var idle := Vector2i(sprite.hframes - 1, facing) * cell
	var upper_body := Rect2i(idle + Vector2i(0, 8), Vector2i(cell.x, 85))
	var expected := image.get_region(upper_body).get_data()
	for frame in range(sprite.hframes - 1):
		upper_body.position.x = frame * cell.x
		upper_body.position.y = idle.y + 8 + Grips.BOB[frame]
		var actual := image.get_region(upper_body).get_data()
		for pixel in range(0, expected.size(), 4):
			var alpha := pixel + 3
			if expected[alpha] == 0 and actual[alpha] == 0:
				continue
			for channel in range(pixel, pixel + 4):
				if actual[channel] != expected[channel]:
					return false
	return true


func _until(condition: Callable) -> void:
	var timeout := Time.get_ticks_msec() + 8000
	while not condition.call() and Time.get_ticks_msec() < timeout:
		await process_frame
	_check(condition.call(), "A required transition finished within eight seconds.")


func _press(key: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.pressed = true
	root.push_input(event, true)
	event = event.duplicate()
	event.pressed = false
	root.push_input(event, true)


func _click(at: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	root.push_input(motion, true)
	var event := InputEventMouseButton.new()
	event.position = at
	event.global_position = at
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	root.push_input(event, true)
	event = event.duplicate()
	event.pressed = false
	root.push_input(event, true)


func _capture(name: String) -> void:
	if DisplayServer.get_name() == "headless" or OS.get_cmdline_user_args().is_empty():
		return
	await create_timer(0.045).timeout
	RenderingServer.force_draw(false)
	var frame := root.get_texture().get_image()
	print("%s · %s" % [name, frame.get_size()])
	frame.save_png(OS.get_cmdline_user_args()[0].path_join(name + ".png"))


func _check(condition: bool, description: String) -> void:
	if not condition:
		push_error(description)
		failed = true
