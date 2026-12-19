class_name LogoHero
extends Control

var _draw_prog: float = 0.0
var _pulse_time: float = 0.0
var _intro_tween: Tween


func _init() -> void:
	custom_minimum_size = Vector2(320, 134)
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	play_intro()


func play_intro() -> void:
	if _intro_tween and _intro_tween.is_valid():
		_intro_tween.kill()
	_draw_prog = 0.0
	_intro_tween = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_intro_tween.tween_method(_set_prog, 0.0, 1.0, 0.82)


func _set_prog(val: float) -> void:
	_draw_prog = val
	queue_redraw()


func _process(delta: float) -> void:
	_pulse_time += delta
	queue_redraw()


func _draw() -> void:
	var float_y := sin(_pulse_time * 1.9) * 3.5
	var center := Vector2(size.x * 0.5, size.y * 0.5 + float_y)
	var spacing := 86.0
	var r := 25.0
	var glow_breath := 0.88 + sin(_pulse_time * 2.5) * 0.16
	var intro_alpha := clampf(_draw_prog * 1.4, 0.0, 1.0)

	var cx: Color = ThemeManager.color_x
	var cx_b: Color = ThemeManager.color_x_bright
	var co: Color = ThemeManager.color_o
	var co_b: Color = ThemeManager.color_o_bright
	var cn: Color = ThemeManager.color_nebula

	# 1. Soft wide atmospheric bloom behind emblem
	draw_circle(center + Vector2(-spacing * 0.65, 0.0), 58.0, Color(cx.r, cx.g, cx.b, 0.09 * intro_alpha * glow_breath))
	draw_circle(center, 66.0, Color(co.r, co.g, co.b, 0.09 * intro_alpha * glow_breath))
	draw_circle(center + Vector2(spacing * 0.65, 0.0), 58.0, Color(cx.r, cx.g, cx.b, 0.09 * intro_alpha * glow_breath))

	# 2. Counter-rotating orbital light arcs around the central O
	if _draw_prog > 0.15:
		var orbit_a := clampf((_draw_prog - 0.15) / 0.5, 0.0, 1.0)
		var rot1 := _pulse_time * 0.9
		var rot2 := -_pulse_time * 1.25
		var or1 := 48.0
		var or2 := 57.0

		draw_arc(center, or1, rot1, rot1 + PI * 0.65, 32, Color(cx.r, cx.g, cx.b, 0.38 * orbit_a), 2.0, true)
		draw_arc(center, or1, rot1 + PI, rot1 + PI * 1.55, 32, Color(co.r, co.g, co.b, 0.34 * orbit_a), 2.0, true)

		draw_arc(center, or2, rot2, rot2 + PI * 0.42, 24, Color(UITheme.GOLD_BRIGHT.r, UITheme.GOLD_BRIGHT.g, UITheme.GOLD_BRIGHT.b, 0.30 * orbit_a), 1.5, true)
		draw_arc(center, or2, rot2 + PI, rot2 + PI * 1.38, 24, Color(cn.r, cn.g, cn.b, 0.32 * orbit_a), 1.5, true)

		# Orbiting luminous star beads
		var bead1 := center + Vector2(cos(rot1), sin(rot1)) * or1
		var bead2 := center + Vector2(cos(rot2), sin(rot2)) * or2
		draw_circle(bead1, 6.5, Color(cx.r, cx.g, cx.b, 0.32 * orbit_a))
		draw_circle(bead1, 2.6, Color(1.0, 1.0, 1.0, 0.92 * orbit_a))
		draw_circle(bead2, 5.5, Color(UITheme.GOLD_BRIGHT.r, UITheme.GOLD_BRIGHT.g, UITheme.GOLD_BRIGHT.b, 0.35 * orbit_a))
		draw_circle(bead2, 2.2, Color(1.0, 1.0, 1.0, 0.88 * orbit_a))

	# 3. Delicate luxury geometric side accents
	if _draw_prog > 0.4:
		var wing_a := clampf((_draw_prog - 0.4) / 0.45, 0.0, 1.0) * 0.45
		var wing_col := Color(0.75, 0.85, 1.0, wing_a)
		draw_line(center + Vector2(-148.0, 0.0), center + Vector2(-124.0, 0.0), wing_col, 1.5, true)
		draw_line(center + Vector2(124.0, 0.0), center + Vector2(148.0, 0.0), wing_col, 1.5, true)
		_draw_diamond(center + Vector2(-150.0, 0.0), 3.2, Color(cx_b.r, cx_b.g, cx_b.b, wing_a * 1.8))
		_draw_diamond(center + Vector2(150.0, 0.0), 3.2, Color(co_b.r, co_b.g, co_b.b, wing_a * 1.8))

	# 4. Animated multi-pass neon-chrome X · O · X
	var p_x1 := clampf(_draw_prog * 2.2, 0.0, 1.0)
	var p_o := clampf((_draw_prog - 0.20) * 2.2, 0.0, 1.0)
	var p_x2 := clampf((_draw_prog - 0.40) * 2.2, 0.0, 1.0)

	_draw_neon_x(center + Vector2(-spacing, 0.0), r, p_x1, cx, glow_breath)
	_draw_neon_o(center, r * 1.05, p_o, co, glow_breath)
	_draw_neon_x(center + Vector2(spacing, 0.0), r, p_x2, cx, glow_breath)

	# 5. Live traveling glint spark racing along the central O
	if _draw_prog >= 0.98:
		var glint_a := _pulse_time * 2.2
		var gp := center + Vector2(cos(glint_a), sin(glint_a)) * (r * 1.05)
		draw_circle(gp, 9.0, Color(co_b.r, co_b.g, co_b.b, 0.35))
		draw_circle(gp, 3.2, Color(1.0, 1.0, 1.0, 0.95))

	# Glowing diamond separators
	if _draw_prog > 0.65:
		var dot_a := clampf((_draw_prog - 0.65) / 0.35, 0.0, 1.0) * 0.72
		var d_col := Color(UITheme.GOLD_BRIGHT.r, UITheme.GOLD_BRIGHT.g, UITheme.GOLD_BRIGHT.b, dot_a)
		_draw_diamond(center + Vector2(-spacing * 0.5, 0.0), 3.4, d_col)
		_draw_diamond(center + Vector2(spacing * 0.5, 0.0), 3.4, d_col)


