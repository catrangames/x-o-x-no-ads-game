extends Control

enum ScreenState {
	MENU_ROOT,
	MENU_OFFLINE,
	MENU_ONLINE,
	IN_GAME
}

enum GameMode {
	OFFLINE_AI,
	OFFLINE_PVP,
	ONLINE_ROOM
}

enum RuleMode {
	CLASSIC,
	INFINITE
}

var _screen: ScreenState = ScreenState.MENU_ROOT
var _game_mode: GameMode = GameMode.OFFLINE_AI
var _rule_mode: RuleMode = RuleMode.CLASSIC
var _ai_difficulty: XOXAI.Difficulty = XOXAI.Difficulty.MEDIUM

# Layout & Safe Area
var _safe_margin: MarginContainer

# Ambient & VFX layers
var _bg: AmbientBackground
var _fx: FXLayer
var _toast_panel: PanelContainer
var _toast_lbl: Label
var _toast_tween: Tween

# Top bar controls (vector icon powered)
var _back_btn: Button
var _back_lbl: Label
var _palette_btn: Button
var _palette_icon: VectorIcon
var _lang_btn: Button
var _music_btn: Button
var _music_icon: VectorIcon
var _mute_btn: Button
var _mute_icon: VectorIcon
var _coffee_btn: Button
var _coffee_icon: VectorIcon
var _coffee_lbl: Label
var _coffee_modal: CoffeeModal

# Views & Menu Elements
var _menu_view: VBoxContainer
var _logo_hero: LogoHero
var _root_buttons_box: VBoxContainer
var _offline_hero_btn: Button
var _offline_hero_title: Label
var _offline_hero_sub: Label
var _offline_hero_icon: VectorIcon
var _offline_hero_badge: PanelContainer
var _offline_hero_arrow: Label
var _online_hero_btn: Button
var _online_hero_title: Label
var _online_hero_sub: Label
var _online_hero_icon: VectorIcon
var _online_hero_badge: PanelContainer
var _online_hero_arrow: Label

var _offline_panel: Control
var _offline_neon_mat: ShaderMaterial
var _offline_header_lbl: Label
var _offline_rule_lbl: Label
var _offline_rule_hint: Label
var _offline_rule_classic_btn: Button
var _offline_rule_inf_btn: Button
var _diff_caption_lbl: Label
var _diff_buttons: Array[Button] = []
var _start_ai_btn: Button
var _start_pvp_btn: Button

var _online_panel: Control
var _online_neon_mat: ShaderMaterial
var _online_header_lbl: Label
var _online_rule_lbl: Label
var _online_rule_classic_btn: Button
var _online_rule_inf_btn: Button
var _create_room_btn: Button
var _room_status_lbl: Label
var _hosted_code_box: VBoxContainer
var _hosted_code_card: PanelContainer
var _hosted_code_lbl: Label
var _copy_code_btn: Button
var _copy_icon: VectorIcon
var _copy_lbl: Label
var _join_header_lbl: Label
var _join_code_input: LineEdit
var _join_btn: Button
var _lobby_pulse_time: float = 0.0
var _lobby_waiting: bool = false

# Game UI controls
var _game_view: VBoxContainer
var _mode_badge_lbl: Label
var _streak_box: HBoxContainer
var _streak_lbl: Label
var _score_x_card: PanelContainer
var _score_o_card: PanelContainer
var _score_draw_card: PanelContainer
var _score_x_val: Label
var _score_o_val: Label
var _score_draw_val: Label
var _score_x_title: Label
var _score_o_title: Label
var _score_draw_title: Label
var _turn_pill: PanelContainer
var _turn_lbl: Label
var _board_shake_wrap: Control
var _board_panel: PanelContainer
var _board_neon_mat: ShaderMaterial
var _board_grid_fx: BoardGridFX
var _grid: GridContainer
var _cells: Array[XOXCell] = []
var _win_overlay: WinLineOverlay
var _rematch_btn: Button
var _reset_score_btn: Button
var _reaction_bar: HBoxContainer

# Match state
var _board: Array[String] = ["", "", "", "", "", "", "", "", ""]
var _queue_x: Array[int] = []
var _queue_o: Array[int] = []
var _current_turn: String = "X"
var _round_starter: String = "X"
var _game_over: bool = false
var _ai_thinking: bool = false
var _ai_round_token: int = 0
var _win_streak: int = 0
var _scores: Dictionary = {"X": 0, "O": 0, "DRAW": 0}
var _last_react_ms: int = 0
var _last_back_exit_ms: int = 0


func _ready() -> void:
	_build_layout()
	_connect_signals()
	_apply_safe_area_margins()
	_apply_theme_everywhere()
	_apply_language_everywhere()
	_update_audio_icons()
	_show_screen(ScreenState.MENU_ROOT, false)


func _notification(what: int) -> void:
	# Handle Android / mobile hardware back button cleanly
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_handle_hardware_back()


func _handle_hardware_back() -> void:
	if _coffee_modal != null and _coffee_modal.visible:
		SFXManager.play_tap()
		_coffee_modal.close_modal()
		return
	if _screen != ScreenState.MENU_ROOT:
		SFXManager.play_tap()
		_on_back_pressed()
		return
	var now := Time.get_ticks_msec()
	if now - _last_back_exit_ms < 2000:
		get_tree().quit()
	else:
		_last_back_exit_ms = now
		_show_toast(I18n.t("toast_exit_again"))


func _process(delta: float) -> void:
	if _lobby_waiting and _screen == ScreenState.MENU_ONLINE:
		_lobby_pulse_time += delta * 2.8
		_room_status_lbl.modulate.a = 0.65 + sin(_lobby_pulse_time) * 0.35
	elif _room_status_lbl != null:
		_room_status_lbl.modulate.a = 1.0


func _connect_signals() -> void:
	get_viewport().size_changed.connect(_apply_safe_area_margins)

	I18n.language_changed.connect(func(_l: String) -> void:
		_apply_language_everywhere()
	)
	ThemeManager.palette_changed.connect(func(_pid: String) -> void:
		_apply_theme_everywhere()
	)
	SFXManager.mute_changed.connect(func(_m: bool) -> void:
		_update_audio_icons()
	)
	SFXManager.ambient_changed.connect(func(_a: bool) -> void:
		_update_audio_icons()
	)
	BillingManager.supporter_status_changed.connect(func(_val: bool) -> void:
		_update_coffee_badge()
	)
	_coffee_modal.support_celebrated.connect(func(origin: Vector2) -> void:
		_fx.emit_coffee_sparkles(origin)
		_bg.set_mood(UITheme.GOLD_BRIGHT, 0.72)
		_bg.pulse_energy(0.95, 0.90)
	)

	OnlineRelay.room_created.connect(_on_room_created)
	OnlineRelay.room_join_started.connect(_on_room_join_started)
	OnlineRelay.match_ready.connect(_on_online_match_ready)
	OnlineRelay.remote_move_received.connect(_on_remote_move_received)
	OnlineRelay.rematch_state_changed.connect(_on_rematch_state_changed)
	OnlineRelay.rematch_agreed.connect(_on_rematch_agreed)
	OnlineRelay.remote_reaction_received.connect(_on_remote_reaction_received)
	OnlineRelay.opponent_left.connect(_on_opponent_left)
	OnlineRelay.opponent_timed_out.connect(_on_opponent_timed_out)
	OnlineRelay.reconnecting_changed.connect(_on_reconnecting_changed)
	OnlineRelay.relay_error.connect(_on_relay_error)


func _apply_safe_area_margins() -> void:
	if _safe_margin == null:
		return
	var base_side := 20
	var base_top := 16
	var base_bottom := 18

	var os_name := OS.get_name()
	if os_name == "Android" or os_name == "iOS":
		var safe_rect := DisplayServer.get_display_safe_area()
		var win_size := DisplayServer.window_get_size()
		var vp_size := get_viewport_rect().size
		if win_size.x > 0 and win_size.y > 0 and vp_size.x > 0 and vp_size.y > 0:
			var scale_x := vp_size.x / float(win_size.x)
			var scale_y := vp_size.y / float(win_size.y)
			var inset_top := int(roundf(float(safe_rect.position.y) * scale_y))
			var inset_left := int(roundf(float(safe_rect.position.x) * scale_x))
			var inset_bottom := int(roundf(float(win_size.y - safe_rect.end.y) * scale_y))
			var inset_right := int(roundf(float(win_size.x - safe_rect.end.x) * scale_x))
			base_top = maxi(base_top, inset_top + 10)
			base_bottom = maxi(base_bottom, inset_bottom + 12)
			base_side = maxi(base_side, maxi(inset_left, inset_right) + 16)

	_safe_margin.add_theme_constant_override("margin_left", base_side)
	_safe_margin.add_theme_constant_override("margin_right", base_side)
	_safe_margin.add_theme_constant_override("margin_top", base_top)
	_safe_margin.add_theme_constant_override("margin_bottom", base_bottom)


