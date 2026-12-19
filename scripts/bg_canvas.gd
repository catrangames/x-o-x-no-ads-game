class_name AmbientBackground
extends Control

const BG_SHADER_PATH := "res://shaders/ambient_bg.gdshader"

var _shader_rect: ColorRect
var _shader_mat: ShaderMaterial
var _mood_color: Color = UITheme.COLOR_X
var _mood_strength: float = 0.45
var _energy_boost: float = 0.0
var _mood_tween: Tween
var _energy_tween: Tween
var _time: float = 0.0

var _motes: Array[Dictionary] = []
var _stars: Array[Dictionary] = []
var _trail: Array[Dictionary] = []
var _last_pointer: Vector2 = Vector2(-9999.0, -9999.0)


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_shader_rect = ColorRect.new()
	_shader_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shader_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shader_rect.color = UITheme.BG_DARK

	var shader: Shader = load(BG_SHADER_PATH)
	if shader != null:
		_shader_mat = ShaderMaterial.new()
		_shader_mat.shader = shader
		_shader_rect.material = _shader_mat
	add_child(_shader_rect)

	_apply_theme_palette()
	ThemeManager.palette_changed.connect(func(_pid: String) -> void:
		_apply_theme_palette()
	)
	_seed_layers()


func _apply_theme_palette() -> void:
	if _shader_mat != null:
		_shader_mat.set_shader_parameter("base_color", ThemeManager.bg_dark)
		_shader_mat.set_shader_parameter("orb_primary", ThemeManager.color_x)
		_shader_mat.set_shader_parameter("orb_secondary", ThemeManager.color_o)
		_shader_mat.set_shader_parameter("orb_violet", ThemeManager.color_nebula)
		_shader_mat.set_shader_parameter("accent_tint", _mood_color)
		_shader_mat.set_shader_parameter("accent_strength", _mood_strength)
		_shader_mat.set_shader_parameter("energy_boost", _energy_boost)
	var palette := [ThemeManager.color_x_bright, ThemeManager.color_o_bright, ThemeManager.color_nebula.lightened(0.3), UITheme.GOLD_BRIGHT]
	for i in range(_stars.size()):
		_stars[i]["color"] = palette[i % palette.size()]


func set_mood(target_color: Color, target_strength: float = 0.50) -> void:
	if _shader_mat == null:
		return
	if _mood_tween and _mood_tween.is_valid():
		_mood_tween.kill()
	_mood_tween = create_tween().set_parallel(true).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	_mood_tween.tween_method(_set_tint, _mood_color, target_color, 0.55)
	_mood_tween.tween_method(_set_strength, _mood_strength, target_strength, 0.55)


func pulse_energy(peak: float = 0.85, duration: float = 0.75) -> void:
	if _shader_mat == null:
		return
	if _energy_tween and _energy_tween.is_valid():
		_energy_tween.kill()
	_energy_tween = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_energy_tween.tween_method(_set_energy, peak, 0.0, duration)


func _set_tint(c: Color) -> void:
	_mood_color = c
	if _shader_mat != null:
		_shader_mat.set_shader_parameter("accent_tint", c)


func _set_strength(s: float) -> void:
	_mood_strength = s
	if _shader_mat != null:
		_shader_mat.set_shader_parameter("accent_strength", s)


func _set_energy(e: float) -> void:
	_energy_boost = e
	if _shader_mat != null:
		_shader_mat.set_shader_parameter("energy_boost", e)


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		_push_trail_point(mm.position)
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		_push_trail_point(sd.position)


func _push_trail_point(pos: Vector2) -> void:
	if _last_pointer.distance_to(pos) < 8.0:
		return
	_last_pointer = pos
	_trail.append({
		"pos": pos - global_position,
		"life": 0.0,
		"duration": 0.36,
		"color": _mood_color.lightened(0.25)
	})
	if _trail.size() > 26:
		_trail.remove_at(0)


