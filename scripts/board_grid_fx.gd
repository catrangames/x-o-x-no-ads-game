class_name BoardGridFX
extends Control

var _active_color: Color = Color("#38BDF8")
var _time: float = 0.0
var _pulses: Array[Dictionary] = []


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_active_color(col: Color) -> void:
	_active_color = col
	queue_redraw()


func trigger_cell_wave(cell_index: int, color: Color) -> void:
	var col_idx := cell_index % 3
	var row_idx := cell_index / 3
	var cx := (float(col_idx) + 0.5) / 3.0
	var cy := (float(row_idx) + 0.5) / 3.0
	_pulses.append({
		"cx": cx,
		"cy": cy,
		"color": color,
		"life": 0.0,
		"duration": 0.52
	})


func _process(delta: float) -> void:
	_time += delta
	for i in range(_pulses.size() - 1, -1, -1):
		var p: Dictionary = _pulses[i]
		p["life"] = float(p["life"]) + delta
		if float(p["life"]) >= float(p["duration"]):
			_pulses.remove_at(i)
	queue_redraw()


func _draw() -> void:
	if size.x <= 4.0 or size.y <= 4.0:
		return

	var x1 := size.x / 3.0
	var x2 := size.x * 2.0 / 3.0
	var y1 := size.y / 3.0
	var y2 := size.y * 2.0 / 3.0
	var pad := 10.0

	var breath := 0.22 + 0.14 * sin(_time * 2.4)
	var glow_col := Color(_active_color.r, _active_color.g, _active_color.b, breath * 0.45)
	var line_col := Color(_active_color.r, _active_color.g, _active_color.b, breath)

	# Ambient luminous divider channels between the 3x3 cells
	var lines := [
		[Vector2(x1, pad), Vector2(x1, size.y - pad)],
		[Vector2(x2, pad), Vector2(x2, size.y - pad)],
		[Vector2(pad, y1), Vector2(size.x - pad, y1)],
		[Vector2(pad, y2), Vector2(size.x - pad, y2)]
	]
	for seg in lines:
		var a: Vector2 = seg[0]
		var b: Vector2 = seg[1]
		draw_line(a, b, glow_col, 7.0, true)
		draw_line(a, b, line_col, 1.8, true)

	# Intersection energy nodes
	var nodes := [Vector2(x1, y1), Vector2(x2, y1), Vector2(x1, y2), Vector2(x2, y2)]
	for n in nodes:
		draw_circle(n, 5.5, glow_col)
		draw_circle(n, 2.2, Color(1.0, 1.0, 1.0, breath * 1.4))

	# Traveling shockwave energy pulses along grid channels when a stone lands
	for p in _pulses:
		var u := clampf(float(p["life"]) / float(p["duration"]), 0.0, 1.0)
		var eased := 1.0 - pow(1.0 - u, 3.0)
		var alpha := (1.0 - u) * 0.85
		var c: Color = p["color"]
		var origin := Vector2(float(p["cx"]) * size.x, float(p["cy"]) * size.y)
		var radius := eased * size.x * 0.85

		for seg in lines:
			var a: Vector2 = seg[0]
			var b: Vector2 = seg[1]
			var is_vert: bool = absf(a.x - b.x) < 1.0
			if is_vert:
				var dist_x := absf(a.x - origin.x)
				if dist_x < radius:
					var span := sqrt(maxf(0.0, radius * radius - dist_x * dist_x))
					var py0 := clampf(origin.y - span, pad, size.y - pad)
					var py1 := clampf(origin.y + span, pad, size.y - pad)
					draw_circle(Vector2(a.x, py0), 4.0 * (1.0 - u * 0.4), Color(c.r, c.g, c.b, alpha))
					draw_circle(Vector2(a.x, py1), 4.0 * (1.0 - u * 0.4), Color(c.r, c.g, c.b, alpha))
					draw_line(Vector2(a.x, py0), Vector2(a.x, py1), Color(c.r, c.g, c.b, alpha * 0.42), 5.0, true)
			else:
				var dist_y := absf(a.y - origin.y)
				if dist_y < radius:
					var span := sqrt(maxf(0.0, radius * radius - dist_y * dist_y))
					var px0 := clampf(origin.x - span, pad, size.x - pad)
					var px1 := clampf(origin.x + span, pad, size.x - pad)
					draw_circle(Vector2(px0, a.y), 4.0 * (1.0 - u * 0.4), Color(c.r, c.g, c.b, alpha))
					draw_circle(Vector2(px1, a.y), 4.0 * (1.0 - u * 0.4), Color(c.r, c.g, c.b, alpha))
					draw_line(Vector2(px0, a.y), Vector2(px1, a.y), Color(c.r, c.g, c.b, alpha * 0.42), 5.0, true)
