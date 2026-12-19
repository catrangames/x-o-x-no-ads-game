extends Node

signal profile_changed()
signal skin_changed(skin_id: String)

const SAVE_PATH := "user://profile.cfg"

const START_ELO := 800
const MIN_ELO := 400

# Bot ratings tuned like real chess bots — easy bot stops rewarding points quickly!
const BOT_RATINGS := {
	0: 700,   # Easy
	1: 1180,  # Medium
	2: 1680   # Impossible
}

const RANK_TIERS := [
	{"id": "bronze",      "min_elo": 0,    "name_key": "rank_bronze",      "color": Color("#CD7F32")},
	{"id": "silver",      "min_elo": 900,  "name_key": "rank_silver",      "color": Color("#CBD5E1")},
	{"id": "gold",        "min_elo": 1200, "name_key": "rank_gold",        "color": Color("#FBBF24")},
	{"id": "platinum",    "min_elo": 1500, "name_key": "rank_platinum",    "color": Color("#38BDF8")},
	{"id": "diamond",     "min_elo": 1800, "name_key": "rank_diamond",     "color": Color("#A78BFA")},
	{"id": "master",      "min_elo": 2100, "name_key": "rank_master",      "color": Color("#FB7185")},
	{"id": "grandmaster", "min_elo": 2400, "name_key": "rank_grandmaster", "color": Color("#FDE047")}
]

# Free unlockable X/O styles earned strictly via Peak ELO (zero paywalls!)
const SKINS := [
	{"id": "neon",        "unlock_elo": 0,    "name_key": "skin_neon"},
	{"id": "prism",       "unlock_elo": 900,  "name_key": "skin_prism"},
	{"id": "royal",       "unlock_elo": 1200, "name_key": "skin_royal"},
	{"id": "pulse",       "unlock_elo": 1500, "name_key": "skin_pulse"},
	{"id": "grandmaster", "unlock_elo": 1800, "name_key": "skin_gm"}
]

var elo: int = START_ELO
var peak_elo: int = START_ELO
var rated_matches: int = 0
var wins: int = 0
var losses: int = 0
var draws: int = 0
var best_streak: int = 0
var current_streak: int = 0
var selected_skin: String = "neon"


func _ready() -> void:
	_load_profile()


func get_bot_elo(difficulty_idx: int, rule_mode_str: String, is_blitz: bool) -> int:
	var base_elo: int = int(BOT_RATINGS.get(difficulty_idx, 1180))
	# Ultimate & Infinite demand deeper tactics, Blitz adds time pressure
	if rule_mode_str == "ultimate":
		base_elo += 140
	elif rule_mode_str == "infinite":
		base_elo += 60
	if is_blitz:
		base_elo += 50
	return base_elo


func get_tier_for_elo(rating: int) -> Dictionary:
	var chosen: Dictionary = RANK_TIERS[0]
	for tier in RANK_TIERS:
		if rating >= int(tier["min_elo"]):
			chosen = tier
	return chosen


func get_next_tier(rating: int) -> Dictionary:
	for tier in RANK_TIERS:
		if rating < int(tier["min_elo"]):
			return tier
	return {}


func get_rank_name(rating: int = -1) -> String:
	var r := elo if rating < 0 else rating
	var tier := get_tier_for_elo(r)
	return I18n.t(str(tier["name_key"]))


func get_rank_color(rating: int = -1) -> Color:
	var r := elo if rating < 0 else rating
	var tier := get_tier_for_elo(r)
	return tier["color"]


func is_skin_unlocked(skin_id: String) -> bool:
	for s in SKINS:
		if str(s["id"]) == skin_id:
			return peak_elo >= int(s["unlock_elo"])
	return false


func select_skin(skin_id: String) -> bool:
	if not is_skin_unlocked(skin_id):
		return false
	selected_skin = skin_id
	_save_profile()
	skin_changed.emit(selected_skin)
	profile_changed.emit()
	return true


func get_win_rate() -> int:
	if rated_matches <= 0:
		return 0
	return int(roundf((float(wins) / float(rated_matches)) * 100.0))


