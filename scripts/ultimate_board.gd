class_name UltimateBoard
extends Control

signal ultimate_cell_clicked(sub_idx: int, cell_idx: int)

const WIN_PATTERNS := [
	[0, 1, 2], [3, 4, 5], [6, 7, 8],
	[0, 3, 6], [1, 4, 7], [2, 5, 8],
	[0, 4, 8], [2, 4, 6]
]

var sub_boards: Array = []          # 9 arrays of 9 Strings
var macro_board: Array[String] = [] # "", "X", "O", "DRAW"
var active_sub: int = -1            # -1 = Free Move on any open sub-board
var current_turn: String = "X"
var interactable: bool = true
var winning_macro_line: Array = []

var _cell_anim: Array = []          # 9x9 floats 0..1
var _macro_anim: Array[float] = []  # 9 floats 0..1
var _hover_sub: int = -1
var _hover_cell: int = -1
var _last_sub: int = -1
var _last_cell: int = -1
var _time: float = 0.0


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	reset_board()


func reset_board() -> void:
	sub_boards.clear()
	_cell_anim.clear()
	macro_board.clear()
	_macro_anim.clear()
	for s in range(9):
		var sub_arr: Array[String] = []
		var anim_arr: Array[float] = []
		for c in range(9):
			sub_arr.append("")
			anim_arr.append(0.0)
		sub_boards.append(sub_arr)
		_cell_anim.append(anim_arr)
		macro_board.append("")
		_macro_anim.append(0.0)
	active_sub = -1
	winning_macro_line.clear()
	_hover_sub = -1
	_hover_cell = -1
	_last_sub = -1
	_last_cell = -1
	queue_redraw()


func set_turn_state(turn_mark: String, can_interact: bool) -> void:
	current_turn = turn_mark
	interactable = can_interact
	if not can_interact:
		_hover_sub = -1
		_hover_cell = -1
	queue_redraw()


func is_move_legal(sub_idx: int, cell_idx: int) -> bool:
	if sub_idx < 0 or sub_idx >= 9 or cell_idx < 0 or cell_idx >= 9:
		return false
	if macro_board[sub_idx] != "":
		return false
	if active_sub != -1 and sub_idx != active_sub:
		return false
	var arr: Array[String] = sub_boards[sub_idx]
	return arr[cell_idx] == ""


func apply_move(sub_idx: int, cell_idx: int, mark: String) -> Dictionary:
	var arr: Array[String] = sub_boards[sub_idx]
	arr[cell_idx] = mark
	var anim_arr: Array[float] = _cell_anim[sub_idx]
	anim_arr[cell_idx] = 0.01
	_last_sub = sub_idx
	_last_cell = cell_idx

	var sub_won := ""
	var mini_res := XOXAI.check_winner(arr, true)
	var mini_w: String = str(mini_res["winner"])
	if mini_w != "":
		macro_board[sub_idx] = mini_w
		_macro_anim[sub_idx] = 0.01
		if mini_w == "X" or mini_w == "O":
			sub_won = mini_w

	# Check overall macro winner
	var macro_winner := ""
	var macro_line: Array = []
	for pat in WIN_PATTERNS:
		var a: int = pat[0]
		var b: int = pat[1]
		var c: int = pat[2]
		if (macro_board[a] == "X" or macro_board[a] == "O") and macro_board[a] == macro_board[b] and macro_board[b] == macro_board[c]:
			macro_winner = macro_board[a]
			macro_line = [a, b, c]
			winning_macro_line = macro_line
			break

	if macro_winner == "":
		var any_open := false
		for m in macro_board:
			if m == "":
				any_open = true
				break
		if not any_open:
			macro_winner = "DRAW"

	# Determine next active sub-board (where opponent must play!)
	if macro_winner != "":
		active_sub = -1
	else:
		active_sub = cell_idx if macro_board[cell_idx] == "" else -1

	queue_redraw()
	return {
		"sub_won": sub_won,
		"macro_winner": macro_winner,
		"macro_line": macro_line,
		"next_active_sub": active_sub,
		"cell_global_pos": get_cell_center_global(sub_idx, cell_idx),
		"sub_global_pos": get_sub_center_global(sub_idx)
	}


