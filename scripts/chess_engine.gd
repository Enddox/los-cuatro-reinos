class_name ChessEngine
extends RefCounted

## Complete chess rules engine without scene-tree dependencies.
## Board index = row * 8 + col, where row 0 is rank 8 and col 0 is file a.
## Implements castling, en passant, promotion, checks, checkmate, stalemate,
## fifty-move rule, threefold repetition, insufficient material, FEN, SAN and history.

const WHITE := 0
const BLACK := 1
const EMPTY := 0
const PAWN := 1
const KNIGHT := 2
const BISHOP := 3
const ROOK := 4
const QUEEN := 5
const KING := 6

const CASTLE_WK := 1
const CASTLE_WQ := 2
const CASTLE_BK := 4
const CASTLE_BQ := 8
const ALL_CASTLING := CASTLE_WK | CASTLE_WQ | CASTLE_BK | CASTLE_BQ

const START_FEN := "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1"
const FILE_CHARS := "abcdefgh"
const PIECE_LETTERS: Array[String] = ["", "P", "N", "B", "R", "Q", "K", "", "", "P", "N", "B", "R", "Q", "K"]
const PIECE_FEN_CHARS: Array[String] = ["", "P", "N", "B", "R", "Q", "K", "", "", "p", "n", "b", "r", "q", "k"]

const KNIGHT_DELTAS: Array[Vector2i] = [
	Vector2i(-2, -1), Vector2i(-2, 1), Vector2i(-1, -2), Vector2i(-1, 2),
	Vector2i(1, -2), Vector2i(1, 2), Vector2i(2, -1), Vector2i(2, 1),
]
const KING_DELTAS: Array[Vector2i] = [
	Vector2i(-1, -1), Vector2i(-1, 0), Vector2i(-1, 1), Vector2i(0, -1),
	Vector2i(0, 1), Vector2i(1, -1), Vector2i(1, 0), Vector2i(1, 1),
]
const BISHOP_DIRS: Array[Vector2i] = [
	Vector2i(-1, -1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(1, 1),
]
const ROOK_DIRS: Array[Vector2i] = [
	Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1),
]

const PROMOTION_CHOICES: Array[int] = [QUEEN, ROOK, BISHOP, KNIGHT]

var board: PackedInt32Array = PackedInt32Array()
var side_to_move: int = WHITE
var castling: int = ALL_CASTLING
var en_passant: int = -1
var halfmove_clock: int = 0
var fullmove_number: int = 1
var king_square: Array[int] = [60, 4]

var history: Array[ChessMove] = []
var history_san: Array[String] = []
var history_undos: Array = []
var position_counts: Dictionary = {}


func _init(fen: String = START_FEN) -> void:
	board.resize(64)
	board.fill(EMPTY)
	load_fen(fen)


static func other_color(color: int) -> int:
	return color ^ 1


static func make_piece(color: int, ptype: int) -> int:
	return ptype if color == WHITE else ptype + 8


static func piece_color(piece: int) -> int:
	return WHITE if piece < 8 else BLACK


static func piece_type(piece: int) -> int:
	return piece & 7


static func square_name(square: int) -> String:
	if square < 0 or square > 63:
		return "?"
	return FILE_CHARS[square & 7] + str(8 - (square >> 3))


static func parse_square(name: String) -> int:
	if name.length() != 2:
		return -1
	var col := name.unicode_at(0) - 97
	var rank_number := name.unicode_at(1) - 49
	if col < 0 or col > 7 or rank_number < 0 or rank_number > 7:
		return -1
	return (7 - rank_number) * 8 + col


static func move_to_uci(move: ChessMove) -> String:
	var text := square_name(move.from) + square_name(move.to)
	if move.promotion != 0:
		text += PIECE_LETTERS[move.promotion].to_lower()
	return text


func reset() -> void:
	load_fen(START_FEN)


