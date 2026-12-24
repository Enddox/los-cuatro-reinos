class_name TacticsUnit
extends RefCounted

## One unit on the battlefield: PVP troop, adventure hero, summon, recruit or AI enemy.

enum Kind { TROOP, HERO, SUMMON, RECRUIT, ENEMY }

var id: int = -1
var team: int = 0
var unit_class: int = 0
var hp: int = 1
var max_hp: int = 1
var atk: int = 0
var def: int = 0
var move_range: int = 4
var min_range: int = 1
var max_range: int = 1
var row: int = 0
var col: int = 0
var done: bool = false
var move_left: int = 4
var attacked: bool = false
var initiative: int = 10
var owner_id: int = 0
var race: int = -1
var kind: int = Kind.TROOP
var label: String = ""


func _init(
		p_id: int = -1,
		p_team: int = 0,
		p_unit_class: int = 0,
		p_row: int = 0,
		p_col: int = 0
) -> void:
	id = p_id
	team = p_team
	unit_class = p_unit_class
	row = p_row
	col = p_col


func is_alive() -> bool:
	return hp > 0


func square_index() -> int:
	return row * 8 + col