func _build_layout() -> void:
	# 1. Animated cosmic aurora + starfield + touch ribbon background
	_bg = AmbientBackground.new()
	add_child(_bg)

	# 2. Safe-area responsive layout container
	_safe_margin = MarginContainer.new()
	_safe_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_safe_margin)

	var main_col := VBoxContainer.new()
	main_col.add_theme_constant_override("separation", 10)
	_safe_margin.add_child(main_col)

	# Top bar: Back (left) — Palette, Lang, Ambient, SFX, Luxury Coffee Corner Box (right)
	var top_bar := HBoxContainer.new()
	top_bar.custom_minimum_size = Vector2(0, 40)
	top_bar.add_theme_constant_override("separation", 6)
	main_col.add_child(top_bar)

	_back_btn = Button.new()
	_back_btn.focus_mode = Control.FOCUS_NONE
	_back_btn.custom_minimum_size = Vector2(72, 34)
	UITheme.style_ghost_button(_back_btn, 13, 999)
	UITheme.attach_juice(_back_btn)
	var back_row := HBoxContainer.new()
	back_row.set_anchors_preset(Control.PRESET_FULL_RECT)
	back_row.alignment = BoxContainer.ALIGNMENT_CENTER
	back_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back_row.add_theme_constant_override("separation", 4)
	back_row.add_child(VectorIcon.new("back", 15.0, UITheme.TEXT_SECONDARY, 2.0))
	_back_lbl = UITheme.make_label("Geri", 13, UITheme.TEXT_SECONDARY, HORIZONTAL_ALIGNMENT_CENTER, true)
	back_row.add_child(_back_lbl)
	_back_btn.add_child(back_row)
	_back_btn.pressed.connect(_on_back_pressed)
	top_bar.add_child(_back_btn)

	var top_spacer := Control.new()
	top_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(top_spacer)

	# Palette cycler
	_palette_btn = _create_icon_pill("palette", 17.0)
	_palette_icon = _palette_btn.get_meta("_vec_icon")
	_palette_btn.pressed.connect(func() -> void:
		ThemeManager.cycle_palette()
		SFXManager.play_theme_switch()
		_fx.emit_place_burst(_palette_btn.get_global_rect().get_center(), ThemeManager.color_x)
		_show_toast(I18n.tf("toast_theme", [ThemeManager.get_current_name()]))
	)
	top_bar.add_child(_palette_btn)

	# Language toggle (TR / EN)
	_lang_btn = Button.new()
	_lang_btn.focus_mode = Control.FOCUS_NONE
	_lang_btn.custom_minimum_size = Vector2(36, 34)
	UITheme.style_ghost_button(_lang_btn, 12, 999)
	_lang_btn.add_theme_font_override("font", UITheme.get_font(true))
	UITheme.attach_juice(_lang_btn)
	_lang_btn.pressed.connect(func() -> void:
		I18n.toggle_language()
	)
	top_bar.add_child(_lang_btn)

	# Ambient Music toggle
	_music_btn = _create_icon_pill("music_on", 16.0)
	_music_icon = _music_btn.get_meta("_vec_icon")
	_music_btn.pressed.connect(func() -> void:
		SFXManager.toggle_ambient()
		_show_toast(I18n.t("toast_ambient_on" if SFXManager.ambient_enabled else "toast_ambient_off"))
	)
	top_bar.add_child(_music_btn)

	# SFX Sound toggle
	_mute_btn = _create_icon_pill("sound_on", 16.0)
	_mute_icon = _mute_btn.get_meta("_vec_icon")
	_mute_btn.pressed.connect(func() -> void:
		SFXManager.toggle_mute()
		_show_toast(I18n.t("toast_sfx_off" if SFXManager.is_muted else "toast_sfx_on"))
	)
	top_bar.add_child(_mute_btn)

	# Discreet Luxury Corner Coffee Box
	_coffee_btn = Button.new()
	_coffee_btn.focus_mode = Control.FOCUS_NONE
	_coffee_btn.custom_minimum_size = Vector2(102, 34)
	UITheme.style_gold_badge(_coffee_btn, 13)
	UITheme.attach_juice(_coffee_btn)
	UITheme.attach_gold_shimmer(_coffee_btn, 0.24, 0.46)
	var coffee_row := HBoxContainer.new()
	coffee_row.set_anchors_preset(Control.PRESET_FULL_RECT)
	coffee_row.alignment = BoxContainer.ALIGNMENT_CENTER
	coffee_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coffee_row.add_theme_constant_override("separation", 6)
	_coffee_icon = VectorIcon.new("coffee", 15.0, UITheme.GOLD_BRIGHT, 1.8)
	coffee_row.add_child(_coffee_icon)
	_coffee_lbl = UITheme.make_label("Kahve", 12, UITheme.GOLD_TEXT, HORIZONTAL_ALIGNMENT_CENTER, true)
	coffee_row.add_child(_coffee_lbl)
	_coffee_btn.add_child(coffee_row)
	_coffee_btn.pressed.connect(func() -> void:
		_coffee_modal.open_modal()
	)
	top_bar.add_child(_coffee_btn)

	# Center content holder
	var body_center := CenterContainer.new()
	body_center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_col.add_child(body_center)

	var content_wrap := VBoxContainer.new()
	content_wrap.custom_minimum_size = Vector2(354, 0)
	content_wrap.alignment = BoxContainer.ALIGNMENT_CENTER
	body_center.add_child(content_wrap)

	_build_menu_view(content_wrap)
	_build_game_view(content_wrap)

	_build_toast()

	_coffee_modal = CoffeeModal.new()
	add_child(_coffee_modal)

	_fx = FXLayer.new()
	add_child(_fx)


func _create_icon_pill(icon_name: String, icon_size: float) -> Button:
	var btn := Button.new()
	btn.focus_mode = Control.FOCUS_NONE
	btn.custom_minimum_size = Vector2(34, 34)
	UITheme.style_ghost_button(btn, 13, 999)
	UITheme.attach_juice(btn, icon_name != "sound_on")
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var icon := VectorIcon.new(icon_name, icon_size, UITheme.TEXT_SECONDARY, 1.8)
	center.add_child(icon)
	btn.add_child(center)
	btn.set_meta("_vec_icon", icon)
	return btn


func _build_toast() -> void:
	_toast_panel = PanelContainer.new()
	_toast_panel.visible = false
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.z_index = 45
	_toast_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_toast_panel.offset_top = -78
	_toast_panel.offset_bottom = -38
	_toast_panel.offset_left = -142
	_toast_panel.offset_right = 142
	_toast_panel.add_theme_stylebox_override(
		"panel",
		UITheme.make_box(Color(0.08, 0.11, 0.17, 0.95), 999, UITheme.BORDER_ACTIVE, 1, 18, 8, 12, 0.45)
	)
	add_child(_toast_panel)

	_toast_lbl = UITheme.make_label("", 13, UITheme.TEXT_PRIMARY, HORIZONTAL_ALIGNMENT_CENTER, true)
	_toast_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_toast_panel.add_child(_toast_lbl)


func _show_toast(message: String) -> void:
	_toast_lbl.text = message
	_toast_panel.visible = true
	if _toast_tween and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_panel.modulate.a = 0.0
	_toast_tween = create_tween()
	_toast_tween.tween_property(_toast_panel, "modulate:a", 1.0, 0.15)
	_toast_tween.tween_interval(1.65)
	_toast_tween.tween_property(_toast_panel, "modulate:a", 0.0, 0.25)
	_toast_tween.tween_callback(func() -> void: _toast_panel.visible = false)


