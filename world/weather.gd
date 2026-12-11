extends Node2D

const WATER = preload("res://world/river_motion.gdshader")
const WIND = preload("res://world/canopy_wind.gdshader")
const REFLECTION = preload("res://world/water_reflection.gdshader")
const CROWNS := ["oak", "willow", "amber"]
const MEADOW := ["bush", "flowers", "herb", "moss"]
const LEAF_COLORS := [Color("c5b276"), Color("b89b5e"), Color("abb475"), Color("d1b278")]

var extent: Vector2
var surface := ShaderMaterial.new()
var undergrowth := ShaderMaterial.new()
var walker: CharacterBody2D
var last_step: Vector2
var last_direction := Vector2.ZERO
var clock := 0.0
var boat: Sprite2D
var boat_reflection: Sprite2D
var boat_rest := Vector2.ZERO
var reflection_rest := Vector2.ZERO
var start_points: Array[Vector2] = []


func install(map: Node2D, mask: Texture2D, flow: Vector2, player: CharacterBody2D, zone: int) -> void:
	extent = Vector2(mask.get_size())
	walker = player
	last_step = walker.global_position
	var wind := ShaderMaterial.new()
	wind.shader = WIND
	undergrowth.shader = WIND
	undergrowth.set_shader_parameter("ground_cover", 1)

	var reflections := ShaderMaterial.new()
	reflections.shader = REFLECTION
	reflections.set_shader_parameter("water_mask", mask)
	reflections.set_shader_parameter("dimensions", extent)
	var wet_pixels := mask.get_image()
	for prop in map.get_children():
		for child in prop.get_children():
			var sprite := child as Sprite2D
			if not sprite or not sprite.texture:
				continue
			var asset := sprite.texture.resource_path.get_file().get_basename()
			if asset in CROWNS:
				sprite.material = wind
				if start_points.size() < 17 and posmod(prop.get_index(), 3) == 0:
					var bounds := sprite.get_rect()
					start_points.append(sprite.to_global(bounds.position + bounds.size * Vector2(0.64, 0.38)))
			elif asset in MEADOW:
				sprite.material = undergrowth
			if asset in CROWNS or asset == "boat":
				var mirror := _add_reflection(map, sprite, reflections, wet_pixels)
				if asset == "boat":
					boat = sprite
					boat_rest = boat.position
					boat_reflection = mirror
					if boat_reflection:
						reflection_rest = boat_reflection.position

	var river := Sprite2D.new()
	river.texture = mask
	river.centered = false
	river.z_index = -11
	surface.shader = WATER
	surface.set_shader_parameter("water_mask", mask)
	surface.set_shader_parameter("dimensions", extent)
	surface.set_shader_parameter("direction", flow)
	surface.set_shader_parameter("channel", zone)
	if zone == 0:
		surface.set_shader_parameter("first_pier", Vector2(656, 373))
		surface.set_shader_parameter("second_pier", Vector2(686, 373))
		surface.set_shader_parameter("mooring", Vector2(671, 439))
	elif zone == 2:
		surface.set_shader_parameter("first_pier", Vector2(367, 284))
		surface.set_shader_parameter("second_pier", Vector2(407, 279))
	river.material = surface
	map.add_child(river)
	map.move_child(river, 1)
	z_index = 6


func _add_reflection(map: Node2D, sprite: Sprite2D, material: ShaderMaterial, wet: Image) -> Sprite2D:
	var bounds := sprite.get_rect()
	var left := sprite.to_global(bounds.position)
	var right := sprite.to_global(bounds.end)
	var foot := right.y - 2.0
	var reaches_water := false
	for offset in [0.15, 0.5, 0.85]:
		var x := clampi(int(lerpf(left.x, right.x, offset)), 0, wet.get_width() - 1)
		for drop in [6, 22, 38]:
			var y := clampi(int(foot) + drop, 0, wet.get_height() - 1)
			reaches_water = reaches_water or wet.get_pixel(x, y).r > 0.6
	if not reaches_water:
		return null
	var reflection := Sprite2D.new()
	reflection.texture = sprite.texture
	reflection.flip_v = true
	reflection.centered = false
	reflection.position = Vector2(left.x, foot)
	reflection.scale = (right - left) / bounds.size * Vector2(1.0, 0.63)
	# Match each scene's river surface and keep the reflection under bridge decks.
	reflection.z_index = -11
	reflection.material = material
	map.add_child(reflection)
	map.move_child(reflection, 1)
	return reflection


func update_water(open: bool) -> void:
	surface.set_shader_parameter("open_gate", float(open))


func _process(delta: float) -> void:
	clock += delta
	if boat:
		var bob := roundf(sin(clock * 1.7))
		boat.position = boat_rest + Vector2(0, bob)
		if boat_reflection:
			boat_reflection.position = reflection_rest + Vector2(0, bob)
	var real_position := walker.global_position
	var step := real_position - last_step
	last_step = real_position
	last_direction = last_direction.lerp(step.normalized() if step.length() > 0.2 else Vector2.ZERO,
		1.0 - exp(-delta * 11.0))
	undergrowth.set_shader_parameter("passing_position", real_position - last_direction * 8.0)
	undergrowth.set_shader_parameter("passing_direction", last_direction)
	queue_redraw()


func _draw() -> void:
	var beat := floorf(clock * 16.0) / 16.0
	for i in start_points.size():
		var cycle := fposmod(beat * (0.16 + 0.016 * (i % 4)) + i * 0.381, 1.0)
		var flutter := sin(beat * 4.1 + i * 2.3)
		var gust := sin(beat * 1.14 + i * 3.1)
		var position_on_wind := start_points[i] + Vector2(cycle * (72.0 + 8 * (i % 5)) + gust * 6.0,
			cycle * 28.0 + flutter * 4.0 + gust * 7.0)
		var where := position_on_wind.floor()
		var alpha := sin(cycle * PI) * 0.81
		var pigment := Color(LEAF_COLORS[i % LEAF_COLORS.size()], alpha)
		var orientation := int(floorf(beat * 5.0 + i)) % 4
		draw_rect(Rect2(where, Vector2(2, 1) if orientation % 2 == 0 else Vector2(1, 2)), pigment.darkened(0.16))
		if orientation < 3:
			draw_rect(Rect2(where + Vector2(1, -1), Vector2.ONE), pigment.lightened(0.34))
