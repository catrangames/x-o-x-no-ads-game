class_name CoffeeModal
extends Control

signal support_celebrated(origin_global: Vector2)

var _backdrop: ColorRect
var _sheet: Control
var _title_lbl: Label
var _sub_lbl: Label
var _tab_once_btn: Button
var _tab_monthly_btn: Button
var _options_box: VBoxContainer
var _pay_btn: Button
var _status_lbl: Label
var _supporter_pill: Label

var _is_monthly_tab: bool = false
var _selected_id: String = "coffee_tip_099"
var _selected_price: String = "$0.99"
var _is_busy: bool = false


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	z_index = 50
	_build_ui()


func _ready() -> void:
	BillingManager.purchase_completed.connect(_on_purchase_completed)
	BillingManager.purchase_failed.connect(_on_purchase_failed)
	I18n.language_changed.connect(func(_l: String) -> void:
		_refresh_texts()
	)
	_refresh_texts()


func open_modal() -> void:
	if visible:
		return
	_is_busy = false
	_status_lbl.text = ""
	_refresh_texts()
	if not BillingManager.has_native_billing() and OS.get_name() != "Android":
		_status_lbl.text = I18n.t("coffee_preview")
		_status_lbl.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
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
	sheet_panel.custom_minimum_size = Vector2(354, 0)
	sheet_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	sheet_panel.add_theme_stylebox_override(
		"panel",
		UITheme.make_box(Color(0.088, 0.110, 0.162, 0.96), 26, UITheme.GOLD_BORDER, 1, 22, 22, 26, 0.55, 12.0)
	)
	var sheet_wrap: Dictionary = UITheme.wrap_neon_card(sheet_panel, UITheme.GOLD_BRIGHT, UITheme.GOLD_PRIMARY, 26.0, 0.95, 2.2)
	_sheet = sheet_wrap["wrapper"]
	center.add_child(_sheet)

	var root_vbox := VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 14)
	sheet_panel.add_child(root_vbox)

	# Header row
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	root_vbox.add_child(header)

	var title_vbox := VBoxContainer.new()
	title_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_vbox.add_theme_constant_override("separation", 5)
	header.add_child(title_vbox)

	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 9)
	title_vbox.add_child(title_row)

	title_row.add_child(VectorIcon.new("coffee", 22.0, UITheme.GOLD_BRIGHT, 2.0))
	_title_lbl = UITheme.make_label("", 20, UITheme.GOLD_TEXT, HORIZONTAL_ALIGNMENT_LEFT, true)
	title_row.add_child(_title_lbl)

	_sub_lbl = UITheme.make_label("", 13, UITheme.TEXT_SECONDARY)
	_sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_vbox.add_child(_sub_lbl)

	var close_btn := Button.new()
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.custom_minimum_size = Vector2(36, 36)
	UITheme.style_ghost_button(close_btn, 14, 999)
	UITheme.attach_juice(close_btn)
	var close_center := CenterContainer.new()
	close_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	close_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	close_center.add_child(VectorIcon.new("close", 16.0, UITheme.TEXT_SECONDARY, 2.0))
	close_btn.add_child(close_center)
	close_btn.pressed.connect(close_modal)
	header.add_child(close_btn)

	_supporter_pill = UITheme.make_label("", 12, UITheme.GOLD_BRIGHT, HORIZONTAL_ALIGNMENT_CENTER, true)
	_supporter_pill.visible = false
	root_vbox.add_child(_supporter_pill)

	# Mode switcher: One-time vs Monthly $0.99
	var tab_bar := HBoxContainer.new()
	tab_bar.add_theme_constant_override("separation", 8)
	root_vbox.add_child(tab_bar)

	_tab_once_btn = Button.new()
	_tab_once_btn.focus_mode = Control.FOCUS_NONE
	_tab_once_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.attach_juice(_tab_once_btn)
	_tab_once_btn.pressed.connect(func() -> void:
		_is_monthly_tab = false
		_selected_id = str(BillingManager.PRODUCTS_INAPP[0]["id"])
		_refresh_options()
	)
	tab_bar.add_child(_tab_once_btn)

	_tab_monthly_btn = Button.new()
	_tab_monthly_btn.focus_mode = Control.FOCUS_NONE
	_tab_monthly_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.attach_juice(_tab_monthly_btn)
	_tab_monthly_btn.pressed.connect(func() -> void:
		_is_monthly_tab = true
		_selected_id = str(BillingManager.PRODUCT_SUB_MONTHLY["id"])
		_refresh_options()
	)
	tab_bar.add_child(_tab_monthly_btn)

	_options_box = VBoxContainer.new()
	_options_box.add_theme_constant_override("separation", 8)
	root_vbox.add_child(_options_box)

	_status_lbl = UITheme.make_label("", 12, UITheme.TEXT_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root_vbox.add_child(_status_lbl)

	_pay_btn = Button.new()
	_pay_btn.focus_mode = Control.FOCUS_NONE
	_pay_btn.custom_minimum_size = Vector2(0, 50)
	UITheme.attach_juice(_pay_btn)
	UITheme.attach_gold_shimmer(_pay_btn, 0.34, 0.38)
	_pay_btn.pressed.connect(_on_pay_pressed)
	root_vbox.add_child(_pay_btn)


func _refresh_texts() -> void:
	_title_lbl.text = I18n.t("coffee_title")
	_sub_lbl.text = I18n.t("coffee_desc")
	_tab_once_btn.text = I18n.t("coffee_tab_once")
	_tab_monthly_btn.text = I18n.t("coffee_tab_monthly")
	_update_supporter_pill()
	_refresh_options()


func _update_supporter_pill() -> void:
	if BillingManager.is_supporter:
		_supporter_pill.text = I18n.tf("coffee_supporter_ribbon", [BillingManager.total_coffees])
		_supporter_pill.visible = true
	else:
		_supporter_pill.visible = false


func _refresh_options() -> void:
	if not _is_monthly_tab:
		UITheme.style_button(_tab_once_btn, UITheme.GOLD_BG_HOVER, UITheme.GOLD_BG_HOVER, UITheme.GOLD_BG, UITheme.GOLD_TEXT, 13, UITheme.GOLD_BORDER, 1, 14, 12, 9)
		UITheme.style_ghost_button(_tab_monthly_btn, 14, 13)
	else:
		UITheme.style_ghost_button(_tab_once_btn, 14, 13)
		UITheme.style_button(_tab_monthly_btn, UITheme.GOLD_BG_HOVER, UITheme.GOLD_BG_HOVER, UITheme.GOLD_BG, UITheme.GOLD_TEXT, 13, UITheme.GOLD_BORDER, 1, 14, 12, 9)

	for child in _options_box.get_children():
		child.queue_free()

	var items: Array = [BillingManager.PRODUCT_SUB_MONTHLY] if _is_monthly_tab else BillingManager.PRODUCTS_INAPP

	for item in items:
		var dict_item: Dictionary = item
		var pid: String = str(dict_item["id"])
		var price_str := BillingManager.get_display_price(pid, str(dict_item["price"]))
		var is_sel := (pid == _selected_id)
		if is_sel:
			_selected_price = price_str
		_options_box.add_child(_create_tier_card(dict_item, price_str, is_sel))

	_update_pay_button()


func _create_tier_card(item: Dictionary, price_str: String, is_selected: bool) -> Button:
	var pid: String = str(item["id"])
	var btn := Button.new()
	btn.focus_mode = Control.FOCUS_NONE
	btn.custom_minimum_size = Vector2(0, 58)

	var bg := UITheme.GOLD_BG if is_selected else UITheme.BG_CARD_ALT
	var hover := UITheme.GOLD_BG_HOVER if is_selected else UITheme.BG_ELEVATED
	var border := UITheme.GOLD_BRIGHT if is_selected else UITheme.BORDER_SUBTLE
	var border_w := 2 if is_selected else 1
	UITheme.style_button(btn, bg, hover, bg, UITheme.TEXT_PRIMARY, 15, border, border_w, 15, 14, 10)
	UITheme.attach_juice(btn)

	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 14
	row.offset_right = -14
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 12)
	btn.add_child(row)

	var icon_col := UITheme.GOLD_BRIGHT if is_selected else UITheme.TEXT_SECONDARY
	row.add_child(VectorIcon.new(str(item["icon"]), 22.0, icon_col, 1.9))

	var text_col := VBoxContainer.new()
	text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_col.alignment = BoxContainer.ALIGNMENT_CENTER
	text_col.add_theme_constant_override("separation", 1)
	text_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(text_col)

	var t_lbl := UITheme.make_label(I18n.t(str(item["title_key"])), 15, UITheme.GOLD_TEXT if is_selected else UITheme.TEXT_PRIMARY, HORIZONTAL_ALIGNMENT_LEFT, true)
	text_col.add_child(t_lbl)

	var d_lbl := UITheme.make_label(I18n.t(str(item["desc_key"])), 12, UITheme.TEXT_SECONDARY)
	d_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_col.add_child(d_lbl)

	var price_lbl := UITheme.make_label(price_str, 15, UITheme.GOLD_BRIGHT if is_selected else UITheme.TEXT_PRIMARY, HORIZONTAL_ALIGNMENT_RIGHT, true)
	price_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(price_lbl)

	btn.pressed.connect(func() -> void:
		_selected_id = pid
		_selected_price = price_str
		_refresh_options()
	)
	return btn