func get_sub_rect(sub_idx: int) -> Rect2:
	var gap := 8.0
	var sub_w := (size.x - gap * 2.0) / 3.0
	var sub_h := (size.y - gap * 2.0) / 3.0
	var sx := sub_idx % 3
	var sy := sub_idx / 3
	return Rect2(Vector2(float(sx) * (sub_w + gap), float(sy) * (sub_h + gap)), Vector2(sub_w, sub_h))


func get_sub_center_global(sub_idx: int) -> Vector2:
	return global_position + get_sub_rect(sub_idx).get_center()


func get_cell_rect(sub_idx: int, cell_idx: int) -> Rect2:
	var sr := get_sub_rect(sub_idx)
	var pad := 5.0
	var inner := Rect2(sr.position + Vector2(pad, pad), sr.size - Vector2(pad * 2.0, pad * 2.0))
	var cw := inner.size.x / 3.0
	var ch := inner.size.y / 3.0
	var cx := cell_idx % 3
	var cy := cell_idx / 3
	return Rect2(inner.position + Vector2(float(cx) * cw, float(cy) * ch), Vector2(cw, ch))


func get_cell_center_global(sub_idx: int, cell_idx: int) -> Vector2:
	return global_position + get_cell_rect(sub_idx, cell_idx).get_center()


func _hit_test(local_pos: Vector2) -> Dictionary:
	for s in range(9):
		var sr := get_sub_rect(s)
		if sr.has_point(local_pos):
			for c in range(9):
				if get_cell_rect(s, c).has_point(local_pos):
					return {"sub": s, "cell": c}
	return {"sub": -1, "cell": -1}


func _gui_input(event: InputEvent) -> void:
	if not interactable:
		return
	if event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		var hit := _hit_test(mm.position)
		var hs: int = int(hit["sub"])
		var hc: int = int(hit["cell"])
		if not is_move_legal(hs, hc):
			hs = -1
			hc = -1
		if hs != _hover_sub or hc != _hover_cell:
			_hover_sub = hs
			_hover_cell = hc
			if hs != -1:
				SFXManager.play_hover()
			queue_redraw()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			var hit := _hit_test(mb.position)
			var s: int = int(hit["sub"])
			var c: int = int(hit["cell"])
			if is_move_legal(s, c):
				ultimate_cell_clicked.emit(s, c)


func _process(delta: float) -> void:
	_time += delta
	for s in range(9):
		if _macro_anim[s] > 0.0 and _macro_anim[s] < 1.0:
			_macro_anim[s] = minf(1.0, _macro_anim[s] + delta * 3.8)
		var anim_arr: Array[float] = _cell_anim[s]
		for c in range(9):
			if anim_arr[c] > 0.0 and anim_arr[c] < 1.0:
				anim_arr[c] = minf(1.0, anim_arr[c] + delta * 4.4)
	queue_redraw()