func _build_menu_view(parent: Control) -> void:
	_menu_view = VBoxContainer.new()
	_menu_view.add_theme_constant_override("separation", 24)
	_menu_view.alignment = BoxContainer.ALIGNMENT_CENTER
	parent.add_child(_menu_view)

	_logo_hero = LogoHero.new()
	_menu_view.add_child(_logo_hero)

	# Root 2-button menu (Offline / Online)
	_root_buttons_box = VBoxContainer.new()
	_root_buttons_box.add_theme_constant_override("separation", 16)
	_menu_view.add_child(_root_buttons_box)

	var off_bundle := _create_menu_action_button("offline", ThemeManager.color_x, ThemeManager.color_nebula)
	_offline_hero_btn = off_bundle["btn"]
	_offline_hero_title = off_bundle["title"]
	_offline_hero_sub = off_bundle["sub"]
	_offline_hero_icon = off_bundle["icon"]
	_offline_hero_badge = off_bundle["badge"]
	_offline_hero_arrow = off_bundle["arrow"]
	_offline_hero_btn.pressed.connect(func() -> void:
		_fx.emit_place_burst(_offline_hero_btn.get_global_rect().get_center(), ThemeManager.color_x)
		_show_screen(ScreenState.MENU_OFFLINE)
	)
	_root_buttons_box.add_child(_offline_hero_btn)

	var on_bundle := _create_menu_action_button("online", ThemeManager.color_o, ThemeManager.color_nebula)
	_online_hero_btn = on_bundle["btn"]
	_online_hero_title = on_bundle["title"]
	_online_hero_sub = on_bundle["sub"]
	_online_hero_icon = on_bundle["icon"]
	_online_hero_badge = on_bundle["badge"]
	_online_hero_arrow = on_bundle["arrow"]
	_online_hero_btn.pressed.connect(func() -> void:
		_fx.emit_place_burst(_online_hero_btn.get_global_rect().get_center(), ThemeManager.color_o)
		_reset_online_lobby_ui()
		_show_screen(ScreenState.MENU_ONLINE)
	)
	_root_buttons_box.add_child(_online_hero_btn)

	# ---------------- OFFLINE CARD ----------------
	var offline_card := PanelContainer.new()
	offline_card.add_theme_stylebox_override("panel", UITheme.make_glass_card(24, UITheme.BORDER_SUBTLE, 20, 18))
	var offline_wrap: Dictionary = UITheme.wrap_neon_card(offline_card, ThemeManager.color_x, ThemeManager.color_nebula, 24.0, 0.95, 2.0)
	_offline_panel = offline_wrap["wrapper"]
	_offline_neon_mat = offline_wrap["mat"]
	_menu_view.add_child(_offline_panel)

	var off_vbox := VBoxContainer.new()
	off_vbox.add_theme_constant_override("separation", 12)
	offline_card.add_child(off_vbox)

	_offline_header_lbl = UITheme.make_label("", 18, UITheme.TEXT_PRIMARY, HORIZONTAL_ALIGNMENT_CENTER, true)
	off_vbox.add_child(_offline_header_lbl)

	# Rule selector (Classic | Infinite 3-Piece)
	_offline_rule_lbl = UITheme.make_label("", 12, UITheme.TEXT_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	off_vbox.add_child(_offline_rule_lbl)

	var off_rule_row := HBoxContainer.new()
	off_rule_row.add_theme_constant_override("separation", 8)
	off_vbox.add_child(off_rule_row)

	_offline_rule_classic_btn = _create_rule_button("classic")
	_offline_rule_classic_btn.pressed.connect(func() -> void:
		_rule_mode = RuleMode.CLASSIC
		_refresh_rule_buttons()
	)
	off_rule_row.add_child(_offline_rule_classic_btn)

	_offline_rule_inf_btn = _create_rule_button("infinity")
	_offline_rule_inf_btn.pressed.connect(func() -> void:
		_rule_mode = RuleMode.INFINITE
		_refresh_rule_buttons()
	)
	off_rule_row.add_child(_offline_rule_inf_btn)

	_offline_rule_hint = UITheme.make_label("", 11, UITheme.GOLD_BRIGHT, HORIZONTAL_ALIGNMENT_CENTER)
	_offline_rule_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	off_vbox.add_child(_offline_rule_hint)

	# AI difficulty selector
	_diff_caption_lbl = UITheme.make_label("", 12, UITheme.TEXT_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	off_vbox.add_child(_diff_caption_lbl)

	var diff_row := HBoxContainer.new()
	diff_row.add_theme_constant_override("separation", 8)
	off_vbox.add_child(diff_row)

	_diff_buttons.clear()
	for i in range(3):
		var d_btn := Button.new()
		d_btn.focus_mode = Control.FOCUS_NONE
		d_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UITheme.attach_juice(d_btn)
		var idx := i
		d_btn.pressed.connect(func() -> void:
			_ai_difficulty = idx as XOXAI.Difficulty
			_refresh_difficulty_buttons()
		)
		diff_row.add_child(d_btn)
		_diff_buttons.append(d_btn)

	_start_ai_btn = Button.new()
	_start_ai_btn.focus_mode = Control.FOCUS_NONE
	_start_ai_btn.custom_minimum_size = Vector2(0, 50)
	UITheme.attach_juice(_start_ai_btn)
	_start_ai_btn.pressed.connect(func() -> void:
		_start_match(GameMode.OFFLINE_AI)
	)
	off_vbox.add_child(_start_ai_btn)

	var sep := ColorRect.new()
	sep.color = UITheme.BORDER_SUBTLE
	sep.custom_minimum_size = Vector2(0, 1)
	off_vbox.add_child(sep)

	_start_pvp_btn = Button.new()
	_start_pvp_btn.focus_mode = Control.FOCUS_NONE
	_start_pvp_btn.custom_minimum_size = Vector2(0, 48)
	UITheme.style_ghost_button(_start_pvp_btn, 15, 15)
	_start_pvp_btn.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)
	_start_pvp_btn.add_theme_font_override("font", UITheme.get_font(true))
	UITheme.attach_juice(_start_pvp_btn)
	_start_pvp_btn.pressed.connect(func() -> void:
		_start_match(GameMode.OFFLINE_PVP)
	)
	off_vbox.add_child(_start_pvp_btn)

	# ---------------- ONLINE CARD ----------------
	var online_card := PanelContainer.new()
	online_card.add_theme_stylebox_override("panel", UITheme.make_glass_card(24, UITheme.BORDER_SUBTLE, 20, 18))
	var online_wrap: Dictionary = UITheme.wrap_neon_card(online_card, ThemeManager.color_o, ThemeManager.color_nebula, 24.0, 0.95, 2.0)
	_online_panel = online_wrap["wrapper"]
	_online_neon_mat = online_wrap["mat"]
	_menu_view.add_child(_online_panel)

	var on_vbox := VBoxContainer.new()
	on_vbox.add_theme_constant_override("separation", 12)
	online_card.add_child(on_vbox)

	_online_header_lbl = UITheme.make_label("", 18, UITheme.TEXT_PRIMARY, HORIZONTAL_ALIGNMENT_CENTER, true)
	on_vbox.add_child(_online_header_lbl)

	_online_rule_lbl = UITheme.make_label("", 12, UITheme.TEXT_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	on_vbox.add_child(_online_rule_lbl)

	var on_rule_row := HBoxContainer.new()
	on_rule_row.add_theme_constant_override("separation", 8)
	on_vbox.add_child(on_rule_row)

	_online_rule_classic_btn = _create_rule_button("classic")
	_online_rule_classic_btn.pressed.connect(func() -> void:
		_rule_mode = RuleMode.CLASSIC
		_refresh_rule_buttons()
	)
	on_rule_row.add_child(_online_rule_classic_btn)

	_online_rule_inf_btn = _create_rule_button("infinity")
	_online_rule_inf_btn.pressed.connect(func() -> void:
		_rule_mode = RuleMode.INFINITE
		_refresh_rule_buttons()
	)
	on_rule_row.add_child(_online_rule_inf_btn)

	_create_room_btn = Button.new()
	_create_room_btn.focus_mode = Control.FOCUS_NONE
	_create_room_btn.custom_minimum_size = Vector2(0, 48)
	UITheme.attach_juice(_create_room_btn)
	_create_room_btn.pressed.connect(func() -> void:
		var rule_str := "infinite" if _rule_mode == RuleMode.INFINITE else "classic"
		OnlineRelay.create_room(rule_str)
	)
	on_vbox.add_child(_create_room_btn)

	_hosted_code_box = VBoxContainer.new()
	_hosted_code_box.visible = false
	_hosted_code_box.add_theme_constant_override("separation", 8)
	on_vbox.add_child(_hosted_code_box)

	_hosted_code_card = PanelContainer.new()
	_hosted_code_box.add_child(_hosted_code_card)

	var code_row := HBoxContainer.new()
	code_row.alignment = BoxContainer.ALIGNMENT_CENTER
	code_row.add_theme_constant_override("separation", 10)
	_hosted_code_card.add_child(code_row)

	_hosted_code_lbl = UITheme.make_label("-----", 26, ThemeManager.color_x_bright, HORIZONTAL_ALIGNMENT_CENTER, true)
	_hosted_code_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	code_row.add_child(_hosted_code_lbl)

	_copy_code_btn = Button.new()
	_copy_code_btn.focus_mode = Control.FOCUS_NONE
	_copy_code_btn.custom_minimum_size = Vector2(96, 36)
	UITheme.style_ghost_button(_copy_code_btn, 13, 12)
	UITheme.attach_juice(_copy_code_btn)
	var copy_row := HBoxContainer.new()
	copy_row.set_anchors_preset(Control.PRESET_FULL_RECT)
	copy_row.alignment = BoxContainer.ALIGNMENT_CENTER
	copy_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	copy_row.add_theme_constant_override("separation", 6)
	_copy_icon = VectorIcon.new("copy", 14.0, UITheme.TEXT_SECONDARY, 1.8)
	copy_row.add_child(_copy_icon)
	_copy_lbl = UITheme.make_label("", 12, UITheme.TEXT_PRIMARY, HORIZONTAL_ALIGNMENT_CENTER, true)
	copy_row.add_child(_copy_lbl)
	_copy_code_btn.add_child(copy_row)
	_copy_code_btn.pressed.connect(func() -> void:
		DisplayServer.clipboard_set(OnlineRelay.room_code)
		_copy_icon.set_icon("check", UITheme.SUCCESS)
		_copy_lbl.text = I18n.t("copied")
		_show_toast(I18n.tf("toast_copied", [OnlineRelay.room_code]))
	)
	code_row.add_child(_copy_code_btn)

	var on_sep := ColorRect.new()
	on_sep.color = UITheme.BORDER_SUBTLE
	on_sep.custom_minimum_size = Vector2(0, 1)
	on_vbox.add_child(on_sep)

	_join_header_lbl = UITheme.make_label("", 13, UITheme.TEXT_SECONDARY, HORIZONTAL_ALIGNMENT_CENTER)
	on_vbox.add_child(_join_header_lbl)

	var join_row := HBoxContainer.new()
	join_row.add_theme_constant_override("separation", 8)
	on_vbox.add_child(join_row)

	_join_code_input = LineEdit.new()
	_join_code_input.max_length = 8
	_join_code_input.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_join_code_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_join_code_input.custom_minimum_size = Vector2(0, 46)
	_join_code_input.add_theme_font_override("font", UITheme.get_font(true))
	_join_code_input.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)
	_join_code_input.add_theme_color_override("font_placeholder_color", UITheme.TEXT_MUTED)
	_join_code_input.add_theme_font_size_override("font_size", 17)
	_join_code_input.text_changed.connect(func(new_txt: String) -> void:
		var up := new_txt.to_upper()
		if up != new_txt:
			var caret := _join_code_input.caret_column
			_join_code_input.text = up
			_join_code_input.caret_column = caret
	)
	_join_code_input.text_submitted.connect(func(txt: String) -> void:
		SFXManager.play_tap()
		OnlineRelay.join_room(txt)
	)
	join_row.add_child(_join_code_input)

	_join_btn = Button.new()
	_join_btn.focus_mode = Control.FOCUS_NONE
	_join_btn.custom_minimum_size = Vector2(92, 46)
	UITheme.attach_juice(_join_btn)
	_join_btn.pressed.connect(func() -> void:
		OnlineRelay.join_room(_join_code_input.text)
	)
	join_row.add_child(_join_btn)

	_room_status_lbl = UITheme.make_label("", 13, UITheme.TEXT_SECONDARY, HORIZONTAL_ALIGNMENT_CENTER)
	_room_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	on_vbox.add_child(_room_status_lbl)


func _create_rule_button(icon_name: String) -> Button:
	var btn := Button.new()
	btn.focus_mode = Control.FOCUS_NONE
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.custom_minimum_size = Vector2(0, 40)
	UITheme.attach_juice(btn)

	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 7)
	var icon := VectorIcon.new(icon_name, 15.0, UITheme.TEXT_SECONDARY, 1.8)
	var lbl := UITheme.make_label("", 13, UITheme.TEXT_PRIMARY, HORIZONTAL_ALIGNMENT_CENTER, true)
	row.add_child(icon)
	row.add_child(lbl)
	btn.add_child(row)
	btn.set_meta("_rule_icon", icon)
	btn.set_meta("_rule_lbl", lbl)
	return btn


