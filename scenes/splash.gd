extends Control
## Catran Games — Iconic Studio Splash Intro (~2.15s, tap to skip).
## Self-contained & reusable across all future Catran Games titles!

const NEXT_SCENE := "res://scenes/main.tscn"
const LOGO_PATH := "res://assets/ui/logo_catran_games.png"
const INTRO_SFX_PATH := "res://audio/sfx_catran_intro.wav"

var _t := 0.0
var _sheen := -0.4
var _halo_alpha := 0.0
var _exiting := false
var _ui_scale := 1.0
var _motes: Array[Dictionary] = []
var _logo_holder: Control
var _title_box: VBoxContainer
var _divider: ColorRect
var _fade_rect: ColorRect
var _intro_player: AudioStreamPlayer


class SplashBackdrop extends Control:
	var t: float = 0.0
	var halo_alpha: float = 0.0
	var ui_scale: float = 1.0
	var motes: Array[Dictionary] = []

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var c := Vector2(w * 0.5, h * 0.44)
		var s := ui_scale

		# Deep forest-emerald radial atmosphere matching the Catran Games emblem
		draw_rect(Rect2(Vector2.ZERO, size), Color("061310"))
		draw_circle(c, maxf(w, h) * 0.55, Color(0.05, 0.17, 0.14, 0.55))
		draw_circle(c, maxf(w, h) * 0.34, Color(0.08, 0.24, 0.18, 0.48))

		# Warm amber-gold radial aura behind the cedar medallion
		if halo_alpha > 0.005:
			var pulse := 1.0 + sin(t * 4.2) * 0.04
			draw_circle(c, 310.0 * s * pulse, Color(0.98, 0.68, 0.12, 0.09 * halo_alpha))
			draw_circle(c, 245.0 * s * pulse, Color(1.00, 0.78, 0.20, 0.16 * halo_alpha))
			draw_circle(c, 215.0 * s * pulse, Color(1.00, 0.85, 0.35, 0.12 * halo_alpha))

		# Gentle floating golden forest embers / pollen motes
		for m in motes:
			var mx: float = float(m["x"]) * w + sin(t * float(m["spd"]) + float(m["ph"])) * (18.0 * s)
			var my: float = fposmod(float(m["y"]) * h - t * (float(m["rise"]) * s), h)
			var r: float = float(m["r"]) * s
			var a: float = (0.20 + 0.30 * (0.5 + 0.5 * sin(t * 2.5 + float(m["ph"])))) * clampf(t * 1.4, 0.0, 1.0)
			draw_circle(Vector2(mx, my), r * 2.1, Color(1.0, 0.78, 0.22, a * 0.35))
			draw_circle(Vector2(mx, my), r, Color(1.0, 0.92, 0.62, a))


class LogoSheen extends Control:
	var sheen_pos: float = -0.4
	var ui_scale: float = 1.0

	func _draw() -> void:
		if sheen_pos < -0.25 or sheen_pos > 1.25:
			return
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.47
		# Crisp diagonal golden glint sweeping across the circular emblem
		var sx := lerpf(-r * 1.35, r * 1.35, sheen_pos)
		var band_w := 56.0 * ui_scale
		var pts := PackedVector2Array()
		var steps := 24
		# Clip-like intersection with circle by sampling vertical slices along diagonal
		for i in range(-steps, steps + 1):
			var frac := float(i) / float(steps)
			var y := frac * r
			var half_chord := sqrt(maxf(0.0, r * r - y * y))
			var x_center := sx + y * 0.42
			var x_l := clampf(x_center - band_w * 0.5, -half_chord, half_chord)
			pts.append(c + Vector2(x_l, y))
		for i in range(steps, -steps - 1, -1):
			var frac := float(i) / float(steps)
			var y := frac * r
			var half_chord := sqrt(maxf(0.0, r * r - y * y))
			var x_center := sx + y * 0.42
			var x_r := clampf(x_center + band_w * 0.5, -half_chord, half_chord)
			pts.append(c + Vector2(x_r, y))
		var fade := sin(clampf(sheen_pos, 0.0, 1.0) * PI)
		draw_colored_polygon(pts, Color(1.0, 0.96, 0.78, 0.28 * fade))


