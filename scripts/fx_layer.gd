class_name FXLayer
extends Control

var _particles: Array[Dictionary] = []
var _rings: Array[Dictionary] = []
var _flash_color: Color = Color.WHITE
var _flash_alpha: float = 0.0
var _flash_tween: Tween


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 60


func emit_screen_flash(color: Color, peak_alpha: float = 0.22, duration: float = 0.38) -> void:
	_flash_color = color
	_flash_alpha = peak_alpha
	if _flash_tween and _flash_tween.is_valid():
		_flash_tween.kill()
	_flash_tween = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_EXPO)
	_flash_tween.tween_method(_set_flash_alpha, peak_alpha, 0.0, duration)


func _set_flash_alpha(val: float) -> void:
	_flash_alpha = val
	queue_redraw()


func emit_place_burst(global_pos: Vector2, color: Color) -> void:
	var local_pos := global_pos - global_position
	# Crisp fast inner white flash ring + wide luminous color wave
	_rings.append({
		"pos": local_pos,
		"radius": 6.0,
		"max_radius": 52.0,
		"color": Color.WHITE,
		"life": 0.0,
		"duration": 0.24,
		"width": 3.0
	})
	_rings.append({
		"pos": local_pos,
		"radius": 12.0,
		"max_radius": 84.0,
		"color": color,
		"life": 0.0,
		"duration": 0.44,
		"width": 4.2
	})

	for i in range(22):
		var angle := (TAU / 22.0) * float(i) + randf_range(-0.18, 0.18)
		var spd := randf_range(95.0, 260.0)
		_particles.append({
			"pos": local_pos,
			"vel": Vector2(cos(angle), sin(angle)) * spd,
			"color": color.lightened(randf_range(0.05, 0.50)),
			"size": randf_range(2.6, 5.8),
			"life": 0.0,
			"duration": randf_range(0.32, 0.62),
			"drag": 4.2,
			"gravity": 40.0,
			"shape": i % 3 # 0: streak, 1: diamond, 2: orb
		})


func emit_win_celebration(global_p1: Vector2, global_p2: Vector2, color: Color) -> void:
	var p1 := global_p1 - global_position
	var p2 := global_p2 - global_position
	var mid := (p1 + p2) * 0.5

	emit_screen_flash(color, 0.22, 0.42)

	_rings.append({
		"pos": mid,
		"radius": 16.0,
		"max_radius": 235.0,
		"color": color,
		"life": 0.0,
		"duration": 0.72,
		"width": 6.0
	})
	_rings.append({
		"pos": mid,
		"radius": 10.0,
		"max_radius": 175.0,
		"color": UITheme.GOLD_BRIGHT,
		"life": 0.0,
		"duration": 0.58,
		"width": 4.0
	})
	_rings.append({
		"pos": mid,
		"radius": 8.0,
		"max_radius": 115.0,
		"color": Color.WHITE,
		"life": 0.0,
		"duration": 0.36,
		"width": 3.0
	})

	for i in range(68):
		var t := randf()
		var spawn := p1.lerp(p2, t) + Vector2(randf_range(-16.0, 16.0), randf_range(-16.0, 16.0))
		var angle := randf_range(0.0, TAU)
		var spd := randf_range(90.0, 340.0)
		var col := color.lightened(randf_range(0.08, 0.48))
		if i % 3 == 0:
			col = UITheme.GOLD_BRIGHT
		elif i % 7 == 0:
			col = Color.WHITE
		_particles.append({
			"pos": spawn,
			"vel": Vector2(cos(angle), sin(angle)) * spd + Vector2(0.0, -75.0),
			"color": col,
			"size": randf_range(3.2, 7.6),
			"life": 0.0,
			"duration": randf_range(0.60, 1.25),
			"drag": 2.0,
			"gravity": 195.0,
			"shape": i % 3
		})


func emit_vanish_dissolve(global_pos: Vector2, color: Color) -> void:
	var local_pos := global_pos - global_position
	_rings.append({
		"pos": local_pos,
		"radius": 44.0,
		"max_radius": 6.0,
		"color": UITheme.GOLD_BRIGHT,
		"life": 0.0,
		"duration": 0.32,
		"width": 3.0
	})
	for i in range(16):
		var angle := randf_range(0.0, TAU)
		var spd := randf_range(35.0, 125.0)
		_particles.append({
			"pos": local_pos + Vector2(randf_range(-16.0, 16.0), randf_range(-16.0, 16.0)),
			"vel": Vector2(cos(angle), sin(angle)) * spd + Vector2(0.0, -70.0),
			"color": color.lightened(0.28),
			"size": randf_range(2.2, 4.6),
			"life": 0.0,
			"duration": randf_range(0.38, 0.68),
			"drag": 2.6,
			"gravity": -65.0,
			"shape": 1
		})


func spawn_floating_reaction(global_pos: Vector2, icon_name: String, label_text: String, color: Color) -> void:
	var pill := PanelContainer.new()
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_theme_stylebox_override(
		"panel",
		UITheme.make_box(Color(0.08, 0.11, 0.17, 0.94), 999, color, 1, 14, 7, 14, 0.42)
	)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 7)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_child(row)

	row.add_child(VectorIcon.new(icon_name, 18.0, color.lightened(0.2), 2.0))
	row.add_child(UITheme.make_label(label_text, 14, UITheme.TEXT_PRIMARY, HORIZONTAL_ALIGNMENT_LEFT, true))
	add_child(pill)

	await get_tree().process_frame
	var start_p := (global_pos - global_position) - pill.size * 0.5 + Vector2(randf_range(-24.0, 24.0), 0.0)
	pill.position = start_p
	pill.pivot_offset = pill.size * 0.5
	pill.scale = Vector2(0.5, 0.5)
	pill.modulate.a = 0.0

	var tw := create_tween().set_parallel(true)
	tw.tween_property(pill, "modulate:a", 1.0, 0.16)
	tw.tween_property(pill, "scale", Vector2.ONE, 0.28).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tw.tween_property(pill, "position:y", start_p.y - 115.0, 1.55).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.chain().tween_property(pill, "modulate:a", 0.0, 0.28)
	tw.chain().tween_callback(func() -> void:
		if is_instance_valid(pill):
			pill.queue_free()
	)


