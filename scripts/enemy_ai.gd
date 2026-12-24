class_name EnemyAI
extends RefCounted

## Very simple enemy AI: strike if possible, otherwise move into range, otherwise approach.


static func plan_action(game: TacticsGame, unit: TacticsUnit) -> Dictionary:
	if unit == null or not unit.is_alive() or unit.done:
		return {"type": "wait"}
	var targets := game.attack_targets(unit)
	if not targets.is_empty():
		return {"type": "attack", "target_id": _best_target(targets).id}
	var reachable := game.reachable_tiles(unit)
	var best_tile := Vector2i(-1, -1)
	var best_target: TacticsUnit = null
	var best_tile_step := 999999
	for square in reachable:
		var row := square >> 3
		var col := square & 7
		var tile_targets := _targets_from(game, unit, row, col)
		if tile_targets.is_empty():
			continue
		var steps := absi(row - unit.row) + absi(col - unit.col)
		if steps < best_tile_step:
			best_tile_step = steps
			best_tile = Vector2i(row, col)
			best_target = _best_target(tile_targets)
	if best_target != null:
		return {"type": "move_attack", "row": best_tile.x, "col": best_tile.y, "target_id": best_target.id}
	var prey := _nearest_party_unit(game, unit)
	if prey == null:
		return {"type": "wait"}
	var current_distance := _distance(unit.row, unit.col, prey.row, prey.col)
	var best_move := Vector2i(-1, -1)
	var best_move_distance := current_distance
	for square in reachable:
		var row := square >> 3
		var col := square & 7
		var distance := _distance(row, col, prey.row, prey.col)
		if distance < best_move_distance:
			best_move_distance = distance
			best_move = Vector2i(row, col)
	if best_move.x >= 0:
		return {"type": "move", "row": best_move.x, "col": best_move.y}
	return {"type": "wait"}


static func _targets_from(game: TacticsGame, unit: TacticsUnit, row: int, col: int) -> Array[TacticsUnit]:
	var result: Array[TacticsUnit] = []
	for other in game.units:
		if not other.is_alive() or other.team == unit.team:
			continue
		var distance := _distance(row, col, other.row, other.col)
		if distance >= unit.min_range and distance <= unit.max_range:
			result.append(other)
	return result


static func _best_target(targets: Array[TacticsUnit]) -> TacticsUnit:
	var best := targets[0]
	for target in targets:
		if target.hp < best.hp:
			best = target
	return best


static func _nearest_party_unit(game: TacticsGame, unit: TacticsUnit) -> TacticsUnit:
	var best: TacticsUnit = null
	var best_distance := 999999
	for other in game.units:
		if not other.is_alive() or other.team == unit.team:
			continue
		var distance := _distance(unit.row, unit.col, other.row, other.col)
		if distance < best_distance:
			best_distance = distance
			best = other
	return best


static func _distance(first_row: int, first_col: int, second_row: int, second_col: int) -> int:
	return absi(first_row - second_row) + absi(first_col - second_col)
