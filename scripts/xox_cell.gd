class_name XOXCell
extends Button

signal cell_pressed(index: int)

var cell_index: int = 0
var mark: String = "" # "", "X", "O"
var preview_mark: String = "X"
var is_winning: bool = false
var is_dimmed: bool = false
var is_expiring: bool = false
var interactable: bool = true

var _anim_progress: float = 1.0
var _flash_alpha: float = 0.0
var _hover_alpha: float = 0.0
var _pulse_time: float = 0.0
var _is_hovered: bool = false
var _tween: Tween
var _scale_tween: Tween
var _hover_tween: Tween


func _init(idx: int = 0) -> void:
	cell_index = idx
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	custom_minimum_size = Vector2(90, 90)
	_apply_cell_style(false)
	pressed.connect(_on_pressed)
	resized.connect(_sync_pivot)
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	button_down.connect(_on_button_down)
	button_up.connect(_on_button_up)


func _sync_pivot() -> void:
	pivot_offset = size * 0.5


func refresh_theme() -> void:
	_apply_cell_style(is_winning)
	queue_redraw()


func set_mark(new_mark: String, animate: bool = true) -> void:
	mark = new_mark
	is_dimmed = false
	is_expiring = false
	modulate = Color.WHITE
	if _tween and _tween.is_valid():
		_tween.kill()
	if mark == "":
		_anim_progress = 0.0
		_flash_alpha = 0.0
		is_winning = false
		_pulse_time = 0.0
		_hover_alpha = 0.0
		scale = Vector2.ONE
		_apply_cell_style(false)
		queue_redraw()
		return

	_hover_alpha = 0.0
	_apply_cell_style(false)
	if animate:
		_anim_progress = 0.0
		_flash_alpha = 1.0
		_sync_pivot()
		scale = Vector2(0.84, 0.84)
		_tween = create_tween().set_parallel(true).set_ease(Tween.EASE_OUT)
		_tween.tween_method(_set_progress, 0.0, 1.0, 0.28).set_trans(Tween.TRANS_CUBIC)
		_tween.tween_method(_set_flash, 1.0, 0.0, 0.36).set_trans(Tween.TRANS_EXPO)
		_tween.tween_property(self, "scale", Vector2.ONE, 0.34).set_trans(Tween.TRANS_BACK)
	else:
		_anim_progress = 1.0
		_flash_alpha = 0.0
		scale = Vector2.ONE
		queue_redraw()


func set_expiring(expiring: bool) -> void:
	if is_expiring == expiring:
		return
	is_expiring = expiring
	if not expiring and not is_dimmed:
		modulate.a = 1.0
	_apply_cell_style(is_winning)
	queue_redraw()


func set_winning(win: bool) -> void:
	is_winning = win
	is_dimmed = false
	is_expiring = false
	modulate = Color.WHITE
	_apply_cell_style(win)
	if win:
		_sync_pivot()
		_flash_alpha = 0.85
		var tw := create_tween().set_parallel(true).set_ease(Tween.EASE_OUT)
		tw.tween_method(_set_flash, 0.85, 0.0, 0.45).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(self, "scale", Vector2(1.06, 1.06), 0.18).set_trans(Tween.TRANS_BACK)
		tw.chain().tween_property(self, "scale", Vector2.ONE, 0.26).set_trans(Tween.TRANS_BACK)
	queue_redraw()


func set_dimmed(dim: bool) -> void:
	is_dimmed = dim
	is_expiring = false
	var target_a := 0.34 if dim else 1.0
	var tw := create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(self, "modulate:a", target_a, 0.30)


func set_preview_mark(next_mark: String) -> void:
	preview_mark = next_mark
	if _is_hovered and mark == "" and interactable:
		queue_redraw()


func set_interactable(enabled: bool) -> void:
	interactable = enabled
	disabled = not enabled and mark == ""
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if (enabled and mark == "") else Control.CURSOR_ARROW
	if not enabled and _hover_alpha > 0.0:
		_animate_hover(0.0)


func _set_progress(val: float) -> void:
	_anim_progress = val
	queue_redraw()


func _set_flash(val: float) -> void:
	_flash_alpha = val
	queue_redraw()


func _set_hover_alpha(val: float) -> void:
	_hover_alpha = val
	queue_redraw()


func _animate_hover(target: float) -> void:
	if _hover_tween and _hover_tween.is_valid():
		_hover_tween.kill()
	_hover_tween = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_hover_tween.tween_method(_set_hover_alpha, _hover_alpha, target, 0.14)


func _on_mouse_entered() -> void:
	_is_hovered = true
	if interactable and mark == "":
		SFXManager.play_hover()
		_animate_hover(1.0)


func _on_mouse_exited() -> void:
	_is_hovered = false
	_animate_hover(0.0)


func _on_button_down() -> void:
	if not interactable or mark != "":
		return
	_sync_pivot()
	if _scale_tween and _scale_tween.is_valid():
		_scale_tween.kill()
	_scale_tween = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_scale_tween.tween_property(self, "scale", Vector2(0.92, 0.92), 0.06)


func _on_button_up() -> void:
	if mark != "":
		return
	if _scale_tween and _scale_tween.is_valid():
		_scale_tween.kill()
	_scale_tween = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	_scale_tween.tween_property(self, "scale", Vector2.ONE, 0.16)


