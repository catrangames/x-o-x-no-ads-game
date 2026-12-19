class_name XOXAI
extends RefCounted

enum Difficulty {
	EASY,
	MEDIUM,
	HARD
}

const WIN_PATTERNS := [
	[0, 1, 2], [3, 4, 5], [6, 7, 8],
	[0, 3, 6], [1, 4, 7], [2, 5, 8],
	[0, 4, 8], [2, 4, 6]
]


static func choose_move(board: Array[String], ai_mark: String, difficulty: Difficulty) -> int:
	var empty_cells := _get_empty(board)
	if empty_cells.is_empty():
		return -1

	var human_mark := "X" if ai_mark == "O" else "O"

	match difficulty:
		Difficulty.EASY:
			if randf() < 0.35:
				var win_idx := _find_immediate_move(board, ai_mark)
				if win_idx != -1:
					return win_idx
			return empty_cells[randi() % empty_cells.size()]

		Difficulty.MEDIUM:
			var win_idx := _find_immediate_move(board, ai_mark)
			if win_idx != -1:
				return win_idx
			if randf() < 0.80:
				var block_idx := _find_immediate_move(board, human_mark)
				if block_idx != -1:
					return block_idx
			if randf() < 0.55:
				return _best_minimax_move(board, ai_mark, human_mark)
			return empty_cells[randi() % empty_cells.size()]

		Difficulty.HARD:
			if empty_cells.size() == 9:
				var openings := [0, 2, 4, 6, 8]
				return openings[randi() % openings.size()]
			return _best_minimax_move(board, ai_mark, human_mark)

	return empty_cells[0]


static func choose_move_infinite(
	board: Array[String],
	x_queue: Array[int],
	o_queue: Array[int],
	ai_mark: String,
	difficulty: Difficulty
) -> int:
	var empty_cells := _get_empty(board)
	if empty_cells.is_empty():
		return -1

	var human_mark := "X" if ai_mark == "O" else "O"
	var ai_q: Array[int] = o_queue.duplicate() if ai_mark == "O" else x_queue.duplicate()
	var hu_q: Array[int] = x_queue.duplicate() if ai_mark == "O" else o_queue.duplicate()

	match difficulty:
		Difficulty.EASY:
			if randf() < 0.40:
				var w := _find_immediate_infinite_win(board, ai_q, ai_mark)
				if w != -1:
					return w
			return empty_cells[randi() % empty_cells.size()]

		Difficulty.MEDIUM:
			var w := _find_immediate_infinite_win(board, ai_q, ai_mark)
			if w != -1:
				return w
			if randf() < 0.82:
				var b := _find_immediate_infinite_win(board, hu_q, human_mark)
				if b != -1 and board[b] == "":
					return b
			if randf() < 0.60:
				return _best_infinite_move(board, x_queue, o_queue, ai_mark, human_mark, 4)
			return empty_cells[randi() % empty_cells.size()]

		Difficulty.HARD:
			if empty_cells.size() == 9:
				return 4
			return _best_infinite_move(board, x_queue, o_queue, ai_mark, human_mark, 6)

	return empty_cells[0]


static func check_winner(board: Array[String], allow_draw: bool = true) -> Dictionary:
	for pattern in WIN_PATTERNS:
		var a: int = pattern[0]
		var b: int = pattern[1]
		var c: int = pattern[2]
		if board[a] != "" and board[a] == board[b] and board[b] == board[c]:
			return {"winner": board[a], "line": [a, b, c]}
	if allow_draw:
		for cell in board:
			if cell == "":
				return {"winner": "", "line": []}
		return {"winner": "DRAW", "line": []}
	return {"winner": "", "line": []}


static func _get_empty(board: Array[String]) -> Array[int]:
	var out: Array[int] = []
	for i in range(9):
		if board[i] == "":
			out.append(i)
	return out


static func _find_immediate_move(board: Array[String], target_mark: String) -> int:
	for pattern in WIN_PATTERNS:
		var a: int = pattern[0]
		var b: int = pattern[1]
		var c: int = pattern[2]
		var marks := [board[a], board[b], board[c]]
		if marks.count(target_mark) == 2 and marks.count("") == 1:
			if board[a] == "":
				return a
			if board[b] == "":
				return b
			return c
	return -1


static func _find_immediate_infinite_win(board: Array[String], queue: Array[int], target_mark: String) -> int:
	var sim_board: Array[String] = board.duplicate()
	if queue.size() >= 3:
		var removed_idx: int = queue[0]
		sim_board[removed_idx] = ""
	for i in range(9):
		if board[i] == "":
			sim_board[i] = target_mark
			var res := check_winner(sim_board, false)
			sim_board[i] = ""
			if str(res["winner"]) == target_mark:
				return i
	return -1


static func _best_minimax_move(board: Array[String], ai_mark: String, human_mark: String) -> int:
	var best_score := -1000
	var best_moves: Array[int] = []

	for i in range(9):
		if board[i] == "":
			board[i] = ai_mark
			var score := _minimax(board, 0, false, ai_mark, human_mark)
			board[i] = ""
			if score > best_score:
				best_score = score
				best_moves = [i]
			elif score == best_score:
				best_moves.append(i)

	return best_moves[randi() % best_moves.size()]