func _update_pay_button() -> void:
	_pay_btn.disabled = _is_busy
	if _is_busy:
		_pay_btn.text = I18n.t("coffee_btn_busy")
	else:
		_pay_btn.text = I18n.tf("coffee_btn_pay", [_selected_price])

	UITheme.style_button(
		_pay_btn,
		UITheme.GOLD_PRIMARY,
		UITheme.GOLD_BRIGHT,
		UITheme.GOLD_PRIMARY.darkened(0.15),
		Color("#0C0F14"),
		16,
		UITheme.GOLD_BRIGHT,
		1,
		15,
		18,
		14,
		12,
		true
	)


func _on_pay_pressed() -> void:
	if _is_busy:
		return
	_is_busy = true
	_update_pay_button()
	BillingManager.request_support_purchase(_selected_id, _is_monthly_tab)


func _on_purchase_completed(_product_id: String, title: String) -> void:
	_is_busy = false
	_update_pay_button()
	_update_supporter_pill()
	SFXManager.play_coffee()
	_status_lbl.text = I18n.tf("coffee_thanks", [title])
	_status_lbl.add_theme_color_override("font_color", UITheme.SUCCESS)
	support_celebrated.emit(_pay_btn.get_global_rect().get_center())


func _on_purchase_failed(reason: String) -> void:
	_is_busy = false
	_update_pay_button()
	_status_lbl.text = reason
	_status_lbl.add_theme_color_override("font_color", ThemeManager.color_o)