func _create_menu_action_button(icon_name: String, accent: Color, secondary: Color) -> Dictionary:
	var btn := Button.new()
	btn.focus_mode = Control.FOCUS_NONE
	btn.custom_minimum_size = Vector2(0, 82)
	UITheme.style_primary_button(btn, accent, 17)
	UITheme.attach_juice(btn)
	UITheme.attach_neon_border(btn, accent, secondary, 16.0, 1.35, 2.0)

	var hbox := HBoxContainer.new()
	hbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	hbox.offset_left = 18
	hbox.offset_right = -18
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_theme_constant_override("separation", 14)
	btn.add_child(hbox)

	var icon_badge := PanelContainer.new()
	icon_badge.custom_minimum_size = Vector2(44, 44)
	icon_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(icon_badge)

	var badge_center := CenterContainer.new()
	badge_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v_icon := VectorIcon.new(icon_name, 22.0, accent.lightened(0.30), 2.1)
	badge_center.add_child(v_icon)
	icon_badge.add_child(badge_center)

	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 2)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(col)

	var t_lbl := UITheme.make_label("", 18, UITheme.TEXT_PRIMARY, HORIZONTAL_ALIGNMENT_LEFT, true)
	var s_lbl := UITheme.make_label("", 12, UITheme.TEXT_SECONDARY)
	col.add_child(t_lbl)
	col.add_child(s_lbl)

	var arrow := UITheme.make_label("›", 26, accent.lightened(0.30), HORIZONTAL_ALIGNMENT_RIGHT, true)
	arrow.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hbox.add_child(arrow)

	return {"btn": btn, "title": t_lbl, "sub": s_lbl, "icon": v_icon, "badge": icon_badge, "arrow": arrow}


