class_name EnemyAI
extends RefCounted

## Simple AI: strike if possible, otherwise move into range, otherwise approach using
## Chebyshev path distance around terrain instead of greedy Manhattan steps.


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
		var steps := game.move_cost_to(unit, row, col)
		if steps > 0 and steps < best_tile_step:
			best_tile_step = steps
			best_tile = Vector2i(row, col)
			best_target = _best_target(tile_targets)
	if best_target != null:
		return {"type": "move_attack", "row": best_tile.x, "col": best_tile.y, "target_id": best_target.id}
	var distance_map := _team_distance_map(game, unit.team)
	var current_distance := int(distance_map[unit.square_index()])
	var best_distance := current_distance if current_distance >= 0 else 999999
	var best_move := Vector2i(-1, -1)
	for square in reachable:
		var distance := int(distance_map[square])
		if distance >= 0 and distance < best_distance:
			best_distance = distance
			best_move = Vector2i(square >> 3, square & 7)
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


static func _team_distance_map(game: TacticsGame, unit_team: int) -> PackedInt32Array:
	var size := TacticsGame.GRID_SIZE * TacticsGame.GRID_SIZE
	var distances := PackedInt32Array()
	distances.resize(size)
	distances.fill(-1)
	var queue: Array[int] = []
	for other in game.units:
		if not other.is_alive() or other.team == unit_team:
			continue
		var square := other.square_index()
		if distances[square] == -1:
			distances[square] = 0
			queue.append(square)
	var head := 0
	while head < queue.size():
		var current := queue[head]
		head += 1
		var row := current >> 3
		var col := current & 7
		for direction in TacticsGame.MOVE_DIRECTIONS:
			var nr := row + direction.x
			var nc := col + direction.y
			if not game.in_bounds(nr, nc):
				continue
			var square := nr * TacticsGame.GRID_SIZE + nc
			if distances[square] != -1 or not game.is_passable(nr, nc):
				continue
			distances[square] = distances[current] + 1
			queue.append(square)
	return distances


static func _distance(first_row: int, first_col: int, second_row: int, second_col: int) -> int:
	return maxi(absi(first_row - second_row), absi(first_col - second_col))