static func _minimax(board: Array[String], depth: int, is_maximizing: bool, ai_mark: String, human_mark: String) -> int:
	var res := check_winner(board, true)
	var w: String = str(res["winner"])
	if w == ai_mark:
		return 10 - depth
	elif w == human_mark:
		return depth - 10
	elif w == "DRAW":
		return 0

	if is_maximizing:
		var best := -1000
		for i in range(9):
			if board[i] == "":
				board[i] = ai_mark
				best = maxi(best, _minimax(board, depth + 1, false, ai_mark, human_mark))
				board[i] = ""
		return best
	else:
		var best := 1000
		for i in range(9):
			if board[i] == "":
				board[i] = human_mark
				best = mini(best, _minimax(board, depth + 1, true, ai_mark, human_mark))
				board[i] = ""
		return best


static func _best_infinite_move(
	board: Array[String],
	x_queue: Array[int],
	o_queue: Array[int],
	ai_mark: String,
	human_mark: String,
	max_depth: int
) -> int:
	var sim_b: Array[String] = board.duplicate()
	var sim_x: Array[int] = x_queue.duplicate()
	var sim_o: Array[int] = o_queue.duplicate()

	var best_score := -10000
	var best_moves: Array[int] = []

	for i in range(9):
		if sim_b[i] != "":
			continue
		var q_ref: Array[int] = sim_o if ai_mark == "O" else sim_x
		var popped := -1
		if q_ref.size() >= 3:
			popped = q_ref[0]
			q_ref.remove_at(0)
			sim_b[popped] = ""
		sim_b[i] = ai_mark
		q_ref.append(i)

		var score := _ab_infinite(sim_b, sim_x, sim_o, 1, max_depth, -10000, 10000, false, ai_mark, human_mark)

		q_ref.pop_back()
		sim_b[i] = ""
		if popped != -1:
			q_ref.insert(0, popped)
			sim_b[popped] = ai_mark

		if score > best_score:
			best_score = score
			best_moves = [i]
		elif score == best_score:
			best_moves.append(i)

	if best_moves.is_empty():
		var fallback := _get_empty(board)
		return fallback[0] if not fallback.is_empty() else -1
	return best_moves[randi() % best_moves.size()]


static func _ab_infinite(
	board: Array[String],
	x_q: Array[int],
	o_q: Array[int],
	depth: int,
	max_depth: int,
	alpha: int,
	beta: int,
	is_max: bool,
	ai_mark: String,
	human_mark: String
) -> int:
	var res := check_winner(board, false)
	var w: String = str(res["winner"])
	if w == ai_mark:
		return 100 - depth
	elif w == human_mark:
		return depth - 100
	if depth >= max_depth:
		return _eval_infinite_heuristic(board, ai_mark, human_mark)

	var mover := ai_mark if is_max else human_mark
	var q_ref: Array[int] = o_q if mover == "O" else x_q

	if is_max:
		var best := -10000
		for i in range(9):
			if board[i] != "":
				continue
			var popped := -1
			if q_ref.size() >= 3:
				popped = q_ref[0]
				q_ref.remove_at(0)
				board[popped] = ""
			board[i] = mover
			q_ref.append(i)

			var val := _ab_infinite(board, x_q, o_q, depth + 1, max_depth, alpha, beta, false, ai_mark, human_mark)

			q_ref.pop_back()
			board[i] = ""
			if popped != -1:
				q_ref.insert(0, popped)
				board[popped] = mover

			best = maxi(best, val)
			alpha = maxi(alpha, best)
			if beta <= alpha:
				break
		return best
	else:
		var best := 10000
		for i in range(9):
			if board[i] != "":
				continue
			var popped := -1
			if q_ref.size() >= 3:
				popped = q_ref[0]
				q_ref.remove_at(0)
				board[popped] = ""
			board[i] = mover
			q_ref.append(i)

			var val := _ab_infinite(board, x_q, o_q, depth + 1, max_depth, alpha, beta, true, ai_mark, human_mark)

			q_ref.pop_back()
			board[i] = ""
			if popped != -1:
				q_ref.insert(0, popped)
				board[popped] = mover

			best = mini(best, val)
			beta = mini(beta, best)
			if beta <= alpha:
				break
		return best


static func _eval_infinite_heuristic(board: Array[String], ai_mark: String, human_mark: String) -> int:
	var score := 0
	if board[4] == ai_mark:
		score += 4
	elif board[4] == human_mark:
		score -= 4
	for pattern in WIN_PATTERNS:
		var a: int = pattern[0]
		var b: int = pattern[1]
		var c: int = pattern[2]
		var arr := [board[a], board[b], board[c]]
		var ai_cnt := arr.count(ai_mark)
		var hu_cnt := arr.count(human_mark)
		if ai_cnt == 2 and hu_cnt == 0:
			score += 8
		elif hu_cnt == 2 and ai_cnt == 0:
			score -= 9
	return score