func _build_game_view(parent: Control) -> void:
	_game_view = VBoxContainer.new()
	_game_view.visible = false
	_game_view.add_theme_constant_override("separation", 13)
	parent.add_child(_game_view)

	# Mode header + streak badge
	var meta_row := HBoxContainer.new()
	meta_row.alignment = BoxContainer.ALIGNMENT_CENTER
	meta_row.add_theme_constant_override("separation", 10)
	_game_view.add_child(meta_row)

	_mode_badge_lbl = UITheme.make_label("", 12, UITheme.TEXT_MUTED, HORIZONTAL_ALIGNMENT_CENTER, true)
	meta_row.add_child(_mode_badge_lbl)

	_streak_box = HBoxContainer.new()
	_streak_box.visible = false
	_streak_box.add_theme_constant_override("separation", 4)
	_streak_box.add_child(VectorIcon.new("flame", 14.0, UITheme.GOLD_BRIGHT, 1.8))
	_streak_lbl = UITheme.make_label("", 12, UITheme.GOLD_BRIGHT, HORIZONTAL_ALIGNMENT_CENTER, true)
	_streak_box.add_child(_streak_lbl)
	meta_row.add_child(_streak_box)

	# Glass scoreboard row
	var score_row := HBoxContainer.new()
	score_row.add_theme_constant_override("separation", 10)
	_game_view.add_child(score_row)

	var x_bundle := _create_score_card("X", ThemeManager.color_x)
	_score_x_card = x_bundle["card"]
	_score_x_title = x_bundle["title"]
	_score_x_val = x_bundle["value"]
	score_row.add_child(_score_x_card)

	var d_bundle := _create_score_card("", UITheme.TEXT_SECONDARY)
	_score_draw_card = d_bundle["card"]
	_score_draw_title = d_bundle["title"]
	_score_draw_val = d_bundle["value"]
	score_row.add_child(_score_draw_card)

	var o_bundle := _create_score_card("O", ThemeManager.color_o)
	_score_o_card = o_bundle["card"]
	_score_o_title = o_bundle["title"]
	_score_o_val = o_bundle["value"]
	score_row.add_child(_score_o_card)

	# Turn / Result Pill Banner
	var turn_center := CenterContainer.new()
	_game_view.add_child(turn_center)

	_turn_pill = PanelContainer.new()
	_turn_pill.add_theme_stylebox_override("panel", UITheme.make_box(UITheme.BG_CARD, 999, UITheme.BORDER_SUBTLE, 1, 20, 7))
	turn_center.add_child(_turn_pill)

	_turn_lbl = UITheme.make_label("", 15, UITheme.TEXT_PRIMARY, HORIZONTAL_ALIGNMENT_CENTER, true)
	_turn_pill.add_child(_turn_lbl)

	# Square 3x3 Board + Energy Grid + Animated Neon Perimeter
	var aspect := AspectRatioContainer.new()
	aspect.ratio = 1.0
	aspect.custom_minimum_size = Vector2(332, 332)
	_game_view.add_child(aspect)

	var board_holder := Control.new()
	board_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	board_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	aspect.add_child(board_holder)

	_board_shake_wrap = Control.new()
	_board_shake_wrap.set_anchors_preset(Control.PRESET_FULL_RECT)
	board_holder.add_child(_board_shake_wrap)

	_board_panel = PanelContainer.new()
	_board_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_board_panel.add_theme_stylebox_override("panel", UITheme.make_glass_card(26, UITheme.BORDER_SUBTLE, 12, 12))
	_board_shake_wrap.add_child(_board_panel)
	_board_neon_mat = UITheme.attach_neon_border(_board_shake_wrap, ThemeManager.color_x, ThemeManager.color_nebula, 26.0, 1.30, 2.5)

	var board_stack := Control.new()
	board_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	board_stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_board_panel.add_child(board_stack)

	# Luminous dynamic energy grid under the 9 cells
	_board_grid_fx = BoardGridFX.new()
	board_stack.add_child(_board_grid_fx)

	_grid = GridContainer.new()
	_grid.columns = 3
	_grid.set_anchors_preset(Control.PRESET_FULL_RECT)
	_grid.add_theme_constant_override("h_separation", 10)
	_grid.add_theme_constant_override("v_separation", 10)
	board_stack.add_child(_grid)

	_cells.clear()
	for i in range(9):
		var cell := XOXCell.new(i)
		cell.cell_pressed.connect(_on_cell_pressed)
		_grid.add_child(cell)
		_cells.append(cell)

	_win_overlay = WinLineOverlay.new()
	board_stack.add_child(_win_overlay)

	# Online Quick Reactions Strip (visible only in Online matches)
	_reaction_bar = HBoxContainer.new()
	_reaction_bar.visible = false
	_reaction_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	_reaction_bar.add_theme_constant_override("separation", 10)
	_game_view.add_child(_reaction_bar)

	var reactions := [
		{"id": "clap", "icon": "react_clap", "col": Color("#38BDF8")},
		{"id": "fire", "icon": "react_fire", "col": Color("#F59E0B")},
		{"id": "laugh", "icon": "react_laugh", "col": Color("#34D399")},
		{"id": "gg", "icon": "react_gg", "col": Color("#FB7185")}
	]
	for r in reactions:
		var r_id: String = str(r["id"])
		var r_icon: String = str(r["icon"])
		var r_col: Color = r["col"]
		var rb := Button.new()
		rb.focus_mode = Control.FOCUS_NONE
		rb.custom_minimum_size = Vector2(46, 38)
		UITheme.style_ghost_button(rb, 13, 999)
		UITheme.attach_juice(rb, false)
		var rc := CenterContainer.new()
		rc.set_anchors_preset(Control.PRESET_FULL_RECT)
		rc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rc.add_child(VectorIcon.new(r_icon, 18.0, r_col, 1.9))
		rb.add_child(rc)
		rb.pressed.connect(func() -> void:
			_send_quick_reaction(r_id, r_icon, r_col, rb.get_global_rect().get_center())
		)
		_reaction_bar.add_child(rb)

	# Bottom action bar (Rematch + Score Reset)
	var bottom_box := HBoxContainer.new()
	bottom_box.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom_box.custom_minimum_size = Vector2(0, 50)
	bottom_box.add_theme_constant_override("separation", 10)
	_game_view.add_child(bottom_box)

	_rematch_btn = Button.new()
	_rematch_btn.focus_mode = Control.FOCUS_NONE
	_rematch_btn.custom_minimum_size = Vector2(216, 48)
	UITheme.attach_juice(_rematch_btn)
	_rematch_btn.pressed.connect(_on_rematch_pressed)
	bottom_box.add_child(_rematch_btn)

	_reset_score_btn = Button.new()
	_reset_score_btn.focus_mode = Control.FOCUS_NONE
	_reset_score_btn.custom_minimum_size = Vector2(48, 48)
	UITheme.style_ghost_button(_reset_score_btn, 16, 16)
	UITheme.attach_juice(_reset_score_btn)
	var rst_center := CenterContainer.new()
	rst_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	rst_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rst_center.add_child(VectorIcon.new("reset", 18.0, UITheme.TEXT_SECONDARY, 2.0))
	_reset_score_btn.add_child(rst_center)
	_reset_score_btn.pressed.connect(_on_reset_scores_pressed)
	bottom_box.add_child(_reset_score_btn)


func _create_score_card(title_str: String, accent: Color) -> Dictionary:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", UITheme.make_box(UITheme.BG_CARD, 16, UITheme.BORDER_SUBTLE, 1, 10, 8, 8, 0.22, 4.0))

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	card.add_child(col)

	var t_lbl := UITheme.make_label(title_str, 12, accent, HORIZONTAL_ALIGNMENT_CENTER, true)
	col.add_child(t_lbl)

	var v_lbl := UITheme.make_label("0", 21, UITheme.TEXT_PRIMARY, HORIZONTAL_ALIGNMENT_CENTER, true)
	col.add_child(v_lbl)

	return {"card": card, "title": t_lbl, "value": v_lbl}


# ---------------- LIVE THEME & LANGUAGE SYNC ----------------

func _apply_theme_everywhere() -> void:
	var cx: Color = ThemeManager.color_x
	var co: Color = ThemeManager.color_o
	var cn: Color = ThemeManager.color_nebula

	_palette_icon.queue_redraw()

	# Menu Hero Buttons
	UITheme.style_primary_button(_offline_hero_btn, cx, 17)
	UITheme.attach_neon_border(_offline_hero_btn, cx, cn, 16.0, 1.35, 2.0)
	_offline_hero_badge.add_theme_stylebox_override("panel", UITheme.make_box(Color(cx.r, cx.g, cx.b, 0.20), 14, Color(cx.r, cx.g, cx.b, 0.55), 1, 0, 0))
	_offline_hero_icon.set_color(cx.lightened(0.30))
	_offline_hero_arrow.add_theme_color_override("font_color", cx.lightened(0.30))

	UITheme.style_primary_button(_online_hero_btn, co, 17)
	UITheme.attach_neon_border(_online_hero_btn, co, cn, 16.0, 1.35, 2.0)
	_online_hero_badge.add_theme_stylebox_override("panel", UITheme.make_box(Color(co.r, co.g, co.b, 0.20), 14, Color(co.r, co.g, co.b, 0.55), 1, 0, 0))
	_online_hero_icon.set_color(co.lightened(0.30))
	_online_hero_arrow.add_theme_color_override("font_color", co.lightened(0.30))

	if _offline_neon_mat != null:
		_offline_neon_mat.set_shader_parameter("primary_color", cx)
		_offline_neon_mat.set_shader_parameter("secondary_color", cn)
	if _online_neon_mat != null:
		_online_neon_mat.set_shader_parameter("primary_color", co)
		_online_neon_mat.set_shader_parameter("secondary_color", cn)

	UITheme.style_primary_button(_start_ai_btn, cx, 15)
	UITheme.style_primary_button(_create_room_btn, cx, 15)
	UITheme.style_primary_button(_join_btn, co, 15)
	UITheme.style_primary_button(_rematch_btn, cx, 15)

	_hosted_code_card.add_theme_stylebox_override("panel", UITheme.make_box(Color(0.05, 0.07, 0.11, 0.92), 16, cx, 1, 14, 10))
	_hosted_code_lbl.add_theme_color_override("font_color", ThemeManager.color_x_bright)
	_join_code_input.add_theme_stylebox_override("normal", UITheme.make_box(Color(0.05, 0.07, 0.11, 0.90), 14, UITheme.BORDER_SUBTLE, 1, 12, 8))
	_join_code_input.add_theme_stylebox_override("focus", UITheme.make_box(Color(0.05, 0.07, 0.11, 0.95), 14, co, 1, 12, 8))

	_score_x_title.add_theme_color_override("font_color", cx)
	_score_o_title.add_theme_color_override("font_color", co)

	_refresh_rule_buttons()
	_refresh_difficulty_buttons()
	_update_audio_icons()

	for cell in _cells:
		cell.refresh_theme()

	if _screen == ScreenState.IN_GAME:
		if not _game_over:
			_refresh_turn_ui()
	elif _screen == ScreenState.MENU_ONLINE:
		_bg.set_mood(co, 0.42)
	else:
		_bg.set_mood(cx, 0.42)


func _apply_language_everywhere() -> void:
	_back_lbl.text = I18n.t("back")
	_lang_btn.text = I18n.lang.to_upper()
	_update_coffee_badge()

	_offline_hero_title.text = I18n.t("offline_title")
	_offline_hero_sub.text = I18n.t("offline_sub")
	_online_hero_title.text = I18n.t("online_title")
	_online_hero_sub.text = I18n.t("online_sub")

	_offline_header_lbl.text = I18n.t("offline_header")
	_offline_rule_lbl.text = I18n.t("rule_label")
	_offline_rule_hint.text = I18n.t("rule_infinite_hint")
	_diff_caption_lbl.text = I18n.t("diff_label")

	var diff_keys := ["diff_easy", "diff_medium", "diff_hard"]
	for i in range(mini(3, _diff_buttons.size())):
		_diff_buttons[i].text = I18n.t(diff_keys[i])

	_start_ai_btn.text = I18n.t("start_ai")
	_start_pvp_btn.text = I18n.t("start_pvp")

	_online_header_lbl.text = I18n.t("online_header")
	_online_rule_lbl.text = I18n.t("rule_label")
	_create_room_btn.text = I18n.t("create_room")
	_copy_lbl.text = I18n.t("copy")
	_join_header_lbl.text = I18n.t("join_label")
	_join_code_input.placeholder_text = I18n.t("room_code_ph")
	_join_btn.text = I18n.t("join")

	_score_draw_title.text = I18n.t("draw")
	_refresh_rule_buttons()

	if _screen == ScreenState.IN_GAME:
		_configure_match_labels()
		_update_streak_ui()
		if not _game_over:
			_refresh_turn_ui()


