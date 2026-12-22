class_name TacticsUnit
extends RefCounted

## One PVP unit. Only two classes exist: Warrior (melee, range 1) and Archer (range 2).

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