func load_fen(fen: String) -> bool:
	var parts := fen.strip_edges().split(" ", false)
	if parts.size() < 4:
		return false
	var rows := parts[0].split("/")
	if rows.size() != 8:
		return false

	var new_board := PackedInt32Array()
	new_board.resize(64)
	new_board.fill(EMPTY)
	for row in 8:
		var line := rows[row]
		var col := 0
		for index in line.length():
			var ch := line.substr(index, 1)
			if ch >= "1" and ch <= "8":
				col += ch.to_int()
			else:
				var piece := _piece_from_fen_char(ch)
				if piece == EMPTY or col > 7:
					return false
				new_board[row * 8 + col] = piece
				col += 1
		if col != 8:
			return false

	var new_side := WHITE
	if parts[1] == "b":
		new_side = BLACK
	elif parts[1] != "w":
		return false

	var new_castling := 0
	if parts[2] != "-":
		for index in parts[2].length():
			match parts[2].substr(index, 1):
				"K": new_castling |= CASTLE_WK
				"Q": new_castling |= CASTLE_WQ
				"k": new_castling |= CASTLE_BK
				"q": new_castling |= CASTLE_BQ
				_: return false

	var new_en_passant := -1
	if parts[3] != "-":
		new_en_passant = parse_square(parts[3])
		if new_en_passant < 0:
			return false

	var new_halfmove := 0
	if parts.size() >= 5:
		new_halfmove = parts[4].to_int()
	var new_fullmove := 1
	if parts.size() >= 6:
		new_fullmove = maxi(1, parts[5].to_int())

	var white_kings := 0
	var black_kings := 0
	for square in 64:
		var piece := new_board[square]
		if piece_type(piece) == KING and piece != EMPTY:
			if piece_color(piece) == WHITE:
				white_kings += 1
			else:
				black_kings += 1
	if white_kings != 1 or black_kings != 1:
		return false

	board = new_board
	side_to_move = new_side
	castling = new_castling
	en_passant = new_en_passant
	halfmove_clock = maxi(0, new_halfmove)
	fullmove_number = new_fullmove
	for square in 64:
		var piece := board[square]
		if piece_type(piece) == KING and piece != EMPTY:
			king_square[piece_color(piece)] = square
	history.clear()
	history_san.clear()
	history_undos.clear()
	position_counts.clear()
	position_counts[position_key()] = 1
	return true


static func _piece_from_fen_char(ch: String) -> int:
	match ch:
		"P": return PAWN
		"N": return KNIGHT
		"B": return BISHOP
		"R": return ROOK
		"Q": return QUEEN
		"K": return KING
		"p": return 8 + PAWN
		"n": return 8 + KNIGHT
		"b": return 8 + BISHOP
		"r": return 8 + ROOK
		"q": return 8 + QUEEN
		"k": return 8 + KING
	return EMPTY


func to_fen() -> String:
	var rows := PackedStringArray()
	for row in 8:
		var line := ""
		var empty_count := 0
		for col in 8:
			var piece := board[row * 8 + col]
			if piece == EMPTY:
				empty_count += 1
			else:
				if empty_count > 0:
					line += str(empty_count)
					empty_count = 0
				line += PIECE_FEN_CHARS[piece]
		if empty_count > 0:
			line += str(empty_count)
		rows.append(line)
	var side := "w" if side_to_move == WHITE else "b"
	var ep := "-" if en_passant < 0 else square_name(en_passant)
	return "%s %s %s %s %d %d" % [
		"/".join(rows),
		side,
		_castling_string(),
		ep,
		halfmove_clock,
		fullmove_number,
	]


func _castling_string() -> String:
	if castling == 0:
		return "-"
	var text := ""
	if (castling & CASTLE_WK) != 0:
		text += "K"
	if (castling & CASTLE_WQ) != 0:
		text += "Q"
	if (castling & CASTLE_BK) != 0:
		text += "k"
	if (castling & CASTLE_BQ) != 0:
		text += "q"
	return text


func position_key() -> String:
	var ep_key := "-"
	if en_passant >= 0:
		for move in generate_legal_moves():
			if (move.flags & ChessMove.FLAG_EN_PASSANT) != 0:
				ep_key = square_name(en_passant)
				break
	var rows := PackedStringArray()
	for row in 8:
		var line := ""
		for col in 8:
			line += PIECE_FEN_CHARS[board[row * 8 + col]]
		rows.append(line)
	return "%s %s %s %s" % [
		"/".join(rows),
		"w" if side_to_move == WHITE else "b",
		_castling_string(),
		ep_key,
	]


