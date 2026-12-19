class_name ProfileModal
extends Control

class SkinPreview extends Control:
	var skin_id: String = "neon"
	var unlocked: bool = true
	var _t: float = 0.0

	func _init(p_skin: String = "neon", p_unlocked: bool = true) -> void:
		skin_id = p_skin
		unlocked = p_unlocked
		custom_minimum_size = Vector2(56, 30)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		if unlocked and (skin_id == "pulse" or skin_id == "grandmaster"):
			_t += delta
			queue_redraw()

	func _draw() -> void:
		var a := 1.0 if unlocked else 0.34
		var cx := Color(ThemeManager.color_x.r, ThemeManager.color_x.g, ThemeManager.color_x.b, a)
		var cxb := Color(ThemeManager.color_x_bright.r, ThemeManager.color_x_bright.g, ThemeManager.color_x_bright.b, a)
		var co := Color(ThemeManager.color_o.r, ThemeManager.color_o.g, ThemeManager.color_o.b, a)
		var cob := Color(ThemeManager.color_o_bright.r, ThemeManager.color_o_bright.g, ThemeManager.color_o_bright.b, a)
		MarkRenderer.draw_mark(self, "X", Vector2(14.0, size.y * 0.5), 8.5, 2.8, 1.0, skin_id, cx, cxb, 0.9, _t)
		MarkRenderer.draw_mark(self, "O", Vector2(42.0, size.y * 0.5), 8.5, 2.8, 1.0, skin_id, co, cob, 0.9, _t)


var _backdrop: ColorRect
var _sheet: Control
var _neon_mat: ShaderMaterial
var _title_lbl: Label
var _elo_val_lbl: Label
var _rank_name_lbl: Label
var _next_rank_lbl: Label
var _progress_fill: ColorRect
var _stat_peak_val: Label
var _stat_peak_lbl: Label
var _stat_matches_val: Label
var _stat_matches_lbl: Label
var _stat_wr_val: Label
var _stat_wr_lbl: Label
var _stat_streak_val: Label
var _stat_streak_lbl: Label
var _skins_hdr_lbl: Label
var _skins_box: VBoxContainer


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	z_index = 52
	_build_ui()


func _ready() -> void:
	RankManager.profile_changed.connect(_refresh_content)
	I18n.language_changed.connect(func(_l: String) -> void:
		_refresh_content()
	)
	ThemeManager.palette_changed.connect(func(_p: String) -> void:
		_refresh_content()
	)
	_refresh_content()


func open_modal() -> void:
	if visible:
		return
	_refresh_content()
	visible = true
	_backdrop.modulate.a = 0.0
	_sheet.modulate.a = 0.0
	await get_tree().process_frame
	_sheet.pivot_offset = _sheet.size * 0.5
	_sheet.scale = Vector2(0.92, 0.92)
	var tw := create_tween().set_parallel(true).set_ease(Tween.EASE_OUT)
	tw.tween_property(_backdrop, "modulate:a", 1.0, 0.20).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(_sheet, "modulate:a", 1.0, 0.22).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(_sheet, "scale", Vector2.ONE, 0.30).set_trans(Tween.TRANS_BACK)


func close_modal() -> void:
	if not visible:
		return
	_sheet.pivot_offset = _sheet.size * 0.5
	var tw := create_tween().set_parallel(true).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(_backdrop, "modulate:a", 0.0, 0.16)
	tw.tween_property(_sheet, "modulate:a", 0.0, 0.14)
	tw.tween_property(_sheet, "scale", Vector2(0.94, 0.94), 0.15)
	tw.chain().tween_callback(func() -> void: visible = false)


