class_name UITheme
extends RefCounted

# Static Base & Glass Surface Palette
const BG_DARK := Color("#070A14")
const BG_CARD := Color(0.075, 0.098, 0.150, 0.84)
const BG_CARD_SOLID := Color("#121722")
const BG_CARD_ALT := Color(0.112, 0.145, 0.218, 0.90)
const BG_ELEVATED := Color(0.145, 0.188, 0.275, 0.94)
const BORDER_SUBTLE := Color(0.24, 0.31, 0.45, 0.46)
const BORDER_ACTIVE := Color(0.38, 0.48, 0.68, 0.74)

const TEXT_PRIMARY := Color("#F8FAFC")
const TEXT_SECONDARY := Color("#94A3B8")
const TEXT_MUTED := Color("#64748B")

# Default fallback constants (dynamic getters read active ThemeManager palette)
const COLOR_X := Color("#38BDF8")
const COLOR_X_BRIGHT := Color("#7DD3FC")
const COLOR_X_SOFT := Color(0.22, 0.74, 0.97, 0.16)
const COLOR_O := Color("#FB7185")
const COLOR_O_BRIGHT := Color("#FDA4AF")
const COLOR_O_SOFT := Color(0.98, 0.44, 0.52, 0.16)

# Luxury Smoked Gold / Coffee Palette
const GOLD_PRIMARY := Color("#F59E0B")
const GOLD_BRIGHT := Color("#FCD34D")
const GOLD_TEXT := Color("#FEF3C7")
const GOLD_BG := Color(0.18, 0.13, 0.055, 0.90)
const GOLD_BG_HOVER := Color(0.26, 0.19, 0.080, 0.95)
const GOLD_BORDER := Color(0.99, 0.80, 0.24, 0.65)

const SUCCESS := Color("#34D399")

const SHIMMER_SHADER_PATH := "res://shaders/gold_shimmer.gdshader"
const NEON_BORDER_SHADER_PATH := "res://shaders/neon_border.gdshader"

static var _font_regular: SystemFont = null
static var _font_bold: SystemFont = null


static func get_font(bold: bool = false) -> Font:
	if _font_regular == null:
		_font_regular = SystemFont.new()
		_font_regular.font_names = PackedStringArray([
			"Outfit", "Plus Jakarta Sans", "Segoe UI Variable Display",
			"SF Pro Display", "Inter", "Roboto", "Segoe UI"
		])
		_font_regular.font_weight = 500
		_font_regular.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
		_font_regular.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_AUTO

		_font_bold = SystemFont.new()
		_font_bold.font_names = _font_regular.font_names
		_font_bold.font_weight = 700
		_font_bold.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
		_font_bold.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_AUTO

	return _font_bold if bold else _font_regular