func is_square_attacked(square: int, by_color: int) -> bool:
	var row := square >> 3
	var col := square & 7
	var offset := 0 if by_color == WHITE else 8
	var opponent_pawn := offset + PAWN
	var opponent_knight := offset + KNIGHT
	var opponent_bishop := offset + BISHOP
	var opponent_rook := offset + ROOK
	var opponent_queen := offset + QUEEN
	var opponent_king := offset + KING

	if by_color == WHITE:
		var pawn_row := row + 1
		if pawn_row < 8:
			if col > 0 and board[pawn_row * 8 + col - 1] == opponent_pawn:
				return true
			if col < 7 and board[pawn_row * 8 + col + 1] == opponent_pawn:
				return true
	else:
		var pawn_row := row - 1
		if pawn_row >= 0:
			if col > 0 and board[pawn_row * 8 + col - 1] == opponent_pawn:
				return true
			if col < 7 and board[pawn_row * 8 + col + 1] == opponent_pawn:
				return true

	for delta in KNIGHT_DELTAS:
		var nr := row + delta.x
		var nc := col + delta.y
		if nr >= 0 and nr < 8 and nc >= 0 and nc < 8:
			if board[nr * 8 + nc] == opponent_knight:
				return true

	for delta in KING_DELTAS:
		var nr := row + delta.x
		var nc := col + delta.y
		if nr >= 0 and nr < 8 and nc >= 0 and nc < 8:
			if board[nr * 8 + nc] == opponent_king:
				return true

	for direction in ROOK_DIRS:
		var nr := row + direction.x
		var nc := col + direction.y
		while nr >= 0 and nr < 8 and nc >= 0 and nc < 8:
			var piece := board[nr * 8 + nc]
			if piece != EMPTY:
				if piece == opponent_rook or piece == opponent_queen:
					return true
				break
			nr += direction.x
			nc += direction.y

	for direction in BISHOP_DIRS:
		var nr := row + direction.x
		var nc := col + direction.y
		while nr >= 0 and nr < 8 and nc >= 0 and nc < 8:
			var piece := board[nr * 8 + nc]
			if piece != EMPTY:
				if piece == opponent_bishop or piece == opponent_queen:
					return true
				break
			nr += direction.x
			nc += direction.y

	return false


func is_in_check(color: int) -> bool:
	return is_square_attacked(king_square[color], other_color(color))


func _add_pawn_move(
		moves: Array[ChessMove],
		from: int,
		to: int,
		promotion_row: int,
		captured: int,
		flags: int
) -> void:
	if (to >> 3) == promotion_row:
		var promotion_flags := flags | ChessMove.FLAG_PROMOTION
		for promotion in PROMOTION_CHOICES:
			moves.append(ChessMove.new(from, to, promotion, promotion_flags, captured))
	else:
		moves.append(ChessMove.new(from, to, 0, flags, captured))


func _generate_pawn_moves(from: int, color: int, moves: Array[ChessMove]) -> void:
	var row := from >> 3
	var col := from & 7
	var direction := -1 if color == WHITE else 1
	var start_row := 6 if color == WHITE else 1
	var promotion_row := 0 if color == WHITE else 7
	var one_row := row + direction
	if one_row < 0 or one_row > 7:
		return

	var one_square := one_row * 8 + col
	if board[one_square] == EMPTY:
		_add_pawn_move(moves, from, one_square, promotion_row, EMPTY, 0)
		if row == start_row:
			var two_square := (row + direction * 2) * 8 + col
			if board[two_square] == EMPTY:
				moves.append(ChessMove.new(from, two_square, 0, ChessMove.FLAG_DOUBLE_PUSH, EMPTY))

	for dc in [-1, 1]:
		var nc: int = col + int(dc)
		if nc < 0 or nc > 7:
			continue
		var capture_square: int = one_row * 8 + nc
		var target := board[capture_square]
		if target != EMPTY and piece_color(target) != color:
			_add_pawn_move(moves, from, capture_square, promotion_row, target, ChessMove.FLAG_CAPTURE)
		elif capture_square == en_passant:
			var captured := make_piece(other_color(color), PAWN)
			moves.append(
					ChessMove.new(
							from,
							capture_square,
							0,
							ChessMove.FLAG_CAPTURE | ChessMove.FLAG_EN_PASSANT,
							captured
					)
			)


func _generate_step_moves(
		from: int,
		color: int,
		deltas: Array[Vector2i],
		moves: Array[ChessMove]
) -> void:
	var row := from >> 3
	var col := from & 7
	for delta in deltas:
		var nr := row + delta.x
		var nc := col + delta.y
		if nr < 0 or nr > 7 or nc < 0 or nc > 7:
			continue
		var target_square := nr * 8 + nc
		var target := board[target_square]
		if target == EMPTY:
			moves.append(ChessMove.new(from, target_square))
		elif piece_color(target) != color:
			moves.append(ChessMove.new(from, target_square, 0, ChessMove.FLAG_CAPTURE, target))


