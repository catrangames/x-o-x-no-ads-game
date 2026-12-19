class_name UltimateAI
extends RefCounted

const WIN_PATTERNS := [
	[0, 1, 2], [3, 4, 5], [6, 7, 8],
	[0, 3, 6], [1, 4, 7], [2, 5, 8],
	[0, 4, 8], [2, 4, 6]
]

const POS_WEIGHTS := [3, 1, 3, 1, 5, 1, 3, 1, 3]


static func choose_move(
	sub_boards: Array,
	macro_board: Array[String],
	active_sub: int,
	ai_mark: String,
	difficulty: XOXAI.Difficulty
) -> Dictionary:
	var legal := _get_legal_moves(sub_boards, macro_board, active_sub)
	if legal.is_empty():
		return {"sub": -1, "cell": -1}

	var human_mark := "X" if ai_mark == "O" else "O"

	match difficulty:
		XOXAI.Difficulty.EASY:
			if randf() < 0.35:
				var quick_win := _find_sub_win_move(sub_boards, macro_board, legal, ai_mark)
				if quick_win.has("sub"):
					return quick_win
			return legal[randi() % legal.size()]

		XOXAI.Difficulty.MEDIUM:
			return _best_move_scored(sub_boards, macro_board, legal, ai_mark, human_mark, 1, 0.16)

		XOXAI.Difficulty.HARD:
			return _best_move_scored(sub_boards, macro_board, legal, ai_mark, human_mark, 2, 0.0)

	return legal[0]


static func _best_move_scored(
	sub_boards: Array,
	macro_board: Array[String],
	legal: Array[Dictionary],
	ai_mark: String,
	human_mark: String,
	lookahead_plies: int,
	noise_chance: float
) -> Dictionary:
	# Deep-copy boards once for zero-allocation-churn simulation
	var sim_subs: Array = []
	for s in range(9):
		var src_arr: Array = sub_boards[s]
		var copy_arr: Array[String] = []
		for c in range(9):
			copy_arr.append(str(src_arr[c]))
		sim_subs.append(copy_arr)
	var sim_macro: Array[String] = macro_board.duplicate()

	if noise_chance > 0.0 and randf() < noise_chance:
		return legal[randi() % legal.size()]

	var best_score := -999999
	var best_list: Array[Dictionary] = []

	for mv in legal:
		var s_idx: int = int(mv["sub"])
		var c_idx: int = int(mv["cell"])
		var sub_arr: Array[String] = sim_subs[s_idx]
		var prev_macro: String = sim_macro[s_idx]

		sub_arr[c_idx] = ai_mark
		var sub_status := _eval_mini_status(sub_arr)
		if sub_status != "":
			sim_macro[s_idx] = sub_status

		var next_active := c_idx if sim_macro[c_idx] == "" else -1
		var score := _eval_state(sim_subs, sim_macro, next_active, ai_mark, human_mark)

		# 2nd ply: simulate opponent's strongest immediate reply
		if lookahead_plies >= 2 and abs(score) < 50000:
			var opp_legal := _get_legal_moves(sim_subs, sim_macro, next_active)
			if not opp_legal.is_empty():
				var worst_for_ai := 999999
				for omv in opp_legal:
					var os: int = int(omv["sub"])
					var oc: int = int(omv["cell"])
					var o_sub: Array[String] = sim_subs[os]
					var o_prev_m: String = sim_macro[os]
					o_sub[oc] = human_mark
					var o_st := _eval_mini_status(o_sub)
					if o_st != "":
						sim_macro[os] = o_st
					var o_next := oc if sim_macro[oc] == "" else -1
					var reply_score := _eval_state(sim_subs, sim_macro, o_next, ai_mark, human_mark)
					o_sub[oc] = ""
					sim_macro[os] = o_prev_m
					if reply_score < worst_for_ai:
						worst_for_ai = reply_score
					if worst_for_ai <= best_score:
						break
				score = worst_for_ai

		sub_arr[c_idx] = ""
		sim_macro[s_idx] = prev_macro

		if score > best_score:
			best_score = score
			best_list = [mv]
		elif score == best_score:
			best_list.append(mv)

	return best_list[randi() % best_list.size()]