func _refresh_rule_buttons() -> void:
	var is_inf := (_rule_mode == RuleMode.INFINITE)
	_offline_rule_hint.visible = is_inf

	var pairs := [
		[_offline_rule_classic_btn, _offline_rule_inf_btn, ThemeManager.color_x],
		[_online_rule_classic_btn, _online_rule_inf_btn, ThemeManager.color_o]
	]
	for p in pairs:
		var c_btn: Button = p[0]
		var i_btn: Button = p[1]
		var acc: Color = p[2]
		(c_btn.get_meta("_rule_lbl") as Label).text = I18n.t("rule_classic")
		(i_btn.get_meta("_rule_lbl") as Label).text = I18n.t("rule_infinite")
		if not is_inf:
			UITheme.style_primary_button(c_btn, acc, 13)
			UITheme.style_ghost_button(i_btn, 13, 13)
			(c_btn.get_meta("_rule_icon") as VectorIcon).set_color(acc.lightened(0.3))
			(i_btn.get_meta("_rule_icon") as VectorIcon).set_color(UITheme.TEXT_SECONDARY)
		else:
			UITheme.style_ghost_button(c_btn, 13, 13)
			UITheme.style_primary_button(i_btn, UITheme.GOLD_PRIMARY, 13)
			(c_btn.get_meta("_rule_icon") as VectorIcon).set_color(UITheme.TEXT_SECONDARY)
			(i_btn.get_meta("_rule_icon") as VectorIcon).set_color(UITheme.GOLD_BRIGHT)


func _refresh_difficulty_buttons() -> void:
	for i in range(_diff_buttons.size()):
		var btn := _diff_buttons[i]
		if i == int(_ai_difficulty):
			UITheme.style_primary_button(btn, ThemeManager.color_x, 13)
		else:
			UITheme.style_ghost_button(btn, 13, 13)


func _update_coffee_badge() -> void:
	if BillingManager.is_supporter:
		_coffee_icon.set_icon("star", UITheme.GOLD_BRIGHT)
		_coffee_lbl.text = I18n.t("supporter")
	else:
		_coffee_icon.set_icon("coffee", UITheme.GOLD_BRIGHT)
		_coffee_lbl.text = I18n.t("coffee")


func _update_audio_icons() -> void:
	if SFXManager.is_muted:
		_mute_icon.set_icon("sound_off", UITheme.TEXT_MUTED)
	else:
		_mute_icon.set_icon("sound_on", ThemeManager.color_x_bright)

	if SFXManager.ambient_enabled:
		_music_icon.set_icon("music_on", ThemeManager.color_x_bright)
	else:
		_music_icon.set_icon("music_off", UITheme.TEXT_MUTED)


# ---------------- SCREEN NAVIGATION ----------------

func _show_screen(next_screen: ScreenState, animate: bool = true) -> void:
	_screen = next_screen
	_back_btn.visible = (next_screen != ScreenState.MENU_ROOT)
	_lobby_waiting = false

	_menu_view.visible = (next_screen != ScreenState.IN_GAME)
	_root_buttons_box.visible = (next_screen == ScreenState.MENU_ROOT)
	_offline_panel.visible = (next_screen == ScreenState.MENU_OFFLINE)
	_online_panel.visible = (next_screen == ScreenState.MENU_ONLINE)
	_game_view.visible = (next_screen == ScreenState.IN_GAME)

	var active_target: Control = _game_view
	match next_screen:
		ScreenState.MENU_ROOT:
			active_target = _root_buttons_box
			_bg.set_mood(ThemeManager.color_x, 0.36)
			if animate:
				_logo_hero.play_intro()
		ScreenState.MENU_OFFLINE:
			active_target = _offline_panel
			_bg.set_mood(ThemeManager.color_x, 0.44)
		ScreenState.MENU_ONLINE:
			active_target = _online_panel
			_bg.set_mood(ThemeManager.color_o, 0.44)
		ScreenState.IN_GAME:
			active_target = _game_view

	if animate and active_target != null:
		active_target.modulate.a = 0.0
		await get_tree().process_frame
		active_target.pivot_offset = active_target.size * 0.5
		active_target.scale = Vector2(0.95, 0.95)
		var tw := create_tween().set_parallel(true).set_ease(Tween.EASE_OUT)
		tw.tween_property(active_target, "modulate:a", 1.0, 0.22).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(active_target, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK)


func _on_back_pressed() -> void:
	_ai_round_token += 1
	if _screen == ScreenState.IN_GAME:
		if _game_mode == GameMode.ONLINE_ROOM:
			OnlineRelay.leave_room(true)
		_show_screen(ScreenState.MENU_ROOT)
	elif _screen == ScreenState.MENU_ONLINE:
		OnlineRelay.leave_room(true)
		_show_screen(ScreenState.MENU_ROOT)
	else:
		_show_screen(ScreenState.MENU_ROOT)


# ---------------- GAME FLOW ----------------

func _start_match(mode: GameMode) -> void:
	_game_mode = mode
	_scores = {"X": 0, "O": 0, "DRAW": 0}
	_win_streak = 0
	_round_starter = "X"
	_reaction_bar.visible = (mode == GameMode.ONLINE_ROOM)
	_score_draw_card.visible = (_rule_mode == RuleMode.CLASSIC)
	_configure_match_labels()
	_update_scoreboard_ui(false)
	_update_streak_ui()
	_show_screen(ScreenState.IN_GAME)
	_start_round("X")


func _configure_match_labels() -> void:
	var rule_name := I18n.t("rule_infinite") if _rule_mode == RuleMode.INFINITE else I18n.t("rule_classic")
	match _game_mode:
		GameMode.OFFLINE_AI:
			var d_key := "diff_easy"
			if _ai_difficulty == XOXAI.Difficulty.MEDIUM:
				d_key = "diff_medium"
			elif _ai_difficulty == XOXAI.Difficulty.HARD:
				d_key = "diff_hard"
			_mode_badge_lbl.text = I18n.tf("mode_offline_ai", [I18n.t(d_key), rule_name])
			_score_x_title.text = I18n.t("you_x")
			_score_o_title.text = I18n.t("bot_o")

		GameMode.OFFLINE_PVP:
			_mode_badge_lbl.text = I18n.tf("mode_offline_pvp", [rule_name])
			_score_x_title.text = I18n.t("player_x")
			_score_o_title.text = I18n.t("player_o")

		GameMode.ONLINE_ROOM:
			_mode_badge_lbl.text = I18n.tf("mode_online", [OnlineRelay.room_code, OnlineRelay.my_mark, rule_name])
			_score_x_title.text = I18n.t("you_x") if OnlineRelay.my_mark == "X" else I18n.t("opp_x")
			_score_o_title.text = I18n.t("you_o") if OnlineRelay.my_mark == "O" else I18n.t("opp_o")


func _start_round(starter: String) -> void:
	_ai_round_token += 1
	_round_starter = starter
	_current_turn = starter
	_game_over = false
	_ai_thinking = false
	_queue_x.clear()
	_queue_o.clear()
	if _game_mode == GameMode.ONLINE_ROOM:
		OnlineRelay.reset_round_sync()

	_rematch_btn.visible = false
	_rematch_btn.disabled = false
	_reset_score_btn.visible = false
	_win_overlay.clear_line()

	for i in range(9):
		_board[i] = ""
		_cells[i].set_mark("", false)

	_refresh_turn_ui()

	if _game_mode == GameMode.OFFLINE_AI and _current_turn == "O":
		_trigger_ai_turn()


func _on_cell_pressed(index: int) -> void:
	if _game_over or _board[index] != "":
		return

	if _game_mode == GameMode.OFFLINE_AI:
		if _ai_thinking or _current_turn != "X":
			return
		_apply_move(index, "X")
		if not _game_over:
			_trigger_ai_turn()

	elif _game_mode == GameMode.OFFLINE_PVP:
		_apply_move(index, _current_turn)

	elif _game_mode == GameMode.ONLINE_ROOM:
		if not OnlineRelay.is_connected_to_match or _current_turn != OnlineRelay.my_mark:
			return
		_apply_move(index, OnlineRelay.my_mark)
		OnlineRelay.send_move(index, OnlineRelay.my_mark)