var _backdrop: SplashBackdrop
var _sheen_fx: LogoSheen


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	# Scale proportionally relative to the canonical 1080x1920 Catran Games splash layout
	var vp_size := get_viewport_rect().size
	_ui_scale = clampf(minf(vp_size.x / 1080.0, vp_size.y / 1920.0), 0.32, 1.5)
	var s := _ui_scale

	# Silence BGM briefly so the Catran Games studio jingle rings out crystal clear
	if has_node("/root/AudioManager"):
		get_node("/root/AudioManager").pause_bgm_for_intro()
	elif has_node("/root/SFXManager") and get_node("/root/SFXManager").has_method("pause_ambient_for_intro"):
		get_node("/root/SFXManager").pause_ambient_for_intro()

	var rng := RandomNumberGenerator.new()
	rng.seed = 20261215
	for i in 22:
		_motes.append({
			"x": rng.randf(),
			"y": rng.randf(),
			"r": rng.randf_range(2.2, 5.2),
			"spd": rng.randf_range(0.8, 1.9),
			"rise": rng.randf_range(22.0, 56.0),
			"ph": rng.randf_range(0.0, TAU),
		})

	_backdrop = SplashBackdrop.new()
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_backdrop.ui_scale = s
	_backdrop.motes = _motes
	add_child(_backdrop)

	# Centered Emblem Container (positioned at 44% height for balanced studio composition)
	var logo_sz := 420.0 * s
	_logo_holder = Control.new()
	_logo_holder.custom_minimum_size = Vector2(logo_sz, logo_sz)
	_logo_holder.size = Vector2(logo_sz, logo_sz)
	_logo_holder.pivot_offset = Vector2(logo_sz * 0.5, logo_sz * 0.5)
	_logo_holder.anchor_left = 0.5
	_logo_holder.anchor_right = 0.5
	_logo_holder.anchor_top = 0.44
	_logo_holder.anchor_bottom = 0.44
	_logo_holder.offset_left = -logo_sz * 0.5
	_logo_holder.offset_right = logo_sz * 0.5
	_logo_holder.offset_top = -logo_sz * 0.5
	_logo_holder.offset_bottom = logo_sz * 0.5
	_logo_holder.scale = Vector2(0.28, 0.28)
	_logo_holder.modulate.a = 0.0
	_logo_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_logo_holder)

	var logo_rect := TextureRect.new()
	logo_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	logo_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(LOGO_PATH):
		logo_rect.texture = load(LOGO_PATH)
	_logo_holder.add_child(logo_rect)

	_sheen_fx = LogoSheen.new()
	_sheen_fx.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sheen_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheen_fx.ui_scale = s
	_logo_holder.add_child(_sheen_fx)

	# Studio Wordmark below the emblem
	_title_box = VBoxContainer.new()
	_title_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_title_box.add_theme_constant_override("separation", maxi(4, int(roundf(14.0 * s))))
	_title_box.anchor_left = 0.0
	_title_box.anchor_right = 1.0
	_title_box.anchor_top = 0.58
	_title_box.anchor_bottom = 0.58
	_title_box.offset_top = 28.0 * s
	_title_box.offset_bottom = 220.0 * s
	_title_box.modulate.a = 0.0
	_title_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_title_box)

	var title_lbl := Label.new()
	title_lbl.text = "CATRAN GAMES"
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_override("font", UITheme.get_font(true))
	title_lbl.add_theme_font_size_override("font_size", maxi(20, int(roundf(66.0 * s))))
	title_lbl.add_theme_color_override("font_color", Color("fff4d4"))
	title_lbl.add_theme_color_override("font_outline_color", Color("0b1f1a"))
	title_lbl.add_theme_constant_override("outline_size", maxi(4, int(roundf(12.0 * s))))
	title_lbl.add_theme_color_override("font_shadow_color", Color(0.98, 0.68, 0.12, 0.45))
	title_lbl.add_theme_constant_override("shadow_offset_y", maxi(2, int(roundf(5.0 * s))))
	_title_box.add_child(title_lbl)

	var div_wrap := CenterContainer.new()
	_title_box.add_child(div_wrap)
	_divider = ColorRect.new()
	_divider.color = Color("f6a619")
	_divider.custom_minimum_size = Vector2(0.0, maxf(2.0, 5.0 * s))
	div_wrap.add_child(_divider)

	# Fullscreen fade curtain for buttery transition into Main Menu
	_fade_rect = ColorRect.new()
	_fade_rect.color = Color("040c0a")
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_rect.modulate.a = 0.0
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade_rect)

	_play_intro_sequence()


func _process(delta: float) -> void:
	_t += delta
	if _backdrop != null:
		_backdrop.t = _t
		_backdrop.halo_alpha = _halo_alpha
		_backdrop.queue_redraw()
	if _sheen_fx != null:
		_sheen_fx.sheen_pos = _sheen
		_sheen_fx.queue_redraw()


func _play_intro_sequence() -> void:
	# Play iconic Catran Games 4-note chime (AudioManager if available, otherwise direct AudioStreamPlayer)
	if has_node("/root/AudioManager"):
		get_node("/root/AudioManager").play_sfx("catran_intro", 0.0, -1.5)
	elif ResourceLoader.exists(INTRO_SFX_PATH):
		var muted := false
		if has_node("/root/SFXManager"):
			muted = bool(get_node("/root/SFXManager").get("is_muted"))
		if not muted:
			_intro_player = AudioStreamPlayer.new()
			_intro_player.stream = load(INTRO_SFX_PATH)
			_intro_player.volume_db = -1.5
			add_child(_intro_player)
			_intro_player.play()

	var tw := create_tween()
	# 1) Emblem punches in with juicy studio bounce + warm golden halo bloom
	tw.tween_property(_logo_holder, "scale", Vector2.ONE, 0.52).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_logo_holder, "modulate:a", 1.0, 0.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(self, "_halo_alpha", 1.0, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	# 2) Golden sheen sweeps across the cedar emblem + "CATRAN GAMES" glides in
	tw.tween_property(self, "_sheen", 1.25, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_property(_title_box, "modulate:a", 1.0, 0.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_title_box, "offset_top", 0.0, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_divider, "custom_minimum_size:x", 360.0 * _ui_scale, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	# 3) Hold briefly so the brand sinks in, then silky fade to Main Menu
	tw.tween_interval(1.05)
	tw.tween_callback(_finish_intro)


func _gui_input(event: InputEvent) -> void:
	if _t > 0.45:
		if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
			_finish_intro()
		elif event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
			_finish_intro()


func _finish_intro() -> void:
	if _exiting:
		return
	_exiting = true
	var tw := create_tween()
	tw.tween_property(_fade_rect, "modulate:a", 1.0, 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		if has_node("/root/AudioManager"):
			get_node("/root/AudioManager").resume_bgm_after_intro()
		elif has_node("/root/SFXManager") and get_node("/root/SFXManager").has_method("resume_ambient_after_intro"):
			get_node("/root/SFXManager").resume_ambient_after_intro()
		get_tree().change_scene_to_file(NEXT_SCENE))