func _generate_sliding_moves(
		from: int,
		color: int,
		directions: Array[Vector2i],
		moves: Array[ChessMove]
) -> void:
	var row := from >> 3
	var col := from & 7
	for direction in directions:
		var nr := row + direction.x
		var nc := col + direction.y
		while nr >= 0 and nr < 8 and nc >= 0 and nc < 8:
			var target_square := nr * 8 + nc
			var target := board[target_square]
			if target == EMPTY:
				moves.append(ChessMove.new(from, target_square))
			else:
				if piece_color(target) != color:
					moves.append(ChessMove.new(from, target_square, 0, ChessMove.FLAG_CAPTURE, target))
				break
			nr += direction.x
			nc += direction.y


func _generate_castling_moves(from: int, color: int, moves: Array[ChessMove]) -> void:
	var opponent := other_color(color)
	if color == WHITE:
		if from != 60:
			return
		if (castling & CASTLE_WK) != 0 \
				and board[63] == make_piece(WHITE, ROOK) \
				and board[61] == EMPTY and board[62] == EMPTY:
			if not is_square_attacked(60, opponent) \
					and not is_square_attacked(61, opponent) \
					and not is_square_attacked(62, opponent):
				moves.append(ChessMove.new(60, 62, 0, ChessMove.FLAG_CASTLE_K))
		if (castling & CASTLE_WQ) != 0 \
				and board[56] == make_piece(WHITE, ROOK) \
				and board[59] == EMPTY and board[58] == EMPTY and board[57] == EMPTY:
			if not is_square_attacked(60, opponent) \
					and not is_square_attacked(59, opponent) \
					and not is_square_attacked(58, opponent):
				moves.append(ChessMove.new(60, 58, 0, ChessMove.FLAG_CASTLE_Q))
	else:
		if from != 4:
			return
		if (castling & CASTLE_BK) != 0 \
				and board[7] == make_piece(BLACK, ROOK) \
				and board[5] == EMPTY and board[6] == EMPTY:
			if not is_square_attacked(4, opponent) \
					and not is_square_attacked(5, opponent) \
					and not is_square_attacked(6, opponent):
				moves.append(ChessMove.new(4, 6, 0, ChessMove.FLAG_CASTLE_K))
		if (castling & CASTLE_BQ) != 0 \
				and board[0] == make_piece(BLACK, ROOK) \
				and board[3] == EMPTY and board[2] == EMPTY and board[1] == EMPTY:
			if not is_square_attacked(4, opponent) \
					and not is_square_attacked(3, opponent) \
					and not is_square_attacked(2, opponent):
				moves.append(ChessMove.new(4, 2, 0, ChessMove.FLAG_CASTLE_Q))


func _generate_pseudo_moves(color: int) -> Array[ChessMove]:
	var moves: Array[ChessMove] = []
	for from in 64:
		var piece := board[from]
		if piece == EMPTY or piece_color(piece) != color:
			continue
		var ptype := piece_type(piece)
		match ptype:
			PAWN:
				_generate_pawn_moves(from, color, moves)
			KNIGHT:
				_generate_step_moves(from, color, KNIGHT_DELTAS, moves)
			BISHOP:
				_generate_sliding_moves(from, color, BISHOP_DIRS, moves)
			ROOK:
				_generate_sliding_moves(from, color, ROOK_DIRS, moves)
			QUEEN:
				_generate_sliding_moves(from, color, BISHOP_DIRS, moves)
				_generate_sliding_moves(from, color, ROOK_DIRS, moves)
			KING:
				_generate_step_moves(from, color, KING_DELTAS, moves)
				_generate_castling_moves(from, color, moves)
	return moves


func generate_legal_moves(color: int = -1) -> Array[ChessMove]:
	var moving_color := side_to_move if color < 0 else color
	var legal: Array[ChessMove] = []
	for move in _generate_pseudo_moves(moving_color):
		var undo := make_move(move)
		if not is_in_check(moving_color):
			legal.append(move)
		unmake_move(move, undo)
	return legal


func generate_capture_moves(color: int = -1) -> Array[ChessMove]:
	var captures: Array[ChessMove] = []
	for move in generate_legal_moves(color):
		if move.captured != EMPTY or move.promotion == QUEEN:
			captures.append(move)
	return captures