func _draw() -> void:
	if size.x <= 8.0 or size.y <= 8.0:
		return

	var cx: Color = ThemeManager.color_x
	var cx_b: Color = ThemeManager.color_x_bright
	var co: Color = ThemeManager.color_o
	var co_b: Color = ThemeManager.color_o_bright
	var turn_col: Color = cx if current_turn == "X" else co
	var skin: String = RankManager.selected_skin
	var pulse := 0.72 + 0.28 * sin(_time * 4.2)

	# Draw each of the 9 sub-boards
	for s in range(9):
		var sr := get_sub_rect(s)
		var m_state := macro_board[s]
		var is_open := (m_state == "")
		var is_active := is_open and interactable and (active_sub == -1 or active_sub == s)
		var is_macro_win_cell := winning_macro_line.has(s)

		# Sub-board card background
		var bg := Color(0.082, 0.108, 0.165, 0.84)
		var border := Color(0.24, 0.31, 0.45, 0.34)
		var bw := 1.2

		if m_state == "X":
			bg = Color(cx.r, cx.g, cx.b, 0.24 if is_macro_win_cell else 0.15)
			border = cx_b if is_macro_win_cell else Color(cx.r, cx.g, cx.b, 0.65)
			bw = 2.4 if is_macro_win_cell else 1.6
		elif m_state == "O":
			bg = Color(co.r, co.g, co.b, 0.24 if is_macro_win_cell else 0.15)
			border = co_b if is_macro_win_cell else Color(co.r, co.g, co.b, 0.65)
			bw = 2.4 if is_macro_win_cell else 1.6
		elif m_state == "DRAW":
			bg = Color(0.10, 0.12, 0.16, 0.55)
			border = Color(0.45, 0.52, 0.65, 0.30)
		elif is_active:
			bg = Color(turn_col.r * 0.14 + 0.07, turn_col.g * 0.14 + 0.09, turn_col.b * 0.14 + 0.14, 0.94)
			border = Color(turn_col.r, turn_col.g, turn_col.b, 0.55 + 0.40 * pulse)
			bw = 2.2
		else:
			bg = Color(0.060, 0.078, 0.120, 0.62)

		var sb := StyleBoxFlat.new()
		sb.bg_color = bg
		sb.set_corner_radius_all(12)
		sb.border_color = border
		sb.set_border_width_all(int(roundf(bw)))
		draw_style_box(sb, sr)

		# Subtle luminous glow halo around active required sub-board
		if is_active and active_sub == s:
			draw_rect(sr.grow(-1.0), Color(turn_col.r, turn_col.g, turn_col.b, 0.14 * pulse), false, 5.0)

		# Inner 3x3 fine grid lines
		var pad := 6.0
		var inner := Rect2(sr.position + Vector2(pad, pad), sr.size - Vector2(pad * 2.0, pad * 2.0))
		var grid_alpha := 0.24 if is_active else (0.07 if not is_open else 0.12)
		var gcol := Color(turn_col.r, turn_col.g, turn_col.b, grid_alpha) if is_active else Color(0.60, 0.70, 0.88, grid_alpha)
		for k in [1, 2]:
			var gx := inner.position.x + inner.size.x * float(k) / 3.0
			var gy := inner.position.y + inner.size.y * float(k) / 3.0
			draw_line(Vector2(gx, inner.position.y + 2.0), Vector2(gx, inner.end.y - 2.0), gcol, 1.0, true)
			draw_line(Vector2(inner.position.x + 2.0, gy), Vector2(inner.end.x - 2.0, gy), gcol, 1.0, true)

		# Mini cells inside sub-board
		var arr: Array[String] = sub_boards[s]
		var anim_arr: Array[float] = _cell_anim[s]
		var dim_mult := 0.26 if not is_open else (1.0 if is_active or not interactable else 0.52)

		for c in range(9):
			var cr := get_cell_rect(s, c)
			var cc := cr.get_center()
			var r_mini := minf(cr.size.x, cr.size.y) * 0.30
			var w_mini := clampf(minf(cr.size.x, cr.size.y) * 0.12, 2.2, 3.6)

			# Highlight very last move played with subtle gold corner dot
			if s == _last_sub and c == _last_cell and is_open:
				draw_rect(cr.grow(-1.5), Color(UITheme.GOLD_BRIGHT.r, UITheme.GOLD_BRIGHT.g, UITheme.GOLD_BRIGHT.b, 0.24), true)

			var m_val: String = arr[c]
			if m_val != "":
				var mc := cx if m_val == "X" else co
				var mb := cx_b if m_val == "X" else co_b
				var col_d := Color(mc.r, mc.g, mc.b, dim_mult)
				var bri_d := Color(mb.r, mb.g, mb.b, dim_mult)
				MarkRenderer.draw_mark(self, m_val, cc, r_mini, w_mini, anim_arr[c], skin, col_d, bri_d, 0.75 * dim_mult, _time)
			elif s == _hover_sub and c == _hover_cell and is_active:
				draw_rect(cr.grow(-1.0), Color(turn_col.r, turn_col.g, turn_col.b, 0.16), true)
				var ghost := Color(turn_col.r, turn_col.g, turn_col.b, 0.40)
				MarkRenderer.draw_mark(self, current_turn, cc, r_mini, w_mini * 0.85, 1.0, "neon", ghost, ghost, 0.3, _time)

		# Giant conquered X / O overlay when sub-board is won!
		if m_state == "X" or m_state == "O":
			var big_col := cx if m_state == "X" else co
			var big_b := cx_b if m_state == "X" else co_b
			var big_r := minf(sr.size.x, sr.size.y) * 0.32
			var big_w := clampf(sr.size.x * 0.085, 5.5, 8.5)
			var boost := 1.45 if is_macro_win_cell else 1.05
			MarkRenderer.draw_mark(self, m_state, sr.get_center(), big_r, big_w, _macro_anim[s], skin, big_col, big_b, boost, _time)
