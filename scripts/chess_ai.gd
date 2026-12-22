class_name ChessAi
extends RefCounted

## Alpha-beta chess opponent with material + piece-square evaluation and
## capture quiescence. It searches iteratively under a time budget so the
## interface stays responsive even at the deepest level.

const MATE_SCORE := 100000.0
const INF_SCORE := 200000.0
const TIME_CHECK_MASK := 255

const MATERIAL: Array[int] = [0, 100, 320, 330, 500, 900, 0]
const BISHOP_PAIR_BONUS := 28

# Tables are written from White's perspective with index 0 = a8 (top-left).
const PST_PAWN: Array[int] = [
	0, 0, 0, 0, 0, 0, 0, 0,
	50, 50, 50, 50, 50, 50, 50, 50,
	10, 10, 20, 30, 30, 20, 10, 10,
	5, 5, 10, 25, 25, 10, 5, 5,
	0, 0, 0, 20, 20, 0, 0, 0,
	5, -5, -10, 0, 0, -10, -5, 5,
	5, 10, 10, -20, -20, 10, 10, 5,
	0, 0, 0, 0, 0, 0, 0, 0,
]
const PST_KNIGHT: Array[int] = [
	-50, -40, -30, -30, -30, -30, -40, -50,
	-40, -20, 0, 0, 0, 0, -20, -40,
	-30, 0, 10, 15, 15, 10, 0, -30,
	-30, 5, 15, 20, 20, 15, 5, -30,
	-30, 0, 15, 20, 20, 15, 0, -30,
	-30, 5, 10, 15, 15, 10, 5, -30,
	-40, -20, 0, 5, 5, 0, -20, -40,
	-50, -40, -30, -30, -30, -30, -40, -50,
]
const PST_BISHOP: Array[int] = [
	-20, -10, -10, -10, -10, -10, -10, -20,
	-10, 0, 0, 0, 0, 0, 0, -10,
	-10, 0, 5, 10, 10, 5, 0, -10,
	-10, 5, 5, 10, 10, 5, 5, -10,
	-10, 0, 10, 10, 10, 10, 0, -10,
	-10, 10, 10, 10, 10, 10, 10, -10,
	-10, 5, 0, 0, 0, 0, 5, -10,
	-20, -10, -10, -10, -10, -10, -10, -20,
]
const PST_ROOK: Array[int] = [
	0, 0, 0, 0, 0, 0, 0, 0,
	5, 10, 10, 10, 10, 10, 10, 5,
	-5, 0, 0, 0, 0, 0, 0, -5,
	-5, 0, 0, 0, 0, 0, 0, -5,
	-5, 0, 0, 0, 0, 0, 0, -5,
	-5, 0, 0, 0, 0, 0, 0, -5,
	-5, 0, 0, 0, 0, 0, 0, -5,
	0, 0, 0, 5, 5, 0, 0, 0,
]
const PST_QUEEN: Array[int] = [
	-20, -10, -10, -5, -5, -10, -10, -20,
	-10, 0, 0, 0, 0, 0, 0, -10,
	-10, 0, 5, 5, 5, 5, 0, -10,
	-5, 0, 5, 5, 5, 5, 0, -5,
	0, 0, 5, 5, 5, 5, 0, -5,
	-10, 5, 5, 5, 5, 5, 0, -10,
	-10, 0, 5, 0, 0, 0, 0, -10,
	-20, -10, -10, -5, -5, -10, -10, -20,
]
const PST_KING: Array[int] = [
	-30, -40, -40, -50, -50, -40, -40, -30,
	-30, -40, -40, -50, -50, -40, -40, -30,
	-30, -40, -40, -50, -50, -40, -40, -30,
	-30, -40, -40, -50, -50, -40, -40, -30,
	-20, -30, -30, -40, -40, -30, -30, -20,
	-10, -20, -20, -20, -20, -20, -20, -10,
	20, 20, 0, 0, 0, 0, 20, 20,
	20, 30, 10, 0, 0, 10, 30, 20,
]

var _deadline_ms: int = 0
var _nodes: int = 0
var _aborted: bool = false
var _rng := RandomNumberGenerator.new()


func _init(seed_value: int = 0) -> void:
	if seed_value != 0:
		_rng.seed = seed_value
	else:
		_rng.randomize()


