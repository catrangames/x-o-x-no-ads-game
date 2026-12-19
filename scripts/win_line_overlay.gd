class_name WinLineOverlay
extends Control

var _from_pos: Vector2 = Vector2.ZERO
var _to_pos: Vector2 = Vector2.ZERO
var _color: Color = UITheme.COLOR_X
var _progress: float = 0.0
var _pulse: float = 0.0
var _active: bool = false
var _tween: Tween


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func clear_line() -> void:
	if _tween and _tween.is_valid():
		_tween.kill()
	_active = false
	_progress = 0.0
	_pulse = 0.0
	queue_redraw()


func show_line(start_pos: Vector2, end_pos: Vector2, line_color: Color) -> void:
	if _tween and _tween.is_valid():
		_tween.kill()
	_from_pos = start_pos
	_to_pos = end_pos
	_color = line_color
	_active = true
	_progress = 0.0
	_pulse = 0.0
	_tween = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_EXPO)
	_tween.tween_method(_set_progress, 0.0, 1.0, 0.36)


func _set_progress(val: float) -> void:
	_progress = val
	queue_redraw()


func _process(delta: float) -> void:
	if _active:
		_pulse += delta * 4.2
		queue_redraw()


func _draw() -> void:
	if not _active or _progress <= 0.001:
		return

	var current_end := _from_pos.lerp(_to_pos, _progress)
	var breath := 1.0 + sin(_pulse) * 0.22

	# 4-pass luminous plasma energy beam
	draw_line(_from_pos, current_end, Color(_color.r, _color.g, _color.b, 0.18 * breath), 28.0, true)
	draw_line(_from_pos, current_end, Color(_color.r, _color.g, _color.b, 0.42 * breath), 15.0, true)
	draw_line(_from_pos, current_end, _color.lightened(0.24), 7.2, true)
	draw_line(_from_pos, current_end, Color(1.0, 1.0, 1.0, 0.94), 2.8, true)

	draw_circle(_from_pos, 4.5, Color(1.0, 1.0, 1.0, 0.92))
	draw_circle(current_end, 4.5, Color(1.0, 1.0, 1.0, 0.92))

	# Bright comet burst at the sweeping head
	if _progress < 0.98:
		draw_circle(current_end, 18.0, Color(_color.r, _color.g, _color.b, 0.55))
		draw_circle(current_end, 8.0, Color.WHITE)
	else:
		# Live sparkling energy beads orbiting smoothly along the completed beam
		var dir := (_to_pos - _from_pos).normalized()
		var perp := Vector2(-dir.y, dir.x)
		for i in range(4):
			var u := fposmod(_pulse * 0.18 + float(i) * 0.25, 1.0)
			var wave := sin(_pulse * 2.5 + float(i) * 1.9) * 5.5
			var sp := _from_pos.lerp(_to_pos, u) + perp * wave
			var edge_fade := sin(u * PI)
			draw_circle(sp, 6.5, Color(UITheme.GOLD_BRIGHT.r, UITheme.GOLD_BRIGHT.g, UITheme.GOLD_BRIGHT.b, 0.35 * edge_fade))
			draw_circle(sp, 2.4, Color(1.0, 1.0, 1.0, 0.92 * edge_fade))