static func _eval_state(
	sim_subs: Array,
	sim_macro: Array[String],
	next_active: int,
	ai_mark: String,
	human_mark: String
) -> int:
	var mw := _check_line_winner(sim_macro)
	if mw == ai_mark:
		return 100000
	elif mw == human_mark:
		return -100000

	var score := 0

	# Macro board control + 2-in-a-row synergy
	for i in range(9):
		if sim_macro[i] == ai_mark:
			score += 65 + POS_WEIGHTS[i] * 14
		elif sim_macro[i] == human_mark:
			score -= 65 + POS_WEIGHTS[i] * 14

	for pat in WIN_PATTERNS:
		var a: String = sim_macro[pat[0]]
		var b: String = sim_macro[pat[1]]
		var c: String = sim_macro[pat[2]]
		var arr := [a, b, c]
		var ai_c := arr.count(ai_mark)
		var hu_c := arr.count(human_mark)
		var dr_c := arr.count("DRAW")
		if dr_c == 0:
			if ai_c == 2 and hu_c == 0:
				score += 290
			elif hu_c == 2 and ai_c == 0:
				score -= 320

	# Mini-board local threats & center control
	for s in range(9):
		if sim_macro[s] != "":
			continue
		var sub_arr: Array[String] = sim_subs[s]
		var weight_mult := 2 if s == 4 else 1
		if sub_arr[4] == ai_mark:
			score += 8 * weight_mult
		elif sub_arr[4] == human_mark:
			score -= 8 * weight_mult
		for pat in WIN_PATTERNS:
			var arr2 := [sub_arr[pat[0]], sub_arr[pat[1]], sub_arr[pat[2]]]
			var a2 := arr2.count(ai_mark)
			var h2 := arr2.count(human_mark)
			if a2 == 2 and h2 == 0:
				score += 18 * weight_mult
			elif h2 == 2 and a2 == 0:
				score -= 20 * weight_mult

	# Strongly avoid handing the opponent a Free Move!
	if next_active == -1:
		score -= 75
	else:
		# Penalize sending opponent to a sub-board they can immediately win
		var target_sub: Array[String] = sim_subs[next_active]
		if _has_immediate_win(target_sub, human_mark):
			score -= 130

	return score


static func _get_legal_moves(sub_boards: Array, macro_board: Array[String], active_sub: int) -> Array[Dictionary]:
	var moves: Array[Dictionary] = []
	var target_subs: Array[int] = []
	if active_sub >= 0 and active_sub < 9 and macro_board[active_sub] == "":
		target_subs.append(active_sub)
	else:
		for s in range(9):
			if macro_board[s] == "":
				target_subs.append(s)

	for s in target_subs:
		var sub_arr: Array = sub_boards[s]
		for c in range(9):
			if str(sub_arr[c]) == "":
				moves.append({"sub": s, "cell": c})
	return moves


static func _find_sub_win_move(sub_boards: Array, macro_board: Array[String], legal: Array[Dictionary], mark: String) -> Dictionary:
	for mv in legal:
		var s: int = int(mv["sub"])
		var c: int = int(mv["cell"])
		if macro_board[s] != "":
			continue
		var arr: Array = sub_boards[s]
		var old_v: String = str(arr[c])
		arr[c] = mark
		var w := _check_line_winner_untyped(arr)
		arr[c] = old_v
		if w == mark:
			return mv
	return {}


static func _has_immediate_win(sub_arr: Array[String], mark: String) -> bool:
	for pat in WIN_PATTERNS:
		var arr := [sub_arr[pat[0]], sub_arr[pat[1]], sub_arr[pat[2]]]
		if arr.count(mark) == 2 and arr.count("") == 1:
			return true
	return false


static func _eval_mini_status(sub_arr: Array[String]) -> String:
	var w := _check_line_winner(sub_arr)
	if w != "":
		return w
	for v in sub_arr:
		if v == "":
			return ""
	return "DRAW"


static func _check_line_winner(arr: Array[String]) -> String:
	for pat in WIN_PATTERNS:
		var a: int = pat[0]
		var b: int = pat[1]
		var c: int = pat[2]
		if arr[a] != "" and arr[a] != "DRAW" and arr[a] == arr[b] and arr[b] == arr[c]:
			return arr[a]
	return ""


static func _check_line_winner_untyped(arr: Array) -> String:
	for pat in WIN_PATTERNS:
		var a: String = str(arr[pat[0]])
		var b: String = str(arr[pat[1]])
		var c: String = str(arr[pat[2]])
		if a != "" and a != "DRAW" and a == b and b == c:
			return a
	return ""
