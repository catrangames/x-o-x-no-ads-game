class_name MarkRenderer
extends RefCounted


static func draw_mark(
	canvas: CanvasItem,
	mark: String,
	center: Vector2,
	radius: float,
	stroke: float,
	progress: float,
	skin_id: String,
	base_col: Color,
	bright_col: Color,
	glow_boost: float = 1.0,
	anim_time: float = 0.0
) -> void:
	if mark == "" or progress <= 0.001:
		return

	match skin_id:
		"prism":
			_draw_prism(canvas, mark, center, radius, stroke, progress, base_col, bright_col, glow_boost)
		"royal":
			_draw_royal(canvas, mark, center, radius, stroke, progress, base_col, bright_col, glow_boost)
		"pulse":
			_draw_pulse(canvas, mark, center, radius, stroke, progress, base_col, bright_col, glow_boost, anim_time)
		"grandmaster":
			_draw_grandmaster(canvas, mark, center, radius, stroke, progress, base_col, bright_col, glow_boost, anim_time)
		_:
			_draw_neon(canvas, mark, center, radius, stroke, progress, base_col, bright_col, glow_boost)


static func _draw_neon(c: CanvasItem, mark: String, center: Vector2, r: float, w: float, prog: float, col: Color, bright: Color, boost: float) -> void:
	if mark == "X":
		var p1 := clampf(prog * 2.0, 0.0, 1.0)
		var p2 := clampf((prog - 0.5) * 2.0, 0.0, 1.0)
		var a0 := center + Vector2(-r, -r)
		var a1 := a0.lerp(center + Vector2(r, r), p1)
		_neon_seg(c, a0, a1, col, bright, w, boost)
		if p2 > 0.0:
			var b0 := center + Vector2(r, -r)
			var b1 := b0.lerp(center + Vector2(-r, r), p2)
			_neon_seg(c, b0, b1, col, bright, w, boost)
	elif mark == "O":
		var sa := -PI * 0.5
		var ea := sa + TAU * prog
		var segs := maxi(16, int(52 * prog))
		c.draw_arc(center, r, sa, ea, segs, Color(col.r, col.g, col.b, 0.18 * boost), w * 2.6, true)
		c.draw_arc(center, r, sa, ea, segs, Color(col.r, col.g, col.b, 0.36 * boost), w * 1.65, true)
		c.draw_arc(center, r, sa, ea, segs, col, w, true)
		c.draw_arc(center, r, sa, ea, segs, bright.lightened(0.35), w * 0.32, true)


static func _draw_prism(c: CanvasItem, mark: String, center: Vector2, r: float, w: float, prog: float, col: Color, bright: Color, boost: float) -> void:
	var offset := maxf(2.2, w * 0.42)
	var thin := maxf(1.8, w * 0.34)
	if mark == "X":
		var p1 := clampf(prog * 2.0, 0.0, 1.0)
		var p2 := clampf((prog - 0.5) * 2.0, 0.0, 1.0)
		var a0 := center + Vector2(-r, -r)
		var a1 := a0.lerp(center + Vector2(r, r), p1)
		var n1 := Vector2(-0.707, 0.707) * offset
		c.draw_line(a0, a1, Color(col.r, col.g, col.b, 0.22 * boost), w * 2.1, true)
		c.draw_line(a0 + n1, a1 + n1, bright, thin, true)
		c.draw_line(a0 - n1, a1 - n1, col, thin, true)
		_diamond(c, a0, thin * 1.5, bright)
		_diamond(c, a1, thin * 1.5, bright)
		if p2 > 0.0:
			var b0 := center + Vector2(r, -r)
			var b1 := b0.lerp(center + Vector2(-r, r), p2)
			var n2 := Vector2(0.707, 0.707) * offset
			c.draw_line(b0, b1, Color(col.r, col.g, col.b, 0.22 * boost), w * 2.1, true)
			c.draw_line(b0 + n2, b1 + n2, bright, thin, true)
			c.draw_line(b0 - n2, b1 - n2, col, thin, true)
			_diamond(c, b0, thin * 1.5, bright)
			_diamond(c, b1, thin * 1.5, bright)
	elif mark == "O":
		var sa := -PI * 0.5
		var ea := sa + TAU * prog
		var segs := maxi(16, int(52 * prog))
		c.draw_arc(center, r, sa, ea, segs, Color(col.r, col.g, col.b, 0.20 * boost), w * 2.2, true)
		c.draw_arc(center, r + offset * 0.85, sa, ea, segs, bright, thin, true)
		c.draw_arc(center, maxf(2.0, r - offset * 0.85), sa, ea, segs, col, thin, true)


