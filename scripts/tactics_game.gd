class_name TacticsGame
extends RefCounted

## Pure turn-based PVP rules for Los Cuatro Reinos. No AI and no scene-tree dependencies.

enum Team { BLUE = 0, RED = 1 }
enum UnitClass { WARRIOR = 0, ARCHER = 1, MAGE = 2, ROGUE = 3, LANCER = 4, HEALER = 5 }
enum Terrain { GRASS = 0, STONE = 1, WATER = 2, ROCK = 3 }

const GRID_SIZE := 8

const TERRAIN_ROWS: Array[String] = [
	".r....r.",
	"........",
	"........",
	"sswwwwss",
	"sswwwwss",
	"........",
	"........",
	".r....r.",
]

# team, class, row, col
const SPAWN_DATA: Array = [
	[Team.BLUE, UnitClass.WARRIOR, 6, 2],
	[Team.BLUE, UnitClass.WARRIOR, 6, 5],
	[Team.BLUE, UnitClass.ARCHER, 5, 4],
	[Team.RED, UnitClass.WARRIOR, 1, 2],
	[Team.RED, UnitClass.WARRIOR, 1, 5],
	[Team.RED, UnitClass.ARCHER, 2, 3],
]

const WARRIOR_STATS := {"hp": 24, "atk": 9, "defense": 3, "move": 4, "min_range": 1, "max_range": 1}
const ARCHER_STATS := {"hp": 18, "atk": 8, "defense": 1, "move": 4, "min_range": 1, "max_range": 3}
const PVP_CLASS_ATTRIBUTES: Dictionary = {
	UnitClass.WARRIOR: {"strength": 2, "dexterity": 1, "intelligence": 1, "luck": 1},
	UnitClass.ARCHER: {"strength": 1, "dexterity": 2, "intelligence": 1, "luck": 1},
	UnitClass.MAGE: {"strength": 1, "dexterity": 1, "intelligence": 2, "luck": 1},
	UnitClass.ROGUE: {"strength": 1, "dexterity": 2, "intelligence": 1, "luck": 1},
	UnitClass.LANCER: {"strength": 2, "dexterity": 1, "intelligence": 1, "luck": 1},
	UnitClass.HEALER: {"strength": 0, "dexterity": 2, "intelligence": 2, "luck": 1},
}

const TEAM_NAMES: Array[String] = ["Azul", "Rojo"]
const CLASS_NAMES: Array[String] = ["Guerrero", "Arquero", "Mago", "Pícaro", "Lancer", "Healer"]
const DIRECTIONS: Array[Vector2i] = [
	Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)
]
const MOVE_DIRECTIONS: Array[Vector2i] = [
	Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1),
	Vector2i(-1, -1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(1, 1)
]

static var test_roll_provider: Callable = Callable()

var terrain: PackedInt32Array = PackedInt32Array()
var units: Array[TacticsUnit] = []
var active_team: int = Team.BLUE
var turn_number: int = 1
var winner: int = -1
var use_movement_points: bool = false
var turn_order: Array[int] = []
var turn_roll_log: Array[Dictionary] = []
var active_unit_id: int = -1
var _roll_rng := RandomNumberGenerator.new()


func _init() -> void:
	reset()