func _apply_move(index: int, mark: String) -> void:
	if index < 0 or index >= 9 or _board[index] != "" or _game_over:
		return

	# Infinite 3-Piece (Sonsuz) rule: vanish oldest stone before placing 4th
	if _rule_mode == RuleMode.INFINITE:
		var q: Array[int] = _queue_x if mark == "X" else _queue_o
		if q.size() >= 3:
			var old_idx: int = q[0]
			q.remove_at(0)
			_board[old_idx] = ""
			var old_col: Color = ThemeManager.color_x if mark == "X" else ThemeManager.color_o
			var old_center := _cells[old_idx].get_global_rect().get_center()
			_cells[old_idx].set_mark("", false)
			SFXManager.play_vanish()
			_fx.emit_vanish_dissolve(old_center, old_col)
		q.append(index)

	_board[index] = mark
	_cells[index].set_mark(mark, true)

	var move_col: Color = ThemeManager.color_x if mark == "X" else ThemeManager.color_o
	var cell_center := _cells[index].get_global_rect().get_center()
	_board_grid_fx.trigger_cell_wave(index, move_col)
	if mark == "X":
		SFXManager.play_place_x()
	else:
		SFXManager.play_place_o()
	_fx.emit_place_burst(cell_center, move_col)

	var allow_draw := (_rule_mode == RuleMode.CLASSIC)
	var result := XOXAI.check_winner(_board, allow_draw)
	var winner: String = str(result["winner"])

	if winner != "":
		_finish_round(winner, result["line"])
	else:
		_current_turn = "O" if mark == "X" else "X"
		_refresh_turn_ui()


func _trigger_ai_turn() -> void:
	_ai_thinking = true
	_refresh_turn_ui()
	var my_token := _ai_round_token
	await get_tree().create_timer(randf_range(0.32, 0.56)).timeout
	if my_token != _ai_round_token or _game_over or _screen != ScreenState.IN_GAME:
		return
	_ai_thinking = false
	var move_idx := -1
	if _rule_mode == RuleMode.INFINITE:
		move_idx = XOXAI.choose_move_infinite(_board, _queue_x, _queue_o, "O", _ai_difficulty)
	else:
		move_idx = XOXAI.choose_move(_board, "O", _ai_difficulty)
	if move_idx != -1:
		_apply_move(move_idx, "O")


func _finish_round(winner: String, win_line: Array) -> void:
	_game_over = true
	_ai_thinking = false

	for cell in _cells:
		cell.set_expiring(false)
		cell.set_interactable(false)

	var pop_target: Label = null

	if winner == "DRAW":
		_scores["DRAW"] = int(_scores["DRAW"]) + 1
		pop_target = _score_draw_val
		_turn_lbl.text = I18n.t("draw_bang")
		_turn_lbl.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)
		_turn_pill.add_theme_stylebox_override("panel", UITheme.make_box(UITheme.BG_CARD, 999, UITheme.BORDER_ACTIVE, 1, 20, 7))
		_bg.set_mood(ThemeManager.color_nebula, 0.40)
		_set_board_neon_colors(ThemeManager.color_x, ThemeManager.color_o, 1.0)
		_fx.emit_draw_wave(_board_panel.get_global_rect().get_center())
		SFXManager.play_draw()
	else:
		_scores[winner] = int(_scores[winner]) + 1
		pop_target = _score_x_val if winner == "X" else _score_o_val
		var win_col: Color = ThemeManager.color_x if winner == "X" else ThemeManager.color_o

		for i in range(9):
			if win_line.has(i):
				_cells[i].set_winning(true)
			else:
				_cells[i].set_dimmed(true)

		_draw_winning_line_and_fx(win_line, win_col)
		_shake_board(7.5, 0.28)
		_bg.pulse_energy(0.95, 0.85)

		var player_won := true
		if _game_mode == GameMode.OFFLINE_AI:
			player_won = (winner == "X")
			_turn_lbl.text = I18n.t("you_won" if player_won else "bot_won")
			_win_streak = _win_streak + 1 if player_won else 0
		elif _game_mode == GameMode.ONLINE_ROOM:
			player_won = (winner == OnlineRelay.my_mark)
			_turn_lbl.text = I18n.t("you_won" if player_won else "opp_won")
			_win_streak = _win_streak + 1 if player_won else 0
		else:
			_turn_lbl.text = I18n.tf("player_won", [winner])

		_turn_lbl.add_theme_color_override("font_color", win_col.lightened(0.20))
		_turn_pill.add_theme_stylebox_override(
			"panel",
			UITheme.make_box(Color(win_col.r, win_col.g, win_col.b, 0.20), 999, win_col.lightened(0.2), 2, 22, 7)
		)

		if player_won:
			SFXManager.play_win()
			_bg.set_mood(UITheme.GOLD_BRIGHT if _win_streak >= 2 else win_col, 0.68)
			_set_board_neon_colors(UITheme.GOLD_BRIGHT, win_col, 2.2)
		else:
			SFXManager.play_lose()
			_bg.set_mood(win_col, 0.45)
			_set_board_neon_colors(win_col, ThemeManager.color_nebula, 1.6)

	_update_scoreboard_ui(true, pop_target)
	_update_streak_ui()
	_highlight_active_score_card("")

	_rematch_btn.text = I18n.t("rematch")
	_rematch_btn.disabled = false
	_rematch_btn.visible = true
	_reset_score_btn.visible = (_game_mode != GameMode.ONLINE_ROOM)
	_animate_button_entrance(_rematch_btn)


func _draw_winning_line_and_fx(win_line: Array, line_color: Color) -> void:
	if win_line.size() < 3:
		return
	var first_cell := _cells[int(win_line[0])]
	var last_cell := _cells[int(win_line[2])]
	var g1 := first_cell.get_global_rect().get_center()
	var g2 := last_cell.get_global_rect().get_center()
	var overlay_origin := _win_overlay.global_position
	var p1 := g1 - overlay_origin
	var p2 := g2 - overlay_origin
	var dir := (p2 - p1).normalized()
	var extend := first_cell.size.x * 0.24
	_win_overlay.show_line(p1 - dir * extend, p2 + dir * extend, line_color)
	_fx.emit_win_celebration(g1, g2, line_color)


func _shake_board(intensity: float, duration: float) -> void:
	var steps := 6
	var step_t := duration / float(steps)
	var tw := create_tween()
	for i in range(steps):
		var decay := 1.0 - (float(i) / float(steps))
		var offset := Vector2(randf_range(-intensity, intensity), randf_range(-intensity, intensity)) * decay
		tw.tween_property(_board_shake_wrap, "position", offset, step_t)
	tw.tween_property(_board_shake_wrap, "position", Vector2.ZERO, step_t)


func _animate_button_entrance(btn: Button) -> void:
	btn.modulate.a = 0.0
	await get_tree().process_frame
	btn.pivot_offset = btn.size * 0.5
	btn.scale = Vector2(0.88, 0.88)
	var tw := create_tween().set_parallel(true).set_ease(Tween.EASE_OUT)
	tw.tween_property(btn, "modulate:a", 1.0, 0.20)
	tw.tween_property(btn, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK)


func _refresh_turn_ui() -> void:
	var col: Color = ThemeManager.color_x if _current_turn == "X" else ThemeManager.color_o
	_turn_lbl.add_theme_color_override("font_color", col.lightened(0.12))
	_turn_pill.add_theme_stylebox_override(
		"panel",
		UITheme.make_box(Color(col.r, col.g, col.b, 0.12), 999, Color(col.r, col.g, col.b, 0.48), 1, 20, 7)
	)
	_bg.set_mood(col, 0.50)
	_board_grid_fx.set_active_color(col)
	_set_board_neon_colors(col, ThemeManager.color_nebula, 1.35)

	var can_click := not _game_over
	if _game_mode == GameMode.OFFLINE_AI:
		if _current_turn == "X" and not _ai_thinking:
			_turn_lbl.text = I18n.tf("your_turn", ["X"])
		else:
			_turn_lbl.text = I18n.t("bot_thinking")
			can_click = false
	elif _game_mode == GameMode.OFFLINE_PVP:
		_turn_lbl.text = I18n.tf("player_turn", [_current_turn])
	elif _game_mode == GameMode.ONLINE_ROOM:
		if _current_turn == OnlineRelay.my_mark:
			_turn_lbl.text = I18n.tf("your_turn", [_current_turn])
		else:
			_turn_lbl.text = I18n.t("opp_thinking")
			can_click = false

	# Mark oldest stone as expiring if Infinite 3-Piece rule active
	var expiring_idx := -1
	if _rule_mode == RuleMode.INFINITE and not _game_over:
		var q_curr: Array[int] = _queue_x if _current_turn == "X" else _queue_o
		if q_curr.size() >= 3:
			expiring_idx = q_curr[0]

	for i in range(9):
		_cells[i].set_preview_mark(_current_turn)
		_cells[i].set_expiring(i == expiring_idx)
		_cells[i].set_interactable(can_click and _board[i] == "")

	_highlight_active_score_card(_current_turn)


