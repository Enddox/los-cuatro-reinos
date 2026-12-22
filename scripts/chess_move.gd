class_name ChessMove
extends RefCounted

## One chess move. `from` and `to` are board indices (row * 8 + col, row 0 = rank 8).

const FLAG_CAPTURE := 1
const FLAG_EN_PASSANT := 2
const FLAG_CASTLE_K := 4
const FLAG_CASTLE_Q := 8
const FLAG_DOUBLE_PUSH := 16
const FLAG_PROMOTION := 32

var from: int = 0
var to: int = 0
var promotion: int = 0
var flags: int = 0
var captured: int = 0


func _init(
		p_from: int = 0,
		p_to: int = 0,
		p_promotion: int = 0,
		p_flags: int = 0,
		p_captured: int = 0
) -> void:
	from = p_from
	to = p_to
	promotion = p_promotion
	flags = p_flags
	captured = p_captured


func is_capture() -> bool:
	return (flags & FLAG_CAPTURE) != 0


func is_castle() -> bool:
	return (flags & (FLAG_CASTLE_K | FLAG_CASTLE_Q)) != 0


func is_promotion() -> bool:
	return (flags & FLAG_PROMOTION) != 0


func same_as(other: ChessMove) -> bool:
	return from == other.from and to == other.to and promotion == other.promotion


func _to_string() -> String:
	var text := "%d->%d" % [from, to]
	if promotion != 0:
		text += "=%d" % promotion
	return text