func reset(roll_seed: int = -1) -> void:
	use_movement_points = false
	terrain.resize(GRID_SIZE * GRID_SIZE)
	terrain.fill(Terrain.GRASS)
	for row in GRID_SIZE:
		var line: String = TERRAIN_ROWS[row]
		for col in GRID_SIZE:
			match line.substr(col, 1):
				"r": terrain[row * GRID_SIZE + col] = Terrain.ROCK
				"w": terrain[row * GRID_SIZE + col] = Terrain.WATER
				"s": terrain[row * GRID_SIZE + col] = Terrain.STONE
				_: terrain[row * GRID_SIZE + col] = Terrain.GRASS

	units.clear()
	turn_order.clear()
	turn_roll_log.clear()
	active_unit_id = -1
	var next_id := 1
	for entry in SPAWN_DATA:
		var team: int = entry[0]
		var unit_class: int = entry[1]
		var row: int = entry[2]
		var col: int = entry[3]
		var unit := TacticsUnit.new(next_id, team, unit_class, row, col)
		var stats: Dictionary = WARRIOR_STATS if unit_class == UnitClass.WARRIOR else ARCHER_STATS
		unit.max_hp = int(stats["hp"])
		unit.hp = unit.max_hp
		unit.atk = int(stats["atk"])
		unit.def = int(stats["defense"])
		unit.move_range = int(stats["move"])
		unit.min_range = int(stats["min_range"])
		unit.max_range = int(stats["max_range"])
		var attrs: Dictionary = PVP_CLASS_ATTRIBUTES.get(unit_class, PVP_CLASS_ATTRIBUTES[UnitClass.WARRIOR])
		for attribute in DiceRoll.ATTRIBUTES:
			unit.set_attribute(attribute, int(attrs.get(attribute, 0)))
		unit.done = false
		unit.move_left = unit.move_range
		unit.attacked = false
		unit.owner_id = team
		unit.kind = TacticsUnit.Kind.TROOP
		units.append(unit)
		next_id += 1

	turn_number = 1
	winner = -1
	_roll_turn_order(roll_seed)
	if active_unit_id < 0 and not turn_order.is_empty():
		active_unit_id = turn_order[0]
	var first := active_unit()
	active_team = first.team if first != null else Team.BLUE


func _roll_turn_order(seed_value: int = -1) -> void:
	if seed_value >= 0:
		_roll_rng.seed = seed_value
	elif not test_roll_provider.is_valid():
		_roll_rng.randomize()
	turn_roll_log = DiceRoll.roll_order(units, _roll_rng, test_roll_provider)
	turn_order = DiceRoll.sort_units_by_order(units)


func active_unit() -> TacticsUnit:
	return unit_by_id(active_unit_id)


func is_active_unit(unit: TacticsUnit) -> bool:
	return unit != null and unit.is_alive() and unit.id == active_unit_id


func _advance_turn_pvp() -> bool:
	if winner != -1:
		return false
	var start_index := 0
	if active_unit_id >= 0:
		var current_index := turn_order.find(active_unit_id)
		if current_index >= 0:
			start_index = current_index + 1
	var next_index := -1
	for index in range(start_index, turn_order.size()):
		var candidate := unit_by_id(turn_order[index])
		if candidate != null and candidate.is_alive() and not candidate.done and not is_unowned_recruit(candidate):
			next_index = index
			break
	if next_index == -1:
		turn_number += 1
		for unit in units:
			if unit.is_alive() and not is_unowned_recruit(unit):
				unit.done = false
				unit.attacked = false
				if use_movement_points:
					unit.move_left = unit.move_range
		for index in turn_order.size():
			var candidate := unit_by_id(turn_order[index])
			if candidate != null and candidate.is_alive() and not is_unowned_recruit(candidate):
				next_index = index
				break
	if next_index == -1:
		active_unit_id = -1
		return true
	active_unit_id = turn_order[next_index]
	var next_unit := active_unit()
	if next_unit != null:
		active_team = next_unit.team
	return true


func next_unit_id() -> int:
	var highest := 0
	for unit in units:
		highest = maxi(highest, unit.id)
	return highest + 1


func add_unit(p_team: int, p_unit_class: int, p_row: int, p_col: int, p_owner_id: int = 0) -> TacticsUnit:
	var unit := TacticsUnit.new(next_unit_id(), p_team, p_unit_class, p_row, p_col)
	unit.owner_id = p_owner_id
	units.append(unit)
	return unit


func unit_by_id(unit_id: int) -> TacticsUnit:
	for unit in units:
		if unit.id == unit_id:
			return unit
	return null


