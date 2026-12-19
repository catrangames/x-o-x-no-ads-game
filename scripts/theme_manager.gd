extends Node

signal palette_changed(palette_id: String)

const SETTINGS_PATH := "user://settings.cfg"

const PALETTE_ORDER := ["cyber", "gold", "emerald"]

const PALETTES := {
	"cyber": {
		"name_key": "theme_cyber",
		"bg_dark": Color("#070A14"),
		"x_color": Color("#38BDF8"),
		"x_bright": Color("#7DD3FC"),
		"o_color": Color("#FB7185"),
		"o_bright": Color("#FDA4AF"),
		"nebula": Color("#8B5CF6")
	},
	"gold": {
		"name_key": "theme_gold",
		"bg_dark": Color("#0C0A08"),
		"x_color": Color("#FBBF24"),
		"x_bright": Color("#FDE68A"),
		"o_color": Color("#F43F5E"),
		"o_bright": Color("#FDA4AF"),
		"nebula": Color("#D97706")
	},
	"emerald": {
		"name_key": "theme_emerald",
		"bg_dark": Color("#060E0D"),
		"x_color": Color("#34D399"),
		"x_bright": Color("#6EE7B7"),
		"o_color": Color("#A78BFA"),
		"o_bright": Color("#DDD6FE"),
		"nebula": Color("#0EA5E9")
	}
}

var current_id: String = "cyber"

# Active dynamic palette values read across the app
var bg_dark: Color = Color("#070A14")
var color_x: Color = Color("#38BDF8")
var color_x_bright: Color = Color("#7DD3FC")
var color_x_soft: Color = Color(0.22, 0.74, 0.97, 0.16)
var color_o: Color = Color("#FB7185")
var color_o_bright: Color = Color("#FDA4AF")
var color_o_soft: Color = Color(0.98, 0.44, 0.52, 0.16)
var color_nebula: Color = Color("#8B5CF6")


func _ready() -> void:
	_load_palette()
	_apply_palette(current_id, false)


func cycle_palette() -> String:
	var idx := PALETTE_ORDER.find(current_id)
	var next_id: String = PALETTE_ORDER[(idx + 1) % PALETTE_ORDER.size()]
	_apply_palette(next_id, true)
	return next_id


func get_current_name() -> String:
	var p: Dictionary = PALETTES.get(current_id, PALETTES["cyber"])
	return I18n.t(str(p["name_key"]))


func _apply_palette(pid: String, save_and_emit: bool) -> void:
	if not PALETTES.has(pid):
		pid = "cyber"
	current_id = pid
	var p: Dictionary = PALETTES[pid]
	bg_dark = p["bg_dark"]
	color_x = p["x_color"]
	color_x_bright = p["x_bright"]
	color_x_soft = Color(color_x.r, color_x.g, color_x.b, 0.16)
	color_o = p["o_color"]
	color_o_bright = p["o_bright"]
	color_o_soft = Color(color_o.r, color_o.g, color_o.b, 0.16)
	color_nebula = p["nebula"]

	if save_and_emit:
		_save_palette()
		palette_changed.emit(current_id)


func _load_palette() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		var saved := str(cfg.get_value("theme", "palette", "cyber"))
		if PALETTES.has(saved):
			current_id = saved


func _save_palette() -> void:
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS_PATH)
	cfg.set_value("theme", "palette", current_id)
	cfg.save(SETTINGS_PATH)