static func _draw_royal(c: CanvasItem, mark: String, center: Vector2, r: float, w: float, prog: float, col: Color, bright: Color, boost: float) -> void:
	var gold := UITheme.GOLD_BRIGHT
	_draw_neon(c, mark, center, r, w, prog, col, gold, boost)
	if mark == "X":
		if prog > 0.45:
			_diamond(c, center + Vector2(-r, -r), w * 0.65, gold)
			_diamond(c, center + Vector2(r, r), w * 0.65, gold)
		if prog > 0.90:
			_diamond(c, center + Vector2(r, -r), w * 0.65, gold)
			_diamond(c, center + Vector2(-r, r), w * 0.65, gold)
			_diamond(c, center, w * 0.78, Color.WHITE)
	elif mark == "O":
		var sa := -PI * 0.5
		var ea := sa + TAU * prog
		c.draw_arc(center, r, sa, ea, maxi(16, int(48 * prog)), Color(gold.r, gold.g, gold.b, 0.85), maxf(1.6, w * 0.26), true)
		if prog > 0.85:
			for k in range(4):
				var a := float(k) * PI * 0.5
				_diamond(c, center + Vector2(cos(a), sin(a)) * r, w * 0.52, gold)


static func _draw_pulse(c: CanvasItem, mark: String, center: Vector2, r: float, w: float, prog: float, col: Color, bright: Color, boost: float, t: float) -> void:
	var wave := 1.0 + sin(t * 4.5) * 0.25
	_draw_neon(c, mark, center, r, w * 0.95, prog, col, Color.WHITE, boost * 1.25 * wave)
	if prog >= 0.95:
		for k in range(3):
			var a := t * 2.6 + float(k) * (TAU / 3.0)
			var orb_p := center + Vector2(cos(a), sin(a)) * (r * 1.22)
			c.draw_circle(orb_p, maxf(3.0, w * 0.62), Color(col.r, col.g, col.b, 0.35))
			c.draw_circle(orb_p, maxf(1.5, w * 0.26), bright.lightened(0.4))


static func _draw_grandmaster(c: CanvasItem, mark: String, center: Vector2, r: float, w: float, prog: float, col: Color, bright: Color, boost: float, t: float) -> void:
	var gold := UITheme.GOLD_BRIGHT
	# Celestial double outer aura + orbiting crown ticks
	if prog > 0.5:
		var a_fade := clampf((prog - 0.5) * 2.0, 0.0, 1.0)
		var halo_r := r * 1.32
		c.draw_arc(center, halo_r, t * 0.9, t * 0.9 + PI * 0.65, 20, Color(gold.r, gold.g, gold.b, 0.45 * a_fade), maxf(1.3, w * 0.18), true)
		c.draw_arc(center, halo_r, t * 0.9 + PI, t * 0.9 + PI * 1.65, 20, Color(bright.r, bright.g, bright.b, 0.45 * a_fade), maxf(1.3, w * 0.18), true)

	_draw_neon(c, mark, center, r, w * 1.04, prog, col, Color.WHITE, boost * 1.35)
	if mark == "X" and prog >= 0.92:
		_star4(c, center, w * 1.15, gold)
		_star4(c, center, w * 0.58, Color.WHITE)
	elif mark == "O" and prog >= 0.92:
		var gp := center + Vector2(cos(t * 2.2), sin(t * 2.2)) * r
		_star4(c, gp, w * 0.95, gold)
		c.draw_circle(gp, maxf(1.6, w * 0.30), Color.WHITE)


static func _neon_seg(c: CanvasItem, p0: Vector2, p1: Vector2, col: Color, bright: Color, w: float, boost: float) -> void:
	c.draw_line(p0, p1, Color(col.r, col.g, col.b, 0.18 * boost), w * 2.6, true)
	c.draw_line(p0, p1, Color(col.r, col.g, col.b, 0.36 * boost), w * 1.65, true)
	c.draw_line(p0, p1, col, w, true)
	c.draw_circle(p0, w * 0.48, col)
	c.draw_circle(p1, w * 0.48, col)
	c.draw_line(p0, p1, bright.lightened(0.35), w * 0.32, true)


static func _diamond(c: CanvasItem, pos: Vector2, sz: float, col: Color) -> void:
	var pts := PackedVector2Array([
		pos + Vector2(0.0, -sz),
		pos + Vector2(sz, 0.0),
		pos + Vector2(0.0, sz),
		pos + Vector2(-sz, 0.0)
	])
	c.draw_colored_polygon(pts, col)


static func _star4(c: CanvasItem, pos: Vector2, sz: float, col: Color) -> void:
	var inner := sz * 0.32
	var pts := PackedVector2Array([
		pos + Vector2(0.0, -sz),
		pos + Vector2(inner, -inner),
		pos + Vector2(sz, 0.0),
		pos + Vector2(inner, inner),
		pos + Vector2(0.0, sz),
		pos + Vector2(-inner, inner),
		pos + Vector2(-sz, 0.0),
		pos + Vector2(-inner, -inner)
	])
	c.draw_colored_polygon(pts, col)
