class_name VectorIcon
extends Control

var icon_name: String = "star"
var icon_color: Color = Color.WHITE
var stroke_width: float = 2.0
var glow_enabled: bool = true


func _init(p_name: String = "star", p_size: float = 20.0, p_color: Color = Color.WHITE, p_stroke: float = 2.0) -> void:
	icon_name = p_name
	icon_color = p_color
	stroke_width = p_stroke
	custom_minimum_size = Vector2(p_size, p_size)
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_icon(p_name: String, p_color: Color = icon_color) -> void:
	icon_name = p_name
	icon_color = p_color
	queue_redraw()


func set_color(p_color: Color) -> void:
	icon_color = p_color
	queue_redraw()


func _draw() -> void:
	var c := size * 0.5
	var s := minf(size.x, size.y) * 0.42
	var col := icon_color
	var w := stroke_width

	match icon_name:
		"back":
			_line(c + Vector2(s * 0.45, -s * 0.72), c + Vector2(-s * 0.35, 0.0), col, w)
			_line(c + Vector2(-s * 0.35, 0.0), c + Vector2(s * 0.45, s * 0.72), col, w)

		"close":
			var d := s * 0.62
			_line(c + Vector2(-d, -d), c + Vector2(d, d), col, w)
			_line(c + Vector2(d, -d), c + Vector2(-d, d), col, w)

		"sound_on":
			var poly := PackedVector2Array([
				c + Vector2(-s * 0.85, -s * 0.30),
				c + Vector2(-s * 0.38, -s * 0.30),
				c + Vector2(s * 0.12, -s * 0.72),
				c + Vector2(s * 0.12, s * 0.72),
				c + Vector2(-s * 0.38, s * 0.30),
				c + Vector2(-s * 0.85, s * 0.30)
			])
			draw_colored_polygon(poly, col)
			_arc(c + Vector2(s * 0.22, 0.0), s * 0.42, -0.78, 0.78, col, w * 0.9)
			_arc(c + Vector2(s * 0.22, 0.0), s * 0.78, -0.82, 0.82, col, w * 0.9)

		"sound_off":
			var dim := Color(col.r, col.g, col.b, 0.55)
			var poly := PackedVector2Array([
				c + Vector2(-s * 0.85, -s * 0.30),
				c + Vector2(-s * 0.38, -s * 0.30),
				c + Vector2(s * 0.12, -s * 0.72),
				c + Vector2(s * 0.12, s * 0.72),
				c + Vector2(-s * 0.38, s * 0.30),
				c + Vector2(-s * 0.85, s * 0.30)
			])
			draw_colored_polygon(poly, dim)
			_line(c + Vector2(s * 0.30, -s * 0.35), c + Vector2(s * 0.85, s * 0.35), col, w)
			_line(c + Vector2(s * 0.85, -s * 0.35), c + Vector2(s * 0.30, s * 0.35), col, w)

		"music_on":
			_line(c + Vector2(-s * 0.58, s * 0.48), c + Vector2(-s * 0.58, -s * 0.15), col, w * 1.1)
			_line(c + Vector2(0.0, s * 0.62), c + Vector2(0.0, -s * 0.65), col, w * 1.1)
			_line(c + Vector2(s * 0.58, s * 0.48), c + Vector2(s * 0.58, -s * 0.32), col, w * 1.1)

		"music_off":
			var dim := Color(col.r, col.g, col.b, 0.42)
			_line(c + Vector2(-s * 0.58, s * 0.42), c + Vector2(-s * 0.58, -s * 0.15), dim, w)
			_line(c + Vector2(0.0, s * 0.55), c + Vector2(0.0, -s * 0.55), dim, w)
			_line(c + Vector2(s * 0.58, s * 0.42), c + Vector2(s * 0.58, -s * 0.25), dim, w)
			_line(c + Vector2(-s * 0.78, -s * 0.68), c + Vector2(s * 0.78, s * 0.68), col, w)

		"coffee":
			# Artisan cup body
			var cup := PackedVector2Array([
				c + Vector2(-s * 0.65, -s * 0.18),
				c + Vector2(s * 0.42, -s * 0.18),
				c + Vector2(s * 0.30, s * 0.68),
				c + Vector2(-s * 0.53, s * 0.68)
			])
			draw_colored_polygon(cup, Color(col.r, col.g, col.b, 0.26))
			for i in range(4):
				_line(cup[i], cup[(i + 1) % 4], col, w * 0.92)
			# Cup handle
			_arc(c + Vector2(s * 0.42, s * 0.20), s * 0.32, -PI * 0.5, PI * 0.5, col, w * 0.9)
			# Saucer base
			_line(c + Vector2(-s * 0.78, s * 0.88), c + Vector2(s * 0.62, s * 0.88), col, w * 0.95)
			# Rising steam lines
			_line(c + Vector2(-s * 0.32, -s * 0.42), c + Vector2(-s * 0.22, -s * 0.84), col, w * 0.82)
			_line(c + Vector2(s * 0.08, -s * 0.42), c + Vector2(s * 0.18, -s * 0.84), col, w * 0.82)

		"star":
			var pts := PackedVector2Array()
			for i in range(8):
				var a := float(i) * PI * 0.25 - PI * 0.5
				var rad := s * 0.95 if (i % 2 == 0) else s * 0.34
				pts.append(c + Vector2(cos(a), sin(a)) * rad)
			if glow_enabled:
				draw_circle(c, s * 0.9, Color(col.r, col.g, col.b, 0.20))
			draw_colored_polygon(pts, col)

		"palette":
			var cx: Color = ThemeManager.color_x
			var co: Color = ThemeManager.color_o
			var cn: Color = ThemeManager.color_nebula
			draw_circle(c + Vector2(-s * 0.40, s * 0.26), s * 0.42, cx)
			draw_circle(c + Vector2(s * 0.40, s * 0.26), s * 0.42, co)
			draw_circle(c + Vector2(0.0, -s * 0.36), s * 0.42, cn)
			_arc(c, s * 0.92, 0.0, TAU, Color(1.0, 1.0, 1.0, 0.28), 1.2)

		"offline":
			# Sharp geometric lightning bolt
			var pts := PackedVector2Array([
				c + Vector2(s * 0.18, -s * 0.95),
				c + Vector2(-s * 0.62, s * 0.08),
				c + Vector2(-s * 0.02, s * 0.08),
				c + Vector2(-s * 0.22, s * 0.95),
				c + Vector2(s * 0.62, -s * 0.10),
				c + Vector2(s * 0.04, -s * 0.10)
			])
			if glow_enabled:
				draw_circle(c, s * 0.95, Color(col.r, col.g, col.b, 0.20))
			draw_colored_polygon(pts, col)

		"online":
			# Signal waves + core node
			draw_circle(c + Vector2(0.0, s * 0.45), s * 0.24, col)
			_arc(c + Vector2(0.0, s * 0.45), s * 0.65, -PI * 0.80, -PI * 0.20, col, w)
			_arc(c + Vector2(0.0, s * 0.45), s * 1.12, -PI * 0.82, -PI * 0.18, col, w)

		"classic":
			var d := s * 0.34
			var ext := s * 0.85
			_line(c + Vector2(-d, -ext), c + Vector2(-d, ext), col, w)
			_line(c + Vector2(d, -ext), c + Vector2(d, ext), col, w)
			_line(c + Vector2(-ext, -d), c + Vector2(ext, -d), col, w)
			_line(c + Vector2(-ext, d), c + Vector2(ext, d), col, w)

		"infinity":
			var r := s * 0.44
			_arc(c + Vector2(-r, 0.0), r, 0.0, TAU, col, w)
			_arc(c + Vector2(r, 0.0), r, 0.0, TAU, col, w)

		"copy":
			var r1 := Rect2(c + Vector2(-s * 0.68, -s * 0.42), Vector2(s * 0.95, s * 1.12))
			var r2 := Rect2(c + Vector2(-s * 0.26, -s * 0.78), Vector2(s * 0.95, s * 1.12))
			draw_rect(r2, col, false, w * 0.9)
			draw_rect(r1, Color(col.r, col.g, col.b, 0.18), true)
			draw_rect(r1, col, false, w * 0.95)

		"check":
			_line(c + Vector2(-s * 0.68, s * 0.05), c + Vector2(-s * 0.15, s * 0.60), col, w * 1.15)
			_line(c + Vector2(-s * 0.15, s * 0.60), c + Vector2(s * 0.75, -s * 0.55), col, w * 1.15)

		"reset":
			_arc(c, s * 0.68, -PI * 0.25, PI * 1.38, col, w)
			var tip := c + Vector2(cos(-PI * 0.25), sin(-PI * 0.25)) * (s * 0.68)
			_line(tip, tip + Vector2(-s * 0.36, -s * 0.08), col, w)
			_line(tip, tip + Vector2(s * 0.04, -s * 0.36), col, w)

		"flame":
			var pts := PackedVector2Array([
				c + Vector2(0.0, -s * 0.95),
				c + Vector2(s * 0.62, s * 0.12),
				c + Vector2(s * 0.38, s * 0.85),
				c + Vector2(0.0, s * 0.52),
				c + Vector2(-s * 0.38, s * 0.85),
				c + Vector2(-s * 0.62, s * 0.12)
			])
			if glow_enabled:
				draw_circle(c, s * 0.9, Color(col.r, col.g, col.b, 0.22))
			draw_colored_polygon(pts, col)

		"react_clap":
			# Twin burst rays + crisp circle applause emblem
			draw_circle(c, s * 0.36, col)
			for i in range(6):
				var a := float(i) * TAU / 6.0
				_line(c + Vector2(cos(a), sin(a)) * (s * 0.56), c + Vector2(cos(a), sin(a)) * (s * 0.92), col, w * 0.9)

		"react_fire":
			var pts := PackedVector2Array([
				c + Vector2(0.0, -s * 0.95),
				c + Vector2(s * 0.64, s * 0.14),
				c + Vector2(s * 0.34, s * 0.88),
				c + Vector2(0.0, s * 0.50),
				c + Vector2(-s * 0.34, s * 0.88),
				c + Vector2(-s * 0.64, s * 0.14)
			])
			draw_colored_polygon(pts, col)

		"react_laugh":
			_arc(c, s * 0.82, 0.0, TAU, col, w * 0.95)
			_arc(c + Vector2(0.0, s * 0.06), s * 0.44, 0.2, PI - 0.2, col, w)
			draw_circle(c + Vector2(-s * 0.28, -s * 0.22), s * 0.11, col)
			draw_circle(c + Vector2(s * 0.28, -s * 0.22), s * 0.11, col)

		"react_gg":
			# Crown / Trophy emblem for GG!
			var pts := PackedVector2Array([
				c + Vector2(-s * 0.78, s * 0.62),
				c + Vector2(-s * 0.82, -s * 0.40),
				c + Vector2(-s * 0.30, s * 0.08),
				c + Vector2(0.0, -s * 0.72),
				c + Vector2(s * 0.30, s * 0.08),
				c + Vector2(s * 0.82, -s * 0.40),
				c + Vector2(s * 0.78, s * 0.62)
			])
			draw_colored_polygon(pts, col)


func _line(p0: Vector2, p1: Vector2, col: Color, w: float) -> void:
	if glow_enabled:
		draw_line(p0, p1, Color(col.r, col.g, col.b, 0.24), w * 2.4, true)
	draw_line(p0, p1, col, w, true)


func _arc(center: Vector2, rad: float, a0: float, a1: float, col: Color, w: float) -> void:
	if glow_enabled:
		draw_arc(center, rad, a0, a1, 28, Color(col.r, col.g, col.b, 0.22), w * 2.4, true)
	draw_arc(center, rad, a0, a1, 28, col, w, true)
