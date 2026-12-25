class_name BattlefieldGenerator
extends RefCounted

## Deterministic procedural battlefield: pond, flagstones, rocks, spawns and enemy roster.

const GRID := 8
const MAX_ATTEMPTS := 60
const MAX_ENEMIES := 6


static func generate(map_seed: int, hero_count: int, p_enemy_count: int = -1) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = map_seed
	var count := clampi(hero_count, 1, AdventureData.MAX_PLAYERS)
	# Legacy calls keep 2v2 as the minimum; explicit counts allow 1v1 and larger skirmishes.
	var enemy_count := maxi(2, count) if p_enemy_count <= 0 else clampi(p_enemy_count, 1, MAX_ENEMIES)
	for _attempt in MAX_ATTEMPTS:
		var terrain := PackedInt32Array()
		terrain.resize(GRID * GRID)
		terrain.fill(TacticsGame.Terrain.GRASS)
		_carve_pond(terrain, rng)
		_carve_flagstones(terrain, rng)
		_scatter_rocks(terrain, rng)

		var party_pool: Array[Vector2i] = []
		var enemy_pool: Array[Vector2i] = []
		for row in GRID:
			for col in GRID:
				if _blocks(terrain[row * GRID + col]):
					continue
				var cell := Vector2i(row, col)
				if row >= 5:
					party_pool.append(cell)
				elif row <= 2:
					enemy_pool.append(cell)
		if party_pool.size() < count or enemy_pool.size() < enemy_count:
			continue
		_shuffle(party_pool, rng)
		_shuffle(enemy_pool, rng)

		var party_spawns: Array[Vector2i] = []
		for index in count:
			party_spawns.append(party_pool[index])
		var enemy_spawns: Array[Vector2i] = []
		for index in enemy_count:
			enemy_spawns.append(enemy_pool[index])

		var goals: Array[Vector2i] = []
		goals.append_array(party_spawns)
		goals.append_array(enemy_spawns)
		if not _connected(terrain, party_spawns[0], goals):
			continue

		var enemy_specs: Array[Dictionary] = []
		for _index in enemy_count:
			var enemy_race := rng.randi_range(0, AdventureData.RACES.size() - 1)
			var enemy_class := TacticsGame.UnitClass.ARCHER if rng.randf() < 0.35 else TacticsGame.UnitClass.WARRIOR
			enemy_specs.append({"race": enemy_race, "unit_class": enemy_class})
		return {
			"seed": map_seed,
			"terrain": terrain,
			"party_spawns": party_spawns,
			"enemy_spawns": enemy_spawns,
			"enemy_specs": enemy_specs,
		}
	return _fallback(map_seed, count, enemy_count)


static func _blocks(terrain_id: int) -> bool:
	return terrain_id == TacticsGame.Terrain.WATER or terrain_id == TacticsGame.Terrain.ROCK


static func _carve_pond(terrain: PackedInt32Array, rng: RandomNumberGenerator) -> void:
	var cells: Array[Vector2i] = [Vector2i(rng.randi_range(2, 4), rng.randi_range(2, 5))]
	terrain[cells[0].x * GRID + cells[0].y] = TacticsGame.Terrain.WATER
	var target := rng.randi_range(4, 7)
	var guard := 0
	while cells.size() < target and guard < 40:
		guard += 1
		var base: Vector2i = cells[rng.randi_range(0, cells.size() - 1)]
		var direction: Vector2i = TacticsGame.DIRECTIONS[rng.randi_range(0, TacticsGame.DIRECTIONS.size() - 1)]
		var next := base + direction
		if next.x < 2 or next.x > 5 or next.y < 1 or next.y > 6:
			continue
		if terrain[next.x * GRID + next.y] != TacticsGame.Terrain.GRASS:
			continue
		terrain[next.x * GRID + next.y] = TacticsGame.Terrain.WATER
		cells.append(next)