func _update_scoreboard_ui(animate_pop: bool = false, popped_label: Label = null) -> void:
	_score_x_val.text = str(_scores["X"])
	_score_o_val.text = str(_scores["O"])
	_score_draw_val.text = str(_scores["DRAW"])

	if animate_pop and popped_label != null:
		popped_label.pivot_offset = popped_label.size * 0.5
		var tw := create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		tw.tween_property(popped_label, "scale", Vector2(1.38, 1.38), 0.14)
		tw.tween_property(popped_label, "scale", Vector2.ONE, 0.22)


func _update_streak_ui() -> void:
	if _win_streak >= 2 and _game_mode != GameMode.OFFLINE_PVP:
		_streak_lbl.text = I18n.tf("streak", [_win_streak])
		_streak_box.visible = true
	else:
		_streak_box.visible = false


func _set_board_neon_colors(primary: Color, secondary: Color, spd: float) -> void:
	if _board_neon_mat == null:
		return
	_board_neon_mat.set_shader_parameter("primary_color", primary)
	_board_neon_mat.set_shader_parameter("secondary_color", secondary)
	_board_neon_mat.set_shader_parameter("speed", spd)


func _highlight_active_score_card(active_mark: String) -> void:
	var cx: Color = ThemeManager.color_x
	var co: Color = ThemeManager.color_o
	var x_border := cx if active_mark == "X" else UITheme.BORDER_SUBTLE
	var o_border := co if active_mark == "O" else UITheme.BORDER_SUBTLE
	var x_bg := ThemeManager.color_x_soft if active_mark == "X" else UITheme.BG_CARD
	var o_bg := ThemeManager.color_o_soft if active_mark == "O" else UITheme.BG_CARD
	_score_x_card.add_theme_stylebox_override("panel", UITheme.make_box(x_bg, 16, x_border, 2 if active_mark == "X" else 1, 10, 8, 8, 0.25, 4.0))
	_score_o_card.add_theme_stylebox_override("panel", UITheme.make_box(o_bg, 16, o_border, 2 if active_mark == "O" else 1, 10, 8, 8, 0.25, 4.0))


func _on_rematch_pressed() -> void:
	if _game_mode == GameMode.ONLINE_ROOM:
		if not OnlineRelay.is_connected_to_match:
			_show_screen(ScreenState.MENU_ROOT)
			return
		var next_starter := "O" if _round_starter == "X" else "X"
		OnlineRelay.request_rematch(next_starter)
		return

	var next_off := "O" if _round_starter == "X" else "X"
	_start_round(next_off)


func _on_reset_scores_pressed() -> void:
	_scores = {"X": 0, "O": 0, "DRAW": 0}
	_win_streak = 0
	_update_scoreboard_ui(false)
	_update_streak_ui()
	_show_toast(I18n.t("toast_score_reset"))
	_start_round("X")


# ---------------- ONLINE REACTIONS & CALLBACKS ----------------

func _send_quick_reaction(react_id: String, icon_name: String, col: Color, origin: Vector2) -> void:
	var now := Time.get_ticks_msec()
	if now - _last_react_ms < 850:
		return
	_last_react_ms = now
	SFXManager.play_react()
	_fx.spawn_floating_reaction(origin, icon_name, I18n.t("react_" + react_id), col)
	OnlineRelay.send_reaction(react_id)


func _on_remote_reaction_received(react_id: String) -> void:
	if _screen != ScreenState.IN_GAME or _game_mode != GameMode.ONLINE_ROOM:
		return
	var icon_map := {"clap": "react_clap", "fire": "react_fire", "laugh": "react_laugh", "gg": "react_gg"}
	var col_map := {"clap": ThemeManager.color_x, "fire": UITheme.GOLD_BRIGHT, "laugh": UITheme.SUCCESS, "gg": ThemeManager.color_o}
	var icon_n: String = str(icon_map.get(react_id, "react_clap"))
	var col_n: Color = col_map.get(react_id, ThemeManager.color_o)
	SFXManager.play_react()
	var spawn_pos := _board_panel.get_global_rect().get_center() + Vector2(0.0, -70.0)
	_fx.spawn_floating_reaction(spawn_pos, icon_n, I18n.t("react_" + react_id), col_n)


func _reset_online_lobby_ui() -> void:
	_hosted_code_box.visible = false
	_room_status_lbl.text = ""
	_copy_icon.set_icon("copy", UITheme.TEXT_SECONDARY)
	_copy_lbl.text = I18n.t("copy")
	_create_room_btn.disabled = false
	_join_btn.disabled = false
	_lobby_waiting = false


func _on_room_created(code: String, _rule: String) -> void:
	_hosted_code_lbl.text = code
	_copy_icon.set_icon("copy", UITheme.TEXT_SECONDARY)
	_copy_lbl.text = I18n.t("copy")
	_hosted_code_box.visible = true
	_lobby_waiting = true
	_room_status_lbl.text = "●  " + I18n.t("waiting_friend")
	_room_status_lbl.add_theme_color_override("font_color", ThemeManager.color_x_bright)


func _on_room_join_started(code: String) -> void:
	_hosted_code_box.visible = false
	_lobby_waiting = true
	_room_status_lbl.text = "●  " + I18n.tf("connecting_room", [code])
	_room_status_lbl.add_theme_color_override("font_color", ThemeManager.color_o_bright)


func _on_online_match_ready(_my_mark: String, _code: String, synced_rule: String) -> void:
	_lobby_waiting = false
	_rule_mode = RuleMode.INFINITE if synced_rule == "infinite" else RuleMode.CLASSIC
	_refresh_rule_buttons()
	SFXManager.play_match_ready()
	_bg.pulse_energy(0.85, 0.75)
	_start_match(GameMode.ONLINE_ROOM)


func _on_remote_move_received(cell_index: int, mark: String) -> void:
	if _screen != ScreenState.IN_GAME or _game_mode != GameMode.ONLINE_ROOM:
		return
	if mark != OnlineRelay.my_mark and _current_turn == mark:
		_apply_move(cell_index, mark)


func _on_rematch_state_changed(my_ready: bool, peer_ready: bool) -> void:
	if _screen != ScreenState.IN_GAME or _game_mode != GameMode.ONLINE_ROOM:
		return
	if my_ready and not peer_ready:
		_rematch_btn.text = I18n.t("rematch_waiting")
		_rematch_btn.disabled = true
	elif peer_ready and not my_ready:
		SFXManager.play_match_ready()
		_rematch_btn.text = I18n.t("rematch_accept")
		_rematch_btn.disabled = false
		_show_toast(I18n.t("opp_wants_rematch"))


func _on_rematch_agreed(starter_mark: String) -> void:
	if _screen != ScreenState.IN_GAME or _game_mode != GameMode.ONLINE_ROOM:
		return
	SFXManager.play_tap()
	_start_round(starter_mark)


func _on_reconnecting_changed(is_reconn: bool) -> void:
	if is_reconn:
		_show_toast(I18n.t("reconnecting"))
	else:
		_show_toast(I18n.t("reconnected"))


func _on_opponent_left() -> void:
	_end_online_disconnect(I18n.t("opp_left"))


func _on_opponent_timed_out() -> void:
	_end_online_disconnect(I18n.t("opp_timeout"))


func _end_online_disconnect(reason: String) -> void:
	if _screen == ScreenState.IN_GAME and _game_mode == GameMode.ONLINE_ROOM:
		_game_over = true
		for cell in _cells:
			cell.set_expiring(false)
			cell.set_interactable(false)
		SFXManager.play_lose()
		_turn_lbl.text = reason
		_turn_lbl.add_theme_color_override("font_color", ThemeManager.color_o)
		_rematch_btn.text = I18n.t("back_to_menu")
		_rematch_btn.disabled = false
		_rematch_btn.visible = true
		_reset_score_btn.visible = false
		_reaction_bar.visible = false


func _on_relay_error(message: String) -> void:
	_lobby_waiting = false
	if _screen == ScreenState.MENU_ONLINE:
		_room_status_lbl.text = message
		_room_status_lbl.add_theme_color_override("font_color", ThemeManager.color_o)
	elif _screen == ScreenState.IN_GAME and _game_mode == GameMode.ONLINE_ROOM:
		_end_online_disconnect(message)