func _seed_layers() -> void:
	_motes.clear()
	for i in range(14):
		_motes.append({
			"nx": randf(),
			"ny": randf(),
			"vy": randf_range(-0.022, -0.008),
			"vx": randf_range(-0.007, 0.007),
			"rot": randf_range(0.0, TAU),
			"vrot": randf_range(-0.32, 0.32),
			"size": randf_range(11.0, 28.0),
			"is_x": (i % 2 == 0),
			"alpha": randf_range(0.045, 0.095)
		})

	_stars.clear()
	var palette := [ThemeManager.color_x_bright, ThemeManager.color_o_bright, ThemeManager.color_nebula.lightened(0.3), UITheme.GOLD_BRIGHT]
	for i in range(38):
		_stars.append({
			"nx": randf(),
			"ny": randf(),
			"vy": randf_range(-0.032, -0.007),
			"vx": randf_range(-0.006, 0.006),
			"phase": randf_range(0.0, TAU),
			"speed": randf_range(1.6, 4.2),
			"radius": randf_range(1.1, 2.8),
			"color": palette[i % palette.size()]
		})


func _process(delta: float) -> void:
	_time += delta
	for m in _motes:
		m["nx"] = wrapf(float(m["nx"]) + float(m["vx"]) * delta, -0.08, 1.08)
		m["ny"] = wrapf(float(m["ny"]) + float(m["vy"]) * delta, -0.08, 1.08)
		m["rot"] = float(m["rot"]) + float(m["vrot"]) * delta

	for s in _stars:
		s["nx"] = wrapf(float(s["nx"]) + float(s["vx"]) * delta, -0.03, 1.03)
		s["ny"] = wrapf(float(s["ny"]) + float(s["vy"]) * delta, -0.03, 1.03)

	for i in range(_trail.size() - 1, -1, -1):
		var tp: Dictionary = _trail[i]
		tp["life"] = float(tp["life"]) + delta
		if float(tp["life"]) >= float(tp["duration"]):
			_trail.remove_at(i)

	queue_redraw()


func _draw() -> void:
	if size.x <= 1.0 or size.y <= 1.0:
		return

	# 1. Twinkling stardust embers
	for s in _stars:
		var pos := Vector2(float(s["nx"]) * size.x, float(s["ny"]) * size.y)
		var twinkle := 0.35 + 0.65 * (0.5 + 0.5 * sin(_time * float(s["speed"]) + float(s["phase"])))
		var r: float = float(s["radius"])
		var c: Color = s["color"]
		draw_circle(pos, r * 3.2, Color(c.r, c.g, c.b, 0.09 * twinkle))
		draw_circle(pos, r, Color(c.r, c.g, c.b, 0.42 * twinkle))

	# 2. Floating crystal X & O silhouettes with soft bloom
	for m in _motes:
		var pos := Vector2(float(m["nx"]) * size.x, float(m["ny"]) * size.y)
		var r: float = float(m["size"])
		var rot: float = float(m["rot"])
		var alpha: float = float(m["alpha"])
		var is_x: bool = bool(m["is_x"])

		if is_x:
			var cx: Color = ThemeManager.color_x
			var glow := Color(cx.r, cx.g, cx.b, alpha * 0.42)
			var col := Color(cx.r, cx.g, cx.b, alpha)
			var d1 := Vector2(cos(rot), sin(rot)) * r
			var d2 := Vector2(-sin(rot), cos(rot)) * r
			draw_line(pos - d1, pos + d1, glow, 7.5, true)
			draw_line(pos - d2, pos + d2, glow, 7.5, true)
			draw_line(pos - d1, pos + d1, col, 2.4, true)
			draw_line(pos - d2, pos + d2, col, 2.4, true)
		else:
			var co: Color = ThemeManager.color_o
			var glow_o := Color(co.r, co.g, co.b, alpha * 0.42)
			var col_o := Color(co.r, co.g, co.b, alpha)
			draw_arc(pos, r * 0.85, 0.0, TAU, 28, glow_o, 7.5, true)
			draw_arc(pos, r * 0.85, 0.0, TAU, 28, col_o, 2.4, true)

	# 3. Interactive luminous pointer trail ribbon
	if _trail.size() >= 2:
		for i in range(1, _trail.size()):
			var prev: Dictionary = _trail[i - 1]
			var curr: Dictionary = _trail[i]
			var u := 1.0 - clampf(float(curr["life"]) / float(curr["duration"]), 0.0, 1.0)
			if u <= 0.01:
				continue
			var p0: Vector2 = prev["pos"]
			var p1: Vector2 = curr["pos"]
			var tc: Color = curr["color"]
			draw_line(p0, p1, Color(tc.r, tc.g, tc.b, u * 0.14), 14.0 * u, true)
			draw_line(p0, p1, Color(tc.r, tc.g, tc.b, u * 0.45), 4.0 * u, true)
			draw_circle(p1, 2.2 * u, Color(1.0, 1.0, 1.0, u * 0.55))