static func make_box(
	bg: Color,
	radius: int = 18,
	border_color: Color = Color.TRANSPARENT,
	border_width: int = 0,
	pad_x: int = 16,
	pad_y: int = 12,
	shadow_size: int = 0,
	shadow_alpha: float = 0.28,
	shadow_offset_y: float = 6.0
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	if border_width > 0:
		sb.border_color = border_color
		sb.set_border_width_all(border_width)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	if shadow_size > 0:
		sb.shadow_size = shadow_size
		sb.shadow_color = Color(0.0, 0.0, 0.0, shadow_alpha)
		sb.shadow_offset = Vector2(0.0, shadow_offset_y)
	sb.anti_aliasing = true
	sb.anti_aliasing_size = 1.2
	return sb


static func make_glass_card(radius: int = 22, border: Color = BORDER_SUBTLE, pad_x: int = 20, pad_y: int = 20) -> StyleBoxFlat:
	return make_box(BG_CARD, radius, border, 1, pad_x, pad_y, 20, 0.40, 10.0)


static func style_button(
	btn: Button,
	bg: Color,
	bg_hover: Color,
	bg_pressed: Color,
	text_color: Color = TEXT_PRIMARY,
	radius: int = 16,
	border_color: Color = Color.TRANSPARENT,
	border_width: int = 0,
	font_size: int = 16,
	pad_x: int = 16,
	pad_y: int = 12,
	shadow_size: int = 0,
	bold: bool = true
) -> void:
	var hover_border := border_color.lightened(0.20) if border_width > 0 else Color.TRANSPARENT
	btn.add_theme_stylebox_override("normal", make_box(bg, radius, border_color, border_width, pad_x, pad_y, shadow_size, 0.24, 4.0))
	btn.add_theme_stylebox_override("hover", make_box(bg_hover, radius, hover_border, border_width, pad_x, pad_y, shadow_size + 2 if shadow_size > 0 else 0, 0.30, 5.0))
	btn.add_theme_stylebox_override("pressed", make_box(bg_pressed, radius, border_color, border_width, pad_x, pad_y, 0, 0.0, 0.0))
	btn.add_theme_stylebox_override("disabled", make_box(bg.darkened(0.42), radius, border_color.darkened(0.4), border_width, pad_x, pad_y))
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	btn.add_theme_color_override("font_color", text_color)
	btn.add_theme_color_override("font_hover_color", text_color)
	btn.add_theme_color_override("font_pressed_color", text_color.darkened(0.08))
	btn.add_theme_color_override("font_disabled_color", TEXT_MUTED)
	btn.add_theme_font_override("font", get_font(bold))
	btn.add_theme_font_size_override("font_size", font_size)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


static func style_primary_button(btn: Button, accent: Color, font_size: int = 16) -> void:
	var bg := Color(accent.r, accent.g, accent.b, 0.19)
	var hover := Color(accent.r, accent.g, accent.b, 0.30)
	var pressed := Color(accent.r, accent.g, accent.b, 0.12)
	var border := Color(accent.r, accent.g, accent.b, 0.56)
	style_button(btn, bg, hover, pressed, TEXT_PRIMARY, 16, border, 1, font_size, 18, 14, 10, true)


static func style_ghost_button(btn: Button, font_size: int = 14, radius: int = 14) -> void:
	style_button(
		btn,
		BG_CARD,
		BG_CARD_ALT,
		Color(0.055, 0.072, 0.105, 0.90),
		TEXT_SECONDARY,
		radius,
		BORDER_SUBTLE,
		1,
		font_size,
		13,
		9,
		0,
		false
	)


static func style_gold_badge(btn: Button, font_size: int = 13) -> void:
	style_button(
		btn,
		GOLD_BG,
		GOLD_BG_HOVER,
		Color(0.14, 0.10, 0.04, 0.92),
		GOLD_TEXT,
		999,
		GOLD_BORDER,
		1,
		font_size,
		12,
		7,
		8,
		true
	)


static func attach_gold_shimmer(ctrl: Control, speed: float = 0.26, alpha: float = 0.42) -> void:
	if ctrl.has_node("_GoldShimmer"):
		return
	ctrl.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	var rect := ColorRect.new()
	rect.name = "_GoldShimmer"
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader: Shader = load(SHIMMER_SHADER_PATH)
	if shader != null:
		var mat := ShaderMaterial.new()
		mat.shader = shader
		mat.set_shader_parameter("speed", speed)
		mat.set_shader_parameter("sheen_color", Color(1.0, 0.93, 0.70, alpha))
		rect.material = mat
	ctrl.add_child(rect)


static func wrap_neon_card(
	panel: PanelContainer,
	primary: Color,
	secondary: Color,
	corner_radius: float = 24.0,
	speed: float = 1.05,
	thickness: float = 2.0
) -> Dictionary:
	var wrap := MarginContainer.new()
	wrap.add_theme_constant_override("margin_left", 0)
	wrap.add_theme_constant_override("margin_right", 0)
	wrap.add_theme_constant_override("margin_top", 0)
	wrap.add_theme_constant_override("margin_bottom", 0)
	wrap.add_child(panel)
	var mat := attach_neon_border(wrap, primary, secondary, corner_radius, speed, thickness)
	return {"wrapper": wrap, "mat": mat}


static func attach_neon_border(
	ctrl: Control,
	primary: Color,
	secondary: Color,
	corner_radius: float = 22.0,
	speed: float = 1.15,
	thickness: float = 2.2
) -> ShaderMaterial:
	var existing: Node = ctrl.get_node_or_null("_NeonBorder")
	if existing != null and existing is ColorRect:
		var existing_mat: Variant = (existing as ColorRect).material
		if existing_mat is ShaderMaterial:
			var sm := existing_mat as ShaderMaterial
			sm.set_shader_parameter("primary_color", primary)
			sm.set_shader_parameter("secondary_color", secondary)
			return sm

	var rect := ColorRect.new()
	rect.name = "_NeonBorder"
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.color = Color.WHITE
	var mat: ShaderMaterial = null
	var shader: Shader = load(NEON_BORDER_SHADER_PATH)
	if shader != null:
		mat = ShaderMaterial.new()
		mat.shader = shader
		mat.set_shader_parameter("rect_size", ctrl.size if ctrl.size.x > 1.0 else Vector2(340.0, 76.0))
		mat.set_shader_parameter("corner_radius", corner_radius)
		mat.set_shader_parameter("border_thickness", thickness)
		mat.set_shader_parameter("primary_color", primary)
		mat.set_shader_parameter("secondary_color", secondary)
		mat.set_shader_parameter("speed", speed)
		rect.material = mat
		ctrl.resized.connect(func() -> void:
			if mat != null and ctrl.size.x > 1.0:
				mat.set_shader_parameter("rect_size", ctrl.size)
		)
	ctrl.add_child(rect)
	return mat


static func attach_juice(btn: Button, play_tap: bool = true) -> void:
	if btn.has_meta("_aaa_juice"):
		return
	btn.set_meta("_aaa_juice", true)
	btn.resized.connect(func() -> void:
		btn.pivot_offset = btn.size * 0.5
	)
	btn.mouse_entered.connect(func() -> void:
		if btn.disabled:
			return
		btn.pivot_offset = btn.size * 0.5
		SFXManager.play_hover()
		var tw := btn.create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		tw.tween_property(btn, "scale", Vector2(1.022, 1.022), 0.12)
	)
	btn.mouse_exited.connect(func() -> void:
		var tw := btn.create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		tw.tween_property(btn, "scale", Vector2.ONE, 0.14)
	)
	btn.button_down.connect(func() -> void:
		if btn.disabled:
			return
		btn.pivot_offset = btn.size * 0.5
		var tw := btn.create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(btn, "scale", Vector2(0.960, 0.960), 0.07)
		if play_tap:
			SFXManager.play_tap()
	)
	btn.button_up.connect(func() -> void:
		var tw := btn.create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		tw.tween_property(btn, "scale", Vector2.ONE, 0.18)
	)


static func make_label(
	text_val: String,
	font_size: int = 16,
	color: Color = TEXT_PRIMARY,
	align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT,
	bold: bool = false
) -> Label:
	var lbl := Label.new()
	lbl.text = text_val
	lbl.horizontal_alignment = align
	lbl.add_theme_font_override("font", get_font(bold))
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	return lbl