static func other_team(team: int) -> int:
	return Team.RED if team == Team.BLUE else Team.BLUE


static func team_name(team: int) -> String:
	return TEAM_NAMES[team]


static func class_name_for(unit_class: int) -> String:
	return CLASS_NAMES[unit_class]


static func in_bounds(row: int, col: int) -> bool:
	return row >= 0 and row < GRID_SIZE and col >= 0 and col < GRID_SIZE


func terrain_at(row: int, col: int) -> int:
	return terrain[row * GRID_SIZE + col]


func terrain_at_square(square: int) -> int:
	return terrain[square]


func is_passable(row: int, col: int) -> bool:
	if not in_bounds(row, col):
		return false
	var tile := terrain_at(row, col)
	return tile != Terrain.WATER and tile != Terrain.ROCK


func unit_at(row: int, col: int) -> TacticsUnit:
	for unit in units:
		if unit.is_alive() and unit.row == row and unit.col == col:
			return unit
	return null


func unit_at_square(square: int) -> TacticsUnit:
	return unit_at(square >> 3, square & 7)


func living_units(team: int = -1) -> Array[TacticsUnit]:
	var result: Array[TacticsUnit] = []
	for unit in units:
		if unit.is_alive() and (team < 0 or unit.team == team):
			result.append(unit)
	return result


func has_living_units(team: int) -> bool:
	for unit in units:
		if unit.is_alive() and unit.team == team:
			return true
	return false


func _build_move_distances(unit: TacticsUnit, ignore_turn: bool = false) -> PackedInt32Array:
	var distances := PackedInt32Array()
	distances.resize(GRID_SIZE * GRID_SIZE)
	distances.fill(-1)
	if unit == null or not unit.is_alive():
		return distances
	var points := unit.move_range
	if use_movement_points and not ignore_turn:
		points = mini(unit.move_left, unit.move_range)
	points = maxi(0, points)
	var start := unit.row * GRID_SIZE + unit.col
	distances[start] = 0
	var queue: Array[int] = [start]
	var head := 0
	while head < queue.size():
		var current := queue[head]
		head += 1
		var distance := distances[current]
		if distance >= points:
			continue
		var row := current >> 3
		var col := current & 7
		for direction in MOVE_DIRECTIONS:
			var nr := row + direction.x
			var nc := col + direction.y
			if not in_bounds(nr, nc):
				continue
			var ns := nr * GRID_SIZE + nc
			if distances[ns] != -1:
				continue
			if not is_passable(nr, nc):
				continue
			if unit_at(nr, nc) != null:
				continue
			distances[ns] = distance + 1
			queue.append(ns)
	return distances


func reachable_tiles(unit: TacticsUnit, ignore_turn: bool = false) -> Array[int]:
	var result: Array[int] = []
	var distances := _build_move_distances(unit, ignore_turn)
	for square in GRID_SIZE * GRID_SIZE:
		if distances[square] > 0:
			result.append(square)
	return result


func move_cost_to(unit: TacticsUnit, target_row: int, target_col: int, ignore_turn: bool = false) -> int:
	if not in_bounds(target_row, target_col):
		return -1
	var distances := _build_move_distances(unit, ignore_turn)
	return distances[target_row * GRID_SIZE + target_col]


func is_reachable(unit: TacticsUnit, target_row: int, target_col: int) -> bool:
	if unit == null or not unit.is_alive():
		return false
	if use_movement_points and unit.done:
		return false
	return move_cost_to(unit, target_row, target_col, use_movement_points) > 0


func move_unit(unit: TacticsUnit, target_row: int, target_col: int) -> bool:
	if unit == null or not unit.is_alive() or unit.done:
		return false
	if not in_bounds(target_row, target_col):
		return false
	var cost := move_cost_to(unit, target_row, target_col, use_movement_points)
	if cost <= 0:
		return false
	if use_movement_points:
		unit.move_left = maxi(0, unit.move_left - cost)
	unit.row = target_row
	unit.col = target_col
	return true