static func _carve_flagstones(terrain: PackedInt32Array, rng: RandomNumberGenerator) -> void:
	for _blob in 2:
		var cells: Array[Vector2i] = [Vector2i(rng.randi_range(0, GRID - 1), rng.randi_range(0, GRID - 1))]
		var target := rng.randi_range(4, 7)
		var guard := 0
		while cells.size() < target and guard < 40:
			guard += 1
			var base: Vector2i = cells[rng.randi_range(0, cells.size() - 1)]
			var direction: Vector2i = TacticsGame.DIRECTIONS[rng.randi_range(0, TacticsGame.DIRECTIONS.size() - 1)]
			var next := base + direction
			if next.x < 0 or next.x >= GRID or next.y < 0 or next.y >= GRID:
				continue
			if cells.has(next):
				continue
			cells.append(next)
		for cell in cells:
			if terrain[cell.x * GRID + cell.y] == TacticsGame.Terrain.GRASS:
				terrain[cell.x * GRID + cell.y] = TacticsGame.Terrain.STONE


static func _scatter_rocks(terrain: PackedInt32Array, rng: RandomNumberGenerator) -> void:
	var count := rng.randi_range(3, 5)
	var placed := 0
	var guard := 0
	while placed < count and guard < 80:
		guard += 1
		var row := rng.randi_range(1, 5)
		var col := rng.randi_range(0, GRID - 1)
		var index := row * GRID + col
		if terrain[index] != TacticsGame.Terrain.GRASS and terrain[index] != TacticsGame.Terrain.STONE:
			continue
		terrain[index] = TacticsGame.Terrain.ROCK
		placed += 1


static func _shuffle(cells: Array[Vector2i], rng: RandomNumberGenerator) -> void:
	for index in range(cells.size() - 1, 0, -1):
		var swap := rng.randi_range(0, index)
		var temp := cells[index]
		cells[index] = cells[swap]
		cells[swap] = temp


static func _connected(terrain: PackedInt32Array, start: Vector2i, goals: Array[Vector2i]) -> bool:
	for cell in goals:
		if cell.x < 0 or cell.x >= GRID or cell.y < 0 or cell.y >= GRID:
			return false
		if _blocks(terrain[cell.x * GRID + cell.y]):
			return false
	var visited := PackedInt32Array()
	visited.resize(GRID * GRID)
	visited.fill(0)
	var queue: Array[Vector2i] = [start]
	visited[start.x * GRID + start.y] = 1
	var head := 0
	while head < queue.size():
		var current := queue[head]
		head += 1
		for direction in TacticsGame.DIRECTIONS:
			var nr := current.x + direction.x
			var nc := current.y + direction.y
			if nr < 0 or nr >= GRID or nc < 0 or nc >= GRID:
				continue
			var index := nr * GRID + nc
			if visited[index] == 1 or _blocks(terrain[index]):
				continue
			visited[index] = 1
			queue.append(Vector2i(nr, nc))
	for cell in goals:
		if visited[cell.x * GRID + cell.y] == 0:
			return false
	return true


static func _fallback(map_seed: int, count: int, p_enemy_count: int = -1) -> Dictionary:
	var terrain := PackedInt32Array()
	terrain.resize(GRID * GRID)
	terrain.fill(TacticsGame.Terrain.GRASS)
	var party_count := clampi(count, 1, AdventureData.MAX_PLAYERS)
	var enemy_count := maxi(2, party_count) if p_enemy_count <= 0 else clampi(p_enemy_count, 1, MAX_ENEMIES)
	var party_spawns: Array[Vector2i] = [
		Vector2i(7, 0), Vector2i(7, 2), Vector2i(7, 4), Vector2i(7, 6),
		Vector2i(6, 1), Vector2i(6, 3), Vector2i(6, 5), Vector2i(6, 7),
	]
	party_spawns.resize(party_count)
	var enemy_spawns: Array[Vector2i] = [
		Vector2i(0, 0), Vector2i(0, 2), Vector2i(0, 4), Vector2i(0, 6),
		Vector2i(1, 1), Vector2i(1, 3), Vector2i(1, 5), Vector2i(1, 7),
	]
	enemy_spawns.resize(enemy_count)
	var enemy_specs: Array[Dictionary] = []
	for index in enemy_count:
		var enemy_class := TacticsGame.UnitClass.WARRIOR if index % 2 == 0 else TacticsGame.UnitClass.ARCHER
		enemy_specs.append({"race": index % AdventureData.RACES.size(), "unit_class": enemy_class})
	return {
		"seed": map_seed,
		"terrain": terrain,
		"party_spawns": party_spawns,
		"enemy_spawns": enemy_spawns,
		"enemy_specs": enemy_specs,
	}