func _build_ui() -> void:
	_backdrop = ColorRect.new()
	_backdrop.color = Color(0.015, 0.022, 0.045, 0.82)
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
				SFXManager.play_tap()
				close_modal()
	)
	add_child(_backdrop)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var sheet_panel := PanelContainer.new()
	sheet_panel.custom_minimum_size = Vector2(356, 0)
	sheet_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	sheet_panel.add_theme_stylebox_override(
		"panel",
		UITheme.make_box(Color(0.082, 0.106, 0.162, 0.97), 26, UITheme.BORDER_ACTIVE, 1, 20, 20, 26, 0.55, 12.0)
	)
	var sheet_wrap: Dictionary = UITheme.wrap_neon_card(sheet_panel, ThemeManager.color_x, ThemeManager.color_nebula, 26.0, 0.95, 2.2)
	_sheet = sheet_wrap["wrapper"]
	_neon_mat = sheet_wrap["mat"]
	center.add_child(_sheet)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 13)
	sheet_panel.add_child(root)

	# Header
	var hdr := HBoxContainer.new()
	root.add_child(hdr)

	var t_row := HBoxContainer.new()
	t_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t_row.add_theme_constant_override("separation", 8)
	hdr.add_child(t_row)

	t_row.add_child(VectorIcon.new("star", 20.0, UITheme.GOLD_BRIGHT, 2.0))
	_title_lbl = UITheme.make_label("", 19, UITheme.TEXT_PRIMARY, HORIZONTAL_ALIGNMENT_LEFT, true)
	t_row.add_child(_title_lbl)

	var close_btn := Button.new()
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.custom_minimum_size = Vector2(34, 34)
	UITheme.style_ghost_button(close_btn, 14, 999)
	UITheme.attach_juice(close_btn)
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cc.add_child(VectorIcon.new("close", 15.0, UITheme.TEXT_SECONDARY, 2.0))
	close_btn.add_child(cc)
	close_btn.pressed.connect(close_modal)
	hdr.add_child(close_btn)

	# ELO Hero Banner Card
	var elo_card := PanelContainer.new()
	elo_card.add_theme_stylebox_override("panel", UITheme.make_box(Color(0.052, 0.068, 0.112, 0.94), 18, UITheme.BORDER_SUBTLE, 1, 16, 14))
	root.add_child(elo_card)

	var elo_col := VBoxContainer.new()
	elo_col.add_theme_constant_override("separation", 6)
	elo_card.add_child(elo_col)

	var elo_top := HBoxContainer.new()
	elo_top.alignment = BoxContainer.ALIGNMENT_CENTER
	elo_top.add_theme_constant_override("separation", 10)
	elo_col.add_child(elo_top)

	_elo_val_lbl = UITheme.make_label("800 ELO", 28, UITheme.TEXT_PRIMARY, HORIZONTAL_ALIGNMENT_CENTER, true)
	elo_top.add_child(_elo_val_lbl)

	_rank_name_lbl = UITheme.make_label("", 14, UITheme.GOLD_BRIGHT, HORIZONTAL_ALIGNMENT_CENTER, true)
	_rank_name_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	elo_top.add_child(_rank_name_lbl)

	# Rank progress bar
	var bar_bg := PanelContainer.new()
	bar_bg.custom_minimum_size = Vector2(0, 8)
	bar_bg.add_theme_stylebox_override("panel", UITheme.make_box(Color(0.14, 0.18, 0.26, 0.9), 999, Color.TRANSPARENT, 0, 0, 0))
	bar_bg.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	elo_col.add_child(bar_bg)

	var bar_holder := Control.new()
	bar_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bar_bg.add_child(bar_holder)

	_progress_fill = ColorRect.new()
	_progress_fill.anchor_left = 0.0
	_progress_fill.anchor_top = 0.0
	_progress_fill.anchor_bottom = 1.0
	_progress_fill.anchor_right = 0.3
	_progress_fill.color = UITheme.GOLD_BRIGHT
	bar_holder.add_child(_progress_fill)

	_next_rank_lbl = UITheme.make_label("", 11, UITheme.TEXT_SECONDARY, HORIZONTAL_ALIGNMENT_CENTER)
	elo_col.add_child(_next_rank_lbl)

	# 4-Column Chess Stats Strip
	var stats_row := HBoxContainer.new()
	stats_row.add_theme_constant_override("separation", 6)
	root.add_child(stats_row)

	var s1 := _make_stat_tile()
	_stat_peak_val = s1["val"]
	_stat_peak_lbl = s1["lbl"]
	stats_row.add_child(s1["card"])

	var s2 := _make_stat_tile()
	_stat_matches_val = s2["val"]
	_stat_matches_lbl = s2["lbl"]
	stats_row.add_child(s2["card"])

	var s3 := _make_stat_tile()
	_stat_wr_val = s3["val"]
	_stat_wr_lbl = s3["lbl"]
	stats_row.add_child(s3["card"])

	var s4 := _make_stat_tile()
	_stat_streak_val = s4["val"]
	_stat_streak_lbl = s4["lbl"]
	stats_row.add_child(s4["card"])

	# Unlockable X/O Mark Styles section
	_skins_hdr_lbl = UITheme.make_label("", 12, UITheme.TEXT_SECONDARY, HORIZONTAL_ALIGNMENT_LEFT, true)
	root.add_child(_skins_hdr_lbl)

	_skins_box = VBoxContainer.new()
	_skins_box.add_theme_constant_override("separation", 7)
	root.add_child(_skins_box)


