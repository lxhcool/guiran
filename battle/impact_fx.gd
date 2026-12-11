extends Node2D

enum Kind { STEEL, RISING, REVERSE, RAM, CHARGE, DUST, CURRENT, BARRIER, RESTORE, SWEEP, ROPE, SPLINTER, SLAM_WARNING }

var kind: Kind
var age := 0.0
var color := Color.WHITE
var lifetime := 0.32
var line_end := Vector2.ZERO


func _process(delta: float) -> void:
	age += delta
	if age >= lifetime:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var t := clampf(age / lifetime, 0.0, 1.0)
	match kind:
		Kind.STEEL, Kind.RISING, Kind.REVERSE:
			_blade_arc(t)
			_sparks(t, 14, 42.0)
		Kind.RAM:
			_sparks(t, 12, 43.0)
			if t < 0.4:
				_cross(Vector2.ZERO, 7.0 * (1.0 - t), Color("fff1c9"))
		Kind.CURRENT:
			_tide(t)
		Kind.CHARGE:
			for i in 8:
				var angle := TAU * (float(i) / 8.0 + t * 0.12)
				var radius := lerpf(33.0, 7.0, t)
				_cross(Vector2(cos(angle), sin(angle)) * radius, 2.0, color * Color(1, 1, 1, 1.0 - t))
		Kind.DUST:
			for i in 7:
				var heading := PI * (0.13 + float(i) * 0.12)
				var p := Vector2(cos(heading) * 25.0, -sin(heading) * 10.0) * t
				var width := float(2 + i % 3)
				draw_rect(Rect2(p.round(), Vector2(width, 2)), color * Color(1, 1, 1, 0.8 * (1.0 - t)))
		Kind.BARRIER:
			for i in 3:
				var rise := 19.0 + t * float(i + 1) * 13.0
				var silhouette := PackedVector2Array([
					Vector2(4, -rise), Vector2(21, -rise * 0.60), Vector2(23, 6),
					Vector2(7, 21 + 9 * t), Vector2(-13, 10), Vector2(-16, -rise * 0.52), Vector2(4, -rise),
				])
				draw_polyline(silhouette, Color(color, (1.0 - t) * (0.71 - i * 0.18)), 2.0)
		Kind.RESTORE:
			for i in 12:
				var angle := i * 0.91 + 2.4 * t
				var p := Vector2(cos(angle) * (24.0 + i % 3 * 5), 22.0 - 61.0 * t + sin(angle) * 7.0)
				_cross(p, 1.0 + float(int(i % 3 == 0)), Color(color, sin(PI * t) * 0.85))
		Kind.SWEEP:
			var trail := PackedVector2Array()
			for i in 17:
				var x := t * 260.0 + i * 6.0
				trail.append(Vector2(x, 9.0 + sin(x * 0.027) * 10.0 + 11.0 * t))
			draw_polyline(trail, Color(color, (1.0 - t) * 0.58), 11.0)
			draw_polyline(trail, Color(color.lightened(0.44), 1.0 - t), 3.0)
		Kind.ROPE:
			_cast_line(t)
		Kind.SPLINTER:
			for i in 11:
				var angle := TAU * i / 11.0
				var heading := Vector2.from_angle(angle)
				var lead := heading * (20.0 + t * (26.0 + i % 3 * 9.0)) + Vector2(0, 16.0 * t * t)
				var blade := heading * (7.0 - 4.0 * t)
				var edge := heading.orthogonal() * 2.5
				draw_colored_polygon(PackedVector2Array([lead + blade, lead + edge, lead - blade]),
					Color(color, (1.0 - t) * 0.94))
		Kind.SLAM_WARNING:
			var rim := PackedVector2Array()
			for i in 21:
				var angle := TAU * i / 20.0
				rim.append(Vector2(cos(angle) * 50.0, sin(angle) * 15.0))
			var opacity := sin(PI * t) * 0.84
			draw_colored_polygon(rim, Color(color.darkened(0.62), opacity * 0.6))
			draw_polyline(rim, Color(color, opacity), 2.0)
			var core := Rect2(-2, -17, 4, 9)
			draw_rect(core, Color(color, opacity))
			draw_rect(Rect2(-2, -4, 4, 4), Color(color, opacity))