func _apply_cell_style(win: bool) -> void:
	var cx: Color = ThemeManager.color_x
	var co: Color = ThemeManager.color_o
	var bg := Color(0.088, 0.114, 0.175, 0.88)
	var border := UITheme.BORDER_SUBTLE
	var border_w := 1
	if win:
		border_w = 2
		if mark == "X":
			bg = Color(cx.r, cx.g, cx.b, 0.28)
			border = ThemeManager.color_x_bright
		elif mark == "O":
			bg = Color(co.r, co.g, co.b, 0.28)
			border = ThemeManager.color_o_bright
	elif is_expiring:
		border_w = 1
		bg = Color(0.14, 0.11, 0.14, 0.78)
		border = Color(UITheme.GOLD_BRIGHT.r, UITheme.GOLD_BRIGHT.g, UITheme.GOLD_BRIGHT.b, 0.58)
	elif mark == "X":
		bg = Color(cx.r * 0.18 + 0.06, cx.g * 0.18 + 0.07, cx.b * 0.18 + 0.10, 0.92)
		border = Color(cx.r, cx.g, cx.b, 0.42)
	elif mark == "O":
		bg = Color(co.r * 0.18 + 0.06, co.g * 0.18 + 0.07, co.b * 0.18 + 0.10, 0.92)
		border = Color(co.r, co.g, co.b, 0.42)

	var normal := UITheme.make_box(bg, 20, border, border_w, 0, 0, 8, 0.26, 3.0)
	var hover := UITheme.make_box(UITheme.BG_CARD_ALT if not win else bg, 20, UITheme.BORDER_ACTIVE if not win else border, border_w, 0, 0, 10, 0.32, 4.0)
	var press := UITheme.make_box(Color(0.06, 0.08, 0.13, 0.95) if not win else bg, 20, border, border_w, 0, 0)
	add_theme_stylebox_override("normal", normal)
	add_theme_stylebox_override("hover", hover)
	add_theme_stylebox_override("pressed", press)
	add_theme_stylebox_override("disabled", normal)
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())


func _on_pressed() -> void:
	if interactable and mark == "":
		cell_pressed.emit(cell_index)


func _process(delta: float) -> void:
	var skin := RankManager.selected_skin
	var animated_skin := (mark != "" and (skin == "pulse" or skin == "grandmaster"))
	if is_winning or is_expiring or animated_skin:
		_pulse_time += delta * (4.5 if (is_winning or is_expiring) else 1.5)
		if is_expiring and not is_winning:
			modulate.a = 0.62 + sin(_pulse_time * 1.4) * 0.24
		queue_redraw()


func _draw() -> void:
	var center := size * 0.5
	var radius := minf(size.x, size.y) * 0.27
	var stroke := clampf(minf(size.x, size.y) * 0.088, 6.8, 11.0)

	var cx: Color = ThemeManager.color_x
	var cx_b: Color = ThemeManager.color_x_bright
	var co: Color = ThemeManager.color_o
	var co_b: Color = ThemeManager.color_o_bright

	# Specular glass top highlight
	var rim_pad := 18.0
	if size.x > rim_pad * 2.0:
		draw_line(
			Vector2(rim_pad, 2.5),
			Vector2(size.x - rim_pad, 2.5),
			Color(1.0, 1.0, 1.0, 0.11 if not is_winning else 0.30),
			1.6,
			true
		)

	# Hover luminous aura + glowing ghost mark preview
	if mark == "" and _hover_alpha > 0.01 and interactable:
		var hc := cx if preview_mark == "X" else co
		draw_circle(center, radius * 1.45, Color(hc.r, hc.g, hc.b, _hover_alpha * 0.12))
		var ghost_alpha := _hover_alpha * 0.26
		if preview_mark == "X":
			var gx := Color(hc.r, hc.g, hc.b, ghost_alpha)
			draw_line(center + Vector2(-radius, -radius), center + Vector2(radius, radius), gx, stroke * 0.85, true)
			draw_line(center + Vector2(radius, -radius), center + Vector2(-radius, radius), gx, stroke * 0.85, true)
		elif preview_mark == "O":
			var go := Color(hc.r, hc.g, hc.b, ghost_alpha)
			draw_arc(center, radius, 0.0, TAU, 36, go, stroke * 0.85, true)
		return

	if mark == "" or _anim_progress <= 0.001:
		return

	var base_col := cx if mark == "X" else co
	var bright_col := cx_b if mark == "X" else co_b
	var glow_boost := 1.15 + (sin(_pulse_time) * 0.32 + 0.45 if is_winning else 0.0)
	if is_expiring:
		glow_boost = 0.65

	# Ambient radial aura behind mark
	draw_circle(center, radius * 1.55, Color(base_col.r, base_col.g, base_col.b, 0.13 * glow_boost))

	# Expiring (oldest stone in Infinite 3-Piece mode) rotating dashed ring indicator
	if is_expiring and not is_winning:
		var warn_r := radius * 1.42
		var rot := _pulse_time * 0.65
		var warn_col := Color(UITheme.GOLD_BRIGHT.r, UITheme.GOLD_BRIGHT.g, UITheme.GOLD_BRIGHT.b, 0.72)
		for k in range(6):
			var a0 := rot + float(k) * (TAU / 6.0)
			draw_arc(center, warn_r, a0, a0 + 0.46, 10, warn_col, 2.0, true)

	# Placement impact energy flash
	if _flash_alpha > 0.01:
		draw_circle(center, radius * (1.1 + (1.0 - _flash_alpha) * 0.7), Color(1.0, 1.0, 1.0, _flash_alpha * 0.28))

	MarkRenderer.draw_mark(
		self,
		mark,
		center,
		radius,
		stroke,
		_anim_progress,
		RankManager.selected_skin,
		base_col,
		bright_col,
		glow_boost,
		_pulse_time
	)