func _make_stat_tile() -> Dictionary:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", UITheme.make_box(UITheme.BG_CARD_ALT, 12, UITheme.BORDER_SUBTLE, 1, 6, 7))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 1)
	card.add_child(col)
	var v := UITheme.make_label("0", 15, UITheme.TEXT_PRIMARY, HORIZONTAL_ALIGNMENT_CENTER, true)
	var l := UITheme.make_label("", 10, UITheme.TEXT_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	col.add_child(v)
	col.add_child(l)
	return {"card": card, "val": v, "lbl": l}


func _refresh_content() -> void:
	var tier := RankManager.get_tier_for_elo(RankManager.elo)
	var tier_col: Color = tier["color"]
	var next_tier := RankManager.get_next_tier(RankManager.elo)

	if _neon_mat != null:
		_neon_mat.set_shader_parameter("primary_color", tier_col)
		_neon_mat.set_shader_parameter("secondary_color", ThemeManager.color_nebula)

	_title_lbl.text = I18n.t("profile_title")
	_elo_val_lbl.text = "%d ELO" % RankManager.elo
	_rank_name_lbl.text = "•  " + I18n.t(str(tier["name_key"]))
	_rank_name_lbl.add_theme_color_override("font_color", tier_col)

	_progress_fill.color = tier_col
	if next_tier.is_empty():
		_progress_fill.anchor_right = 1.0
		_next_rank_lbl.text = I18n.t("profile_max_rank")
	else:
		var floor_elo: int = int(tier["min_elo"])
		var ceil_elo: int = int(next_tier["min_elo"])
		var span := maxf(1.0, float(ceil_elo - floor_elo))
		var frac := clampf(float(RankManager.elo - floor_elo) / span, 0.04, 1.0)
		_progress_fill.anchor_right = frac
		_next_rank_lbl.text = I18n.tf("profile_next_rank", [I18n.t(str(next_tier["name_key"])), ceil_elo - RankManager.elo])

	_stat_peak_val.text = str(RankManager.peak_elo)
	_stat_peak_lbl.text = I18n.t("profile_peak")
	_stat_matches_val.text = str(RankManager.rated_matches)
	_stat_matches_lbl.text = I18n.t("profile_matches")
	_stat_wr_val.text = "%d%%" % RankManager.get_win_rate()
	_stat_wr_lbl.text = I18n.t("profile_winrate")
	_stat_streak_val.text = str(RankManager.best_streak)
	_stat_streak_lbl.text = I18n.t("profile_best_streak")

	_skins_hdr_lbl.text = I18n.t("profile_skins_hdr")

	for child in _skins_box.get_children():
		child.queue_free()

	for s_var in RankManager.SKINS:
		var s_dict: Dictionary = s_var
		var sid: String = str(s_dict["id"])
		var unlocked := RankManager.is_skin_unlocked(sid)
		var is_sel := (RankManager.selected_skin == sid)
		_skins_box.add_child(_create_skin_row(s_dict, unlocked, is_sel))


func _create_skin_row(s_dict: Dictionary, unlocked: bool, is_selected: bool) -> Button:
	var sid: String = str(s_dict["id"])
	var req_elo: int = int(s_dict["unlock_elo"])
	var btn := Button.new()
	btn.focus_mode = Control.FOCUS_NONE
	btn.custom_minimum_size = Vector2(0, 46)
	btn.disabled = not unlocked

	var cx: Color = ThemeManager.color_x
	var bg := Color(cx.r, cx.g, cx.b, 0.18) if is_selected else UITheme.BG_CARD_ALT
	var hover := Color(cx.r, cx.g, cx.b, 0.26) if is_selected else UITheme.BG_ELEVATED
	var border := cx if is_selected else UITheme.BORDER_SUBTLE
	UITheme.style_button(btn, bg, hover, bg, UITheme.TEXT_PRIMARY, 13, border, 2 if is_selected else 1, 14, 12, 6)
	if unlocked:
		UITheme.attach_juice(btn)

	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 12
	row.offset_right = -12
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 10)
	btn.add_child(row)

	row.add_child(SkinPreview.new(sid, unlocked))

	var name_lbl := UITheme.make_label(
		I18n.t(str(s_dict["name_key"])),
		14,
		UITheme.TEXT_PRIMARY if unlocked else UITheme.TEXT_MUTED,
		HORIZONTAL_ALIGNMENT_LEFT,
		is_selected
	)
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(name_lbl)

	var status_txt := ""
	var status_col := UITheme.TEXT_MUTED
	if is_selected:
		status_txt = I18n.t("skin_active")
		status_col = ThemeManager.color_x_bright
	elif not unlocked:
		status_txt = I18n.tf("skin_unlock_req", [req_elo])
		status_col = UITheme.GOLD_BRIGHT
	var st_lbl := UITheme.make_label(status_txt, 12, status_col, HORIZONTAL_ALIGNMENT_RIGHT, true)
	st_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(st_lbl)

	btn.pressed.connect(func() -> void:
		if RankManager.select_skin(sid):
			SFXManager.play_theme_switch()
	)
	return btn