func emit_draw_wave(global_center: Vector2) -> void:
	var local_pos := global_center - global_position
	_rings.append({
		"pos": local_pos,
		"radius": 16.0,
		"max_radius": 175.0,
		"color": ThemeManager.color_x,
		"life": 0.0,
		"duration": 0.56,
		"width": 4.0
	})
	_rings.append({
		"pos": local_pos,
		"radius": 6.0,
		"max_radius": 140.0,
		"color": ThemeManager.color_o,
		"life": 0.0,
		"duration": 0.64,
		"width": 3.2
	})


func emit_coffee_sparkles(global_pos: Vector2) -> void:
	var local_pos := global_pos - global_position
	emit_screen_flash(UITheme.GOLD_BRIGHT, 0.20, 0.45)
	_rings.append({
		"pos": local_pos,
		"radius": 14.0,
		"max_radius": 185.0,
		"color": UITheme.GOLD_BRIGHT,
		"life": 0.0,
		"duration": 0.65,
		"width": 4.8
	})
	for i in range(44):
		var angle := randf_range(-PI * 0.96, -PI * 0.04) + randf_range(-0.32, 0.32)
		var spd := randf_range(115.0, 320.0)
		_particles.append({
			"pos": local_pos,
			"vel": Vector2(cos(angle), sin(angle)) * spd,
			"color": UITheme.GOLD_BRIGHT.lightened(randf_range(0.0, 0.45)),
			"size": randf_range(3.4, 7.2),
			"life": 0.0,
			"duration": randf_range(0.58, 1.15),
			"drag": 2.0,
			"gravity": 225.0,
			"shape": i % 2 + 1
		})


func _process(delta: float) -> void:
	if _particles.is_empty() and _rings.is_empty() and _flash_alpha <= 0.001:
		return

	for i in range(_rings.size() - 1, -1, -1):
		var r: Dictionary = _rings[i]
		r["life"] = float(r["life"]) + delta
		if float(r["life"]) >= float(r["duration"]):
			_rings.remove_at(i)

	for i in range(_particles.size() - 1, -1, -1):
		var p: Dictionary = _particles[i]
		p["life"] = float(p["life"]) + delta
		if float(p["life"]) >= float(p["duration"]):
			_particles.remove_at(i)
			continue
		var vel: Vector2 = p["vel"]
		vel.y += float(p["gravity"]) * delta
		vel = vel.lerp(Vector2.ZERO, clampf(float(p["drag"]) * delta, 0.0, 1.0))
		p["vel"] = vel
		p["pos"] = (p["pos"] as Vector2) + vel * delta

	queue_redraw()


func _draw() -> void:
	# Subtle celebratory screen flash overlay
	if _flash_alpha > 0.002:
		draw_rect(Rect2(Vector2.ZERO, size), Color(_flash_color.r, _flash_color.g, _flash_color.b, _flash_alpha))

	# Expanding luminous rings
	for r in _rings:
		var u := clampf(float(r["life"]) / float(r["duration"]), 0.0, 1.0)
		var eased := 1.0 - pow(1.0 - u, 3.0)
		var rad := lerpf(float(r["radius"]), float(r["max_radius"]), eased)
		var alpha := (1.0 - u) * 0.68
		var c: Color = r["color"]
		var w := float(r["width"]) * (1.0 - u * 0.55)
		draw_arc(r["pos"] as Vector2, rad, 0.0, TAU, 48, Color(c.r, c.g, c.b, alpha * 0.32), w * 2.8, true)
		draw_arc(r["pos"] as Vector2, rad, 0.0, TAU, 48, Color(c.r, c.g, c.b, alpha), w, true)

	# Multi-shape glowing particles (velocity streaks, diamonds, orbs)
	for p in _particles:
		var u := clampf(float(p["life"]) / float(p["duration"]), 0.0, 1.0)
		var alpha := 1.0 - (u * u)
		var sz := float(p["size"]) * (1.0 - u * 0.50)
		var c: Color = p["color"]
		var col := Color(c.r, c.g, c.b, alpha)
		var glow := Color(c.r, c.g, c.b, alpha * 0.28)
		var pos: Vector2 = p["pos"]
		var vel: Vector2 = p["vel"]
		var shape_type: int = int(p["shape"])

		if shape_type == 0 and vel.length() > 12.0:
			var tail := pos - vel.normalized() * clampf(vel.length() * 0.075, 5.0, 22.0)
			draw_line(tail, pos, glow, sz * 1.9, true)
			draw_line(tail, pos, col, sz * 0.85, true)
			draw_circle(pos, sz * 0.55, Color(1.0, 1.0, 1.0, alpha * 0.85))
		elif shape_type == 1:
			draw_circle(pos, sz * 2.1, glow)
			var pts := PackedVector2Array([
				pos + Vector2(0.0, -sz * 1.55),
				pos + Vector2(sz * 1.15, 0.0),
				pos + Vector2(0.0, sz * 1.55),
				pos + Vector2(-sz * 1.15, 0.0)
			])
			draw_colored_polygon(pts, col)
		else:
			draw_circle(pos, sz * 2.1, glow)
			draw_circle(pos, sz, col)
			draw_circle(pos, sz * 0.42, Color(1.0, 1.0, 1.0, alpha * 0.8))