func _clear_rook_right(square: int, rights: int) -> int:
	match square:
		63: return rights & ~CASTLE_WK
		56: return rights & ~CASTLE_WQ
		7: return rights & ~CASTLE_BK
		0: return rights & ~CASTLE_BQ
	return rights


func _en_passant_captured_square(move: ChessMove, mover_color: int) -> int:
	var to_row := move.to >> 3
	var to_col := move.to & 7
	if mover_color == WHITE:
		return (to_row + 1) * 8 + to_col
	return (to_row - 1) * 8 + to_col


func make_move(move: ChessMove) -> Array:
	var piece := board[move.from]
	var color := piece_color(piece)
	var ptype := piece_type(piece)
	var undo: Array = [move.captured, castling, en_passant, halfmove_clock, fullmove_number]

	var rights := castling
	if ptype == KING:
		if color == WHITE:
			rights &= ~(CASTLE_WK | CASTLE_WQ)
		else:
			rights &= ~(CASTLE_BK | CASTLE_BQ)
	rights = _clear_rook_right(move.from, rights)
	rights = _clear_rook_right(move.to, rights)
	castling = rights

	if (move.flags & ChessMove.FLAG_EN_PASSANT) != 0:
		board[_en_passant_captured_square(move, color)] = EMPTY
	elif move.captured != EMPTY:
		board[move.to] = EMPTY

	board[move.from] = EMPTY
	if move.promotion != 0:
		board[move.to] = make_piece(color, move.promotion)
	else:
		board[move.to] = piece

	if (move.flags & ChessMove.FLAG_CASTLE_K) != 0:
		if color == WHITE:
			board[63] = EMPTY
			board[61] = make_piece(WHITE, ROOK)
		else:
			board[7] = EMPTY
			board[5] = make_piece(BLACK, ROOK)
	elif (move.flags & ChessMove.FLAG_CASTLE_Q) != 0:
		if color == WHITE:
			board[56] = EMPTY
			board[59] = make_piece(WHITE, ROOK)
		else:
			board[0] = EMPTY
			board[3] = make_piece(BLACK, ROOK)

	if ptype == KING:
		king_square[color] = move.to

	if (move.flags & ChessMove.FLAG_DOUBLE_PUSH) != 0:
		en_passant = (move.from + move.to) >> 1
	else:
		en_passant = -1

	if ptype == PAWN or move.captured != EMPTY:
		halfmove_clock = 0
	else:
		halfmove_clock += 1
	if color == BLACK:
		fullmove_number += 1
	side_to_move = other_color(color)
	return undo


func unmake_move(move: ChessMove, undo: Array) -> void:
	var color := other_color(side_to_move)

	if (move.flags & ChessMove.FLAG_CASTLE_K) != 0:
		if color == WHITE:
			board[61] = EMPTY
			board[63] = make_piece(WHITE, ROOK)
		else:
			board[5] = EMPTY
			board[7] = make_piece(BLACK, ROOK)
	elif (move.flags & ChessMove.FLAG_CASTLE_Q) != 0:
		if color == WHITE:
			board[59] = EMPTY
			board[56] = make_piece(WHITE, ROOK)
		else:
			board[3] = EMPTY
			board[0] = make_piece(BLACK, ROOK)

	var moved_piece := board[move.to]
	board[move.to] = EMPTY
	if move.promotion != 0:
		board[move.from] = make_piece(color, PAWN)
	else:
		board[move.from] = moved_piece

	if (move.flags & ChessMove.FLAG_EN_PASSANT) != 0:
		board[_en_passant_captured_square(move, color)] = move.captured
	elif move.captured != EMPTY:
		board[move.to] = move.captured

	if piece_type(moved_piece) == KING:
		king_square[color] = move.from

	castling = undo[1]
	en_passant = undo[2]
	halfmove_clock = undo[3]
	fullmove_number = undo[4]
	side_to_move = color