func choose_move(engine: ChessEngine, max_depth: int = 2, time_budget_ms: int = 700) -> ChessMove:
	var root_moves := engine.generate_legal_moves()
	if root_moves.is_empty():
		return null

	_deadline_ms = Time.get_ticks_msec() + time_budget_ms
	_nodes = 0
	_aborted = false
	for index in range(root_moves.size() - 1, 0, -1):
		var swap_index := _rng.randi_range(0, index)
		var temporary := root_moves[index]
		root_moves[index] = root_moves[swap_index]
		root_moves[swap_index] = temporary
	_sort_moves(engine.board, root_moves)

	var best_move: ChessMove = root_moves[0]
	for depth in range(1, max_depth + 1):
		var iteration_best: ChessMove = null
		var iteration_score := -INF_SCORE
		var alpha := -INF_SCORE
		for move in root_moves:
			var undo := engine.make_move(move)
			var score := -_negamax(engine, depth - 1, -INF_SCORE, -alpha, 1)
			engine.unmake_move(move, undo)
			if _aborted:
				break
			if score > iteration_score:
				iteration_score = score
				iteration_best = move
			if score > alpha:
				alpha = score
		if _aborted or iteration_best == null:
			break
		best_move = iteration_best
		if iteration_score >= MATE_SCORE - 100.0:
			break
		root_moves.erase(best_move)
		root_moves.push_front(best_move)
	return best_move


func _negamax(engine: ChessEngine, depth: int, alpha: float, beta: float, ply: int) -> float:
	_nodes += 1
	if (_nodes & TIME_CHECK_MASK) == 0 and Time.get_ticks_msec() >= _deadline_ms:
		_aborted = true
		return 0.0
	if depth <= 0:
		return _quiescence(engine, alpha, beta, ply)

	var moves := engine.generate_legal_moves()
	if moves.is_empty():
		if engine.is_in_check(engine.side_to_move):
			return -MATE_SCORE + float(ply)
		return 0.0

	_sort_moves(engine.board, moves)
	var best := -INF_SCORE
	for move in moves:
		var undo := engine.make_move(move)
		var score := -_negamax(engine, depth - 1, -beta, -alpha, ply + 1)
		engine.unmake_move(move, undo)
		if _aborted:
			return 0.0
		if score > best:
			best = score
		if best > alpha:
			alpha = best
		if alpha >= beta:
			break
	return best


func _quiescence(engine: ChessEngine, alpha: float, beta: float, ply: int) -> float:
	_nodes += 1
	if (_nodes & TIME_CHECK_MASK) == 0 and Time.get_ticks_msec() >= _deadline_ms:
		_aborted = true
		return 0.0

	var side_sign := 1.0 if engine.side_to_move == ChessEngine.WHITE else -1.0
	var stand_pat := evaluate(engine) * side_sign
	if stand_pat >= beta:
		return beta
	if stand_pat > alpha:
		alpha = stand_pat

	var captures := engine.generate_capture_moves()
	if captures.is_empty():
		return alpha
	_sort_moves(engine.board, captures)
	for move in captures:
		var undo := engine.make_move(move)
		var score := -_quiescence(engine, -beta, -alpha, ply + 1)
		engine.unmake_move(move, undo)
		if _aborted:
			return 0.0
		if score >= beta:
			return beta
		if score > alpha:
			alpha = score
	return alpha


func evaluate(engine: ChessEngine) -> float:
	var score := 0.0
	var white_bishops := 0
	var black_bishops := 0
	var board := engine.board
	for square in 64:
		var piece := board[square]
		if piece == ChessEngine.EMPTY:
			continue
		var color := ChessEngine.piece_color(piece)
		var ptype := ChessEngine.piece_type(piece)
		var table_index := square if color == ChessEngine.WHITE else (square ^ 56)
		var value := float(MATERIAL[ptype] + _piece_square_bonus(ptype, table_index))
		if color == ChessEngine.WHITE:
			score += value
			if ptype == ChessEngine.BISHOP:
				white_bishops += 1
		else:
			score -= value
			if ptype == ChessEngine.BISHOP:
				black_bishops += 1
	if white_bishops >= 2:
		score += BISHOP_PAIR_BONUS
	if black_bishops >= 2:
		score -= BISHOP_PAIR_BONUS
	return score


static func _piece_square_bonus(ptype: int, table_index: int) -> int:
	match ptype:
		ChessEngine.PAWN: return PST_PAWN[table_index]
		ChessEngine.KNIGHT: return PST_KNIGHT[table_index]
		ChessEngine.BISHOP: return PST_BISHOP[table_index]
		ChessEngine.ROOK: return PST_ROOK[table_index]
		ChessEngine.QUEEN: return PST_QUEEN[table_index]
		ChessEngine.KING: return PST_KING[table_index]
	return 0


func _sort_moves(board: PackedInt32Array, moves: Array[ChessMove]) -> void:
	moves.sort_custom(func(a: ChessMove, b: ChessMove) -> bool:
		return _order_value(board, a) > _order_value(board, b)
	)


static func _order_value(board: PackedInt32Array, move: ChessMove) -> int:
	var score := 0
	if move.captured != ChessEngine.EMPTY:
		var attacker := ChessEngine.piece_type(board[move.from])
		score += 10 * MATERIAL[ChessEngine.piece_type(move.captured)] - MATERIAL[attacker] + 10000
	if move.promotion != 0:
		score += MATERIAL[move.promotion]
	if move.is_castle():
		score += 40
	return score