func _draw_diamond(pos: Vector2, sz: float, col: Color) -> void:
	var pts := PackedVector2Array([
		pos + Vector2(0.0, -sz),
		pos + Vector2(sz, 0.0),
		pos + Vector2(0.0, sz),
		pos + Vector2(-sz, 0.0)
	])
	draw_colored_polygon(pts, col)


func _draw_neon_x(center: Vector2, r: float, progress: float, col: Color, breath: float) -> void:
	if progress <= 0.001:
		return
	var p1 := clampf(progress * 2.0, 0.0, 1.0)
	var p2 := clampf((progress - 0.5) * 2.0, 0.0, 1.0)

	var a0 := center + Vector2(-r, -r)
	var a1 := a0.lerp(center + Vector2(r, r), p1)
	_draw_glow_segment(a0, a1, col, 8.2, breath)

	if p2 > 0.0:
		var b0 := center + Vector2(r, -r)
		var b1 := b0.lerp(center + Vector2(-r, r), p2)
		_draw_glow_segment(b0, b1, col, 8.2, breath)


func _draw_neon_o(center: Vector2, r: float, progress: float, col: Color, breath: float) -> void:
	if progress <= 0.001:
		return
	var start_a := -PI * 0.5
	var end_a := start_a + TAU * progress
	var segs := maxi(20, int(56 * progress))

	draw_arc(center, r, start_a, end_a, segs, Color(col.r, col.g, col.b, 0.16 * breath), 24.0, true)
	draw_arc(center, r, start_a, end_a, segs, Color(col.r, col.g, col.b, 0.36 * breath), 14.5, true)
	draw_arc(center, r, start_a, end_a, segs, col, 8.0, true)
	draw_arc(center, r, start_a, end_a, segs, Color(1.0, 0.92, 0.95, 0.92), 2.5, true)


func _draw_glow_segment(p0: Vector2, p1: Vector2, col: Color, width: float, breath: float) -> void:
	draw_line(p0, p1, Color(col.r, col.g, col.b, 0.16 * breath), width * 2.9, true)
	draw_line(p0, p1, Color(col.r, col.g, col.b, 0.36 * breath), width * 1.75, true)
	draw_line(p0, p1, col, width, true)
	draw_circle(p0, width * 0.49, col)
	draw_circle(p1, width * 0.49, col)
	draw_line(p0, p1, Color(0.92, 0.98, 1.0, 0.92), width * 0.30, true)