func _san_for_move(move: ChessMove, legal_moves: Array[ChessMove]) -> String:
	var text := ""
	if (move.flags & ChessMove.FLAG_CASTLE_K) != 0:
		text = "O-O"
	elif (move.flags & ChessMove.FLAG_CASTLE_Q) != 0:
		text = "O-O-O"
	else:
		var piece := board[move.from]
		var ptype := piece_type(piece)
		if ptype == PAWN:
			if (move.flags & ChessMove.FLAG_CAPTURE) != 0:
				text += FILE_CHARS[move.from & 7] + "x"
			text += square_name(move.to)
			if move.promotion != 0:
				text += "=" + PIECE_LETTERS[move.promotion]
		else:
			text = PIECE_LETTERS[ptype]
			var ambiguous := false
			var same_file := false
			var same_rank := false
			for other in legal_moves:
				if other.from == move.from or other.to != move.to:
					continue
				if piece_type(board[other.from]) != ptype:
					continue
				ambiguous = true
				if (other.from & 7) == (move.from & 7):
					same_file = true
				if (other.from >> 3) == (move.from >> 3):
					same_rank = true
			if ambiguous:
				if not same_file:
					text += FILE_CHARS[move.from & 7]
				elif not same_rank:
					text += str(8 - (move.from >> 3))
				else:
					text += square_name(move.from)
			if (move.flags & ChessMove.FLAG_CAPTURE) != 0:
				text += "x"
			text += square_name(move.to)

	var undo := make_move(move)
	var opponent := side_to_move
	if is_in_check(opponent):
		if generate_legal_moves(opponent).is_empty():
			text += "#"
		else:
			text += "+"
	unmake_move(move, undo)
	return text


func push_move(move: ChessMove) -> String:
	var legal_moves := generate_legal_moves()
	var san := _san_for_move(move, legal_moves)
	var undo := make_move(move)
	history.append(move)
	history_san.append(san)
	history_undos.append(undo)
	var key := position_key()
	position_counts[key] = int(position_counts.get(key, 0)) + 1
	return san


func find_legal_move(from: int, to: int, promotion: int = 0) -> ChessMove:
	for move in generate_legal_moves():
		if move.from == from and move.to == to and move.promotion == promotion:
			return move
	return null


func push_uci(uci: String) -> bool:
	if uci.length() < 4:
		return false
	var from := parse_square(uci.substr(0, 2))
	var to := parse_square(uci.substr(2, 2))
	if from < 0 or to < 0:
		return false
	var promotion := 0
	if uci.length() >= 5:
		match uci.substr(4, 1).to_lower():
			"q": promotion = QUEEN
			"r": promotion = ROOK
			"b": promotion = BISHOP
			"n": promotion = KNIGHT
			_: return false
	var move := find_legal_move(from, to, promotion)
	if move == null:
		return false
	push_move(move)
	return true


func undo_move() -> ChessMove:
	if history.is_empty():
		return null
	var key := position_key()
	var count := int(position_counts.get(key, 0)) - 1
	if count <= 0:
		position_counts.erase(key)
	else:
		position_counts[key] = count
	var move: ChessMove = history.pop_back()
	history_san.pop_back()
	var undo: Array = history_undos.pop_back()
	unmake_move(move, undo)
	return move


func is_insufficient_material() -> bool:
	var bishop_count := 0
	var knight_count := 0
	var same_bishop_color := true
	var bishop_parity := -1
	for square in 64:
		var piece := board[square]
		if piece == EMPTY:
			continue
		var ptype := piece_type(piece)
		if ptype == KING:
			continue
		if ptype == KNIGHT:
			knight_count += 1
		elif ptype == BISHOP:
			bishop_count += 1
			var parity := ((square >> 3) + (square & 7)) & 1
			if bishop_parity < 0:
				bishop_parity = parity
			elif bishop_parity != parity:
				same_bishop_color = false
		else:
			return false
	if knight_count + bishop_count <= 1:
		return true
	if knight_count == 0 and same_bishop_color:
		return true
	return false


func get_game_result() -> Dictionary:
	var legal_moves := generate_legal_moves()
	if legal_moves.is_empty():
		if is_in_check(side_to_move):
			return {"over": true, "result": other_color(side_to_move), "reason": "checkmate"}
		return {"over": true, "result": -1, "reason": "stalemate"}
	if halfmove_clock >= 100:
		return {"over": true, "result": -1, "reason": "fifty_move"}
	if int(position_counts.get(position_key(), 0)) >= 3:
		return {"over": true, "result": -1, "reason": "threefold"}
	if is_insufficient_material():
		return {"over": true, "result": -1, "reason": "insufficient_material"}
	return {"over": false, "result": -1, "reason": ""}


func perft(depth: int) -> int:
	if depth <= 0:
		return 1
	var total := 0
	var moves := generate_legal_moves()
	if depth == 1:
		return moves.size()
	for move in moves:
		var undo := make_move(move)
		total += perft(depth - 1)
		unmake_move(move, undo)
	return total