func distance_between(first: TacticsUnit, second: TacticsUnit) -> int:
	return maxi(absi(first.row - second.row), absi(first.col - second.col))


func in_attack_range(attacker: TacticsUnit, target_row: int, target_col: int) -> bool:
	if attacker == null or not attacker.is_alive():
		return false
	if not in_bounds(target_row, target_col):
		return false
	var distance := maxi(absi(attacker.row - target_row), absi(attacker.col - target_col))
	return distance >= attacker.min_range and distance <= attacker.max_range


func attack_range_tiles(unit: TacticsUnit) -> Array[int]:
	var result: Array[int] = []
	if unit == null or not unit.is_alive():
		return result
	for row in GRID_SIZE:
		for col in GRID_SIZE:
			if in_attack_range(unit, row, col):
				result.append(row * GRID_SIZE + col)
	return result


func can_attack(attacker: TacticsUnit, defender: TacticsUnit) -> bool:
	if attacker == null or defender == null:
		return false
	if not attacker.is_alive() or not defender.is_alive():
		return false
	if attacker.team == defender.team:
		return false
	return in_attack_range(attacker, defender.row, defender.col)


func attack_targets(unit: TacticsUnit, ignore_done: bool = false) -> Array[TacticsUnit]:
	var targets: Array[TacticsUnit] = []
	if unit == null or not unit.is_alive():
		return targets
	if not ignore_done and (unit.done or unit.attacked):
		return targets
	for other in units:
		if can_attack(unit, other):
			targets.append(other)
	return targets


func compute_damage(attacker: TacticsUnit, defender: TacticsUnit) -> int:
	return maxi(1, attacker.atk - defender.def)


func perform_attack(attacker: TacticsUnit, defender: TacticsUnit) -> Dictionary:
	if attacker == null or attacker.done:
		return {"ok": false, "damage": 0, "defeated": false, "winner": -1}
	if use_movement_points and attacker.attacked:
		return {"ok": false, "damage": 0, "defeated": false, "winner": -1}
	if not can_attack(attacker, defender):
		return {"ok": false, "damage": 0, "defeated": false, "winner": -1}
	var damage := compute_damage(attacker, defender)
	defender.hp = maxi(0, defender.hp - damage)
	attacker.attacked = true
	if use_movement_points:
		attacker.done = attacker.move_left <= 0
	else:
		attacker.done = true
	var defeated := defender.hp <= 0
	if defeated:
		defender.done = true
	if not has_living_units(defender.team):
		winner = attacker.team
	return {"ok": true, "damage": damage, "defeated": defeated, "winner": winner}


func finish_unit(unit: TacticsUnit) -> void:
	if unit != null and unit.is_alive():
		unit.done = true


static func is_unowned_recruit(unit: TacticsUnit) -> bool:
	return unit != null and unit.kind == TacticsUnit.Kind.RECRUIT and unit.owner_id < 0


func end_turn() -> bool:
	if winner != -1:
		return false
	var current := active_unit()
	if current != null and current.is_alive():
		current.done = true
	return _advance_turn_pvp()


func all_team_done(team: int) -> bool:
	var any := false
	for unit in units:
		if unit.is_alive() and unit.team == team:
			any = true
			if not unit.done:
				return false
	return any


func unit_has_action(unit: TacticsUnit, ignore_done: bool = false) -> bool:
	if unit == null or not unit.is_alive():
		return false
	if is_unowned_recruit(unit):
		return false
	if unit.done and not ignore_done:
		return false
	return not reachable_tiles(unit, ignore_done).is_empty() or not attack_targets(unit, ignore_done).is_empty()


func team_has_actions(team: int, ignore_done: bool = false) -> bool:
	for unit in units:
		if unit.team == team and unit_has_action(unit, ignore_done):
			return true
	return false