## Strict FIDE / Chess.com-style ELO calculation
## outcome: 1.0 = win, 0.5 = draw, 0.0 = loss
## weight: 1.0 = single match, 1.35 = First-to-3 Series, 0.85 = vs Bot (prevents easy bot farming!)
func record_rated_result(opponent_elo: int, outcome: float, weight: float = 1.0, is_online: bool = false) -> Dictionary:
	var old_elo := elo
	var old_tier_id := str(get_tier_for_elo(old_elo)["id"])

	# Dynamic K-factor matching competitive chess ladders
	var k_factor := 24.0
	if rated_matches < 10:
		k_factor = 36.0
	elif elo >= 1800:
		k_factor = 16.0
	elif elo >= 1400:
		k_factor = 20.0

	var effective_k := k_factor * weight
	if not is_online:
		# Slightly stricter gain vs bots to make climbing genuinely challenging
		effective_k *= 0.82

	var expected := 1.0 / (1.0 + pow(10.0, float(opponent_elo - elo) / 400.0))
	var raw_delta := effective_k * (outcome - expected)
	var delta := int(roundf(raw_delta))

	# Anti-farming rule: beating a vastly weaker bot (>320 ELO lower) yields 0
	if not is_online and outcome > 0.9 and (elo - opponent_elo) > 320:
		delta = 0
	elif outcome > 0.9 and delta == 0 and (elo - opponent_elo) <= 320:
		delta = 1
	elif outcome < 0.1 and delta == 0:
		delta = -1

	elo = maxi(MIN_ELO, elo + delta)
	var actual_delta := elo - old_elo
	var unlocked_new_skin := false
	var prev_peak := peak_elo
	if elo > peak_elo:
		peak_elo = elo
		for s in SKINS:
			var req: int = int(s["unlock_elo"])
			if req > prev_peak and req <= peak_elo:
				unlocked_new_skin = true

	rated_matches += 1
	if outcome > 0.9:
		wins += 1
		current_streak += 1
		best_streak = maxi(best_streak, current_streak)
	elif outcome < 0.1:
		losses += 1
		current_streak = 0
	else:
		draws += 1

	var new_tier := get_tier_for_elo(elo)
	var ranked_up := (str(new_tier["id"]) != old_tier_id and elo > old_elo)

	_save_profile()
	profile_changed.emit()

	return {
		"old_elo": old_elo,
		"new_elo": elo,
		"delta": actual_delta,
		"ranked_up": ranked_up,
		"new_rank_name": I18n.t(str(new_tier["name_key"])),
		"new_rank_color": new_tier["color"],
		"unlocked_skin": unlocked_new_skin
	}


func _load_profile() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		elo = maxi(MIN_ELO, int(cfg.get_value("rank", "elo", START_ELO)))
		peak_elo = maxi(elo, int(cfg.get_value("rank", "peak_elo", elo)))
		rated_matches = int(cfg.get_value("rank", "matches", 0))
		wins = int(cfg.get_value("rank", "wins", 0))
		losses = int(cfg.get_value("rank", "losses", 0))
		draws = int(cfg.get_value("rank", "draws", 0))
		best_streak = int(cfg.get_value("rank", "best_streak", 0))
		current_streak = int(cfg.get_value("rank", "current_streak", 0))
		var saved_skin := str(cfg.get_value("rank", "skin", "neon"))
		if is_skin_unlocked(saved_skin):
			selected_skin = saved_skin


func _save_profile() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("rank", "elo", elo)
	cfg.set_value("rank", "peak_elo", peak_elo)
	cfg.set_value("rank", "matches", rated_matches)
	cfg.set_value("rank", "wins", wins)
	cfg.set_value("rank", "losses", losses)
	cfg.set_value("rank", "draws", draws)
	cfg.set_value("rank", "best_streak", best_streak)
	cfg.set_value("rank", "current_streak", current_streak)
	cfg.set_value("rank", "skin", selected_skin)
	cfg.save(SAVE_PATH)