func _cast_line(t: float) -> void:
	var reached := smoothstep(0.0, 0.31, t)
	var fade := 1.0 - smoothstep(0.63, 1.0, t)
	var path := PackedVector2Array()
	for i in 29:
		var portion := float(i) / 28.0
		var arc := sin(portion * PI) * (1.0 - smoothstep(0.29, 0.46, t)) * 21.0
		path.append((line_end * (reached * portion) - Vector2(0, arc)).round())
	draw_polyline(path, Color("261e17", fade * 0.92), 4.0)
	draw_polyline(path, Color(color, fade), 2.0)
	for i in range(4, path.size(), 3):
		draw_rect(Rect2(path[i], Vector2(2, 1)), Color("ffe6aa", fade))
	if t > 0.26:
		for turn in 3:
			var coil := PackedVector2Array()
			for i in 13:
				var angle := TAU * i / 12.0
				coil.append(line_end + Vector2(cos(angle) * (16.0 - turn * 2.0), sin(angle) * 5.0 + turn * 3.0))
			draw_polyline(coil, Color(color, fade), 2.0)


func _blade_arc(t: float) -> void:
	var direction := -1.0 if kind == Kind.RISING else 1.0
	var strength := 1.25 if kind == Kind.REVERSE else 1.0
	var spread := minf(1.0, 0.68 + t * 2.4)
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	for step in 17:
		var q := float(step) / 16.0
		var angle := lerpf(-1.24, 1.07, q * spread)
		var flare := sin(q * PI)
		var p := Vector2(cos(angle) * 51.0 - 28.0, sin(angle) * 61.0 * direction) * strength
		var thickness := (2.0 + flare * 10.0) * (1.0 - t * 0.70)
		outer.append((p + Vector2(thickness * 0.60, 0)).round())
		inner.append((p - Vector2(thickness, 0)).round())
	inner.reverse()
	var opacity := (1.0 - t) * (1.0 - t)
	draw_colored_polygon(outer + inner, Color(color, opacity))
	draw_polyline(outer, Color(Color("fff8e5"), opacity), 2.0)


func _sparks(t: float, count: int, reach: float) -> void:
	for i in count:
		var angle := -PI * 0.77 + i * (PI * 1.54 / maxf(count - 1, 1))
		var distance := reach * (0.42 + float(i % 5) * 0.12)
		var p := Vector2.from_angle(angle) * distance * (t * 0.86 + 0.14)
		p.y += t * t * 17.0
		var size := 1.0 + float(i % 3) * 0.85
		var ink := Color("fff5bd") if i % 3 == 0 else color
		draw_rect(Rect2(p.round(), Vector2(size, size).ceil()), Color(ink, 1.0 - t))


func _cross(p: Vector2, radius: float, ink: Color) -> void:
	var r := maxf(1.0, roundf(radius))
	draw_rect(Rect2(p.round() - Vector2(r, 1), Vector2(2 * r + 1, 2)), ink)
	draw_rect(Rect2(p.round() - Vector2(1, r), Vector2(2, 2 * r + 1)), ink)


func _tide(t: float) -> void:
	var outer := PackedVector2Array()
	for i in 19:
		var angle := lerpf(-1.55, 1.40, float(i) / 18.0)
		var radius := 19.0 + 77.0 * t
		var p := Vector2(cos(angle) * radius - 19.0, sin(angle) * radius * 0.64)
		outer.append(p.round())
	draw_polyline(outer, Color("5dbbbd", 0.78 * (1.0 - t)), 10.0)
	draw_polyline(outer, Color("caf5de", 1.0 - t), 3.0)
	_sparks(t, 19, 56.0)
