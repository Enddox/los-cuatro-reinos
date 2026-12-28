class_name AdventureGame
extends TacticsGame

## Co-op adventure rules on top of the pure tactics core: heroes with race and class,
## summons, d20 + Destreza turn order, procedural setup and full-state snapshots for online play.

var map_seed: int = 0
var turn_index: int = 0
var inactive_owners: Array[int] = []


func reset_adventure(p_seed: int, heroes_spec: Array[Dictionary], p_enemy_count: int = -1, rng_seed: int = -1) -> void:
	use_movement_points = true
	map_seed = p_seed
	var data := BattlefieldGenerator.generate(map_seed, maxi(1, heroes_spec.size()), p_enemy_count)
	terrain = data["terrain"]
	units.clear()
	turn_order.clear()
	turn_roll_log.clear()
	inactive_owners.clear()
	var party_spawns: Array = data["party_spawns"]
	for index in heroes_spec.size():
		var spec: Dictionary = heroes_spec[index]
		var cell: Vector2i = party_spawns[index]
		var owner_id := int(spec.get("owner_id", 1))
		var race := int(spec.get("race", 0))
		var unit_class := int(spec.get("unit_class", 0))
		var hero := add_unit(Team.BLUE, unit_class, cell.x, cell.y, owner_id)
		AdventureData.apply_hero_stats(hero, race, unit_class)
		hero.kind = TacticsUnit.Kind.HERO
		hero.label = AdventureData.hero_label(race, unit_class)
		hero.done = false
		hero.move_left = hero.move_range
		hero.attacked = false
	var enemy_spawns: Array = data["enemy_spawns"]
	var enemy_specs: Array = data["enemy_specs"]
	for index in enemy_specs.size():
		var spec: Dictionary = enemy_specs[index]
		var cell: Vector2i = enemy_spawns[index]
		var enemy := add_unit(Team.RED, int(spec["unit_class"]), cell.x, cell.y, -1)
		AdventureData.apply_hero_stats(enemy, int(spec["race"]), int(spec["unit_class"]))
		enemy.kind = TacticsUnit.Kind.ENEMY
		enemy.label = AdventureData.hero_label(int(spec["race"]), int(spec["unit_class"]))
		enemy.done = false
		enemy.move_left = enemy.move_range
		enemy.attacked = false
	winner = -1
	active_unit_id = -1
	turn_number = 1
	_roll_turn_order(rng_seed if rng_seed >= 0 else p_seed)
	_begin_round(false)


func heroes() -> Array[TacticsUnit]:
	var result: Array[TacticsUnit] = []
	for unit in units:
		if unit.is_alive() and unit.team == Team.BLUE and unit.kind == TacticsUnit.Kind.HERO:
			result.append(unit)
	return result


func owned_units(owner_id: int) -> Array[TacticsUnit]:
	var result: Array[TacticsUnit] = []
	for unit in units:
		if unit.is_alive() and unit.owner_id == owner_id:
			result.append(unit)
	return result


func round_number() -> int:
	return turn_number


func active_unit() -> TacticsUnit:
	return unit_by_id(active_unit_id)


func is_active_unit(unit: TacticsUnit) -> bool:
	return unit != null and unit.id == active_unit_id and turn_order.has(unit.id)


func _is_inactive_unit(unit: TacticsUnit) -> bool:
	return unit != null and inactive_owners.has(unit.owner_id)


func deactivate_owner(owner_id: int) -> void:
	if owner_id <= 0 or inactive_owners.has(owner_id):
		return
	inactive_owners.append(owner_id)
	for unit in units:
		if unit.owner_id == owner_id:
			unit.done = true


func remove_owners_units(owners: Array[int]) -> Dictionary:
	var removed_ids: Array[int] = []
	for unit in units:
		if owners.has(unit.owner_id):
			removed_ids.append(unit.id)
	if removed_ids.is_empty():
		return {"removed_ids": removed_ids, "was_active": false, "new_round": false, "round_number": turn_number, "winner": winner}
	for owner_id in owners:
		inactive_owners.erase(owner_id)
	var old_order := turn_order.duplicate()
	var old_active_pos := old_order.find(active_unit_id)
	var was_active := removed_ids.has(active_unit_id)
	var kept_units: Array[TacticsUnit] = []
	for unit in units:
		if not removed_ids.has(unit.id):
			kept_units.append(unit)
	units = kept_units
	var new_order: Array[int] = []
	for order_id in old_order:
		if not removed_ids.has(int(order_id)):
			new_order.append(int(order_id))
	turn_order = new_order
	if winner == -1 and _heroes_alive_count() == 0:
		winner = Team.RED
	var new_round := false
	if winner != -1:
		active_unit_id = -1
		return {
			"removed_ids": removed_ids, "was_active": was_active, "new_round": false,
			"round_number": turn_number, "winner": winner,
		}
	if was_active:
		var next_id := -1
		for index in range(old_active_pos + 1, old_order.size()):
			var candidate_id := int(old_order[index])
			if removed_ids.has(candidate_id):
				continue
			var candidate := unit_by_id(candidate_id)
			if candidate != null and candidate.is_alive() and not candidate.done and not _is_inactive_unit(candidate):
				next_id = candidate_id
				break
		if next_id >= 0:
			active_unit_id = next_id
			turn_index = maxi(0, turn_order.find(next_id))
			var next_unit := unit_by_id(next_id)
			active_team = next_unit.team
		else:
			new_round = true
			_begin_round(true)
	else:
		var active := unit_by_id(active_unit_id)
		if active == null or not active.is_alive():
			new_round = true
			_begin_round(true)
		else:
			turn_index = maxi(0, turn_order.find(active_unit_id))
			active_team = active.team
	return {
		"removed_ids": removed_ids, "was_active": was_active, "new_round": new_round,
		"round_number": turn_number, "winner": winner,
	}


func _comes_before(first: TacticsUnit, second: TacticsUnit) -> bool:
	if first == null:
		return false
	if second == null:
		return true
	if first.order_total != second.order_total:
		return first.order_total > second.order_total
	if first.team != second.team:
		return first.team < second.team
	return first.id < second.id


func _order_candidate_ids() -> Array[int]:
	var ids: Array[int] = []
	for unit in units:
		if unit.is_alive() and not _is_inactive_unit(unit) and not is_unowned_recruit(unit):
			ids.append(unit.id)
	return ids


func _sorted_ready_ids() -> Array[int]:
	var ids := _order_candidate_ids()
	ids.sort_custom(func(a: int, b: int) -> bool:
		return _comes_before(unit_by_id(a), unit_by_id(b))
	)
	return ids


func _roll_die(unit: TacticsUnit, is_reroll: bool) -> int:
	if test_roll_provider.is_valid():
		var provided := int(test_roll_provider.call(unit, is_reroll))
		return clampi(provided, 1, DiceRoll.SIDES)
	return DiceRoll.roll_d20(_roll_rng)


func _roll_turn_order(rng_seed: int = -1) -> void:
	_roll_rng.seed = rng_seed
	var units_for_roll: Array[TacticsUnit] = []
	for unit_id in _order_candidate_ids():
		var unit := unit_by_id(int(unit_id))
		if unit != null:
			units_for_roll.append(unit)
	turn_roll_log = DiceRoll.roll_order(units_for_roll, _roll_rng, test_roll_provider)
	turn_order = DiceRoll.sort_units_by_order(units_for_roll)


func _roll_new_unit_order(unit: TacticsUnit) -> void:
	if unit == null:
		return
	unit.order_tie_rerolls = 0
	unit.order_total = 0
	var existing: Array[TacticsUnit] = []
	for other_id in turn_order:
		var other := unit_by_id(int(other_id))
		if other != null and other.id != unit.id and other.is_alive():
			existing.append(other)
	unit.order_die = _roll_die(unit, false)
	unit.order_modifier = unit.dexterity
	unit.order_total = DiceRoll.total_with_attribute(unit.order_die, unit.dexterity)
	turn_roll_log.append({
		"unit_id": unit.id, "die": unit.order_die, "modifier": unit.order_modifier,
		"total": unit.order_total, "tie_round": 0,
	})
	var guard := 0
	while guard < 128:
		guard += 1
		var tied := false
		for other in existing:
			if other.order_total == unit.order_total:
				tied = true
				break
		if not tied:
			break
		unit.order_die = _roll_die(unit, true)
		unit.order_total = DiceRoll.total_with_attribute(unit.order_die, unit.dexterity)
		unit.order_tie_rerolls += 1
		turn_roll_log.append({
			"unit_id": unit.id, "die": unit.order_die, "modifier": unit.order_modifier,
			"total": unit.order_total, "tie_round": guard,
		})


func _reset_unit_for_round(unit: TacticsUnit) -> void:
	if unit == null or not unit.is_alive() or _is_inactive_unit(unit) or is_unowned_recruit(unit):
		return
	unit.done = false
	if use_movement_points:
		unit.move_left = unit.move_range
		unit.attacked = false


func _next_ready_index(start_index: int) -> int:
	var index := maxi(0, start_index)
	while index < turn_order.size():
		var unit := unit_by_id(turn_order[index])
		if unit != null and unit.is_alive() and not unit.done and not _is_inactive_unit(unit):
			return index
		index += 1
	return -1


func _begin_round(advance_round: bool) -> void:
	if advance_round:
		turn_number += 1
	for unit in units:
		_reset_unit_for_round(unit)
	if turn_order.is_empty():
		turn_order = _sorted_ready_ids()
	turn_index = 0
	var next_index := _next_ready_index(0)
	if next_index == -1:
		active_unit_id = -1
		active_team = Team.BLUE
		return
	turn_index = next_index
	var unit := unit_by_id(turn_order[next_index])
	active_unit_id = unit.id
	active_team = unit.team


func advance_turn() -> Dictionary:
	var previous_id := active_unit_id
	var next_index := _next_ready_index(turn_index + 1)
	var new_round := false
	if next_index == -1:
		new_round = true
		turn_number += 1
		for unit in units:
			_reset_unit_for_round(unit)
		if turn_order.is_empty():
			turn_order = _sorted_ready_ids()
		turn_index = 0
		next_index = _next_ready_index(0)
	else:
		turn_index = next_index
	var next_unit: TacticsUnit = null
	if next_index >= 0 and next_index < turn_order.size():
		turn_index = next_index
		next_unit = unit_by_id(turn_order[next_index])
	if next_unit != null and next_unit.is_alive():
		active_unit_id = next_unit.id
		active_team = next_unit.team
	else:
		active_unit_id = -1
	return {
		"previous_unit_id": previous_id,
		"active_unit_id": active_unit_id,
		"new_round": new_round,
		"round_number": turn_number,
	}


func end_turn() -> bool:
	if winner != -1:
		return false
	var current := active_unit()
	if current == null and turn_order.is_empty():
		return false
	if current != null and current.is_alive() and not current.done:
		current.done = true
	advance_turn()
	return true


func is_ai_controlled(unit: TacticsUnit) -> bool:
	if unit == null or not unit.is_alive():
		return false
	return unit.team == Team.RED or unit.owner_id == AdventureData.AI_OWNER_ID


func active_unit_is_ai() -> bool:
	return is_ai_controlled(active_unit())


func _insert_into_turn_order(unit: TacticsUnit) -> void:
	if unit == null or not unit.is_alive() or _is_inactive_unit(unit):
		return
	if turn_order.has(unit.id):
		return
	if turn_order.is_empty():
		turn_order = _sorted_ready_ids()
		return
	_roll_new_unit_order(unit)
	var index := clampi(turn_index + 1, 0, turn_order.size())
	while index < turn_order.size():
		var other := unit_by_id(turn_order[index])
		if other == null or not other.is_alive() or _is_inactive_unit(other):
			index += 1
			continue
		if _comes_before(unit, other):
			break
		index += 1
	turn_order.insert(index, unit.id)


func _summon_count(owner_id: int) -> int:
	var total := 0
	for unit in units:
		if unit.is_alive() and unit.kind == TacticsUnit.Kind.SUMMON and unit.owner_id == owner_id:
			total += 1
	return total


func summon_tiles(unit: TacticsUnit, ignore_turn: bool = false) -> Array[int]:
	var result: Array[int] = []
	if unit == null or not unit.is_alive():
		return result
	if not ignore_turn and (unit.done or unit.attacked):
		return result
	if unit.unit_class != UnitClass.MAGE or unit.owner_id < 0:
		return result
	if unit.kind == TacticsUnit.Kind.ENEMY:
		return result
	if _summon_count(unit.owner_id) >= AdventureData.MAX_SUMMONS_PER_OWNER:
		return result
	for direction in MOVE_DIRECTIONS:
		var nr := unit.row + direction.x
		var nc := unit.col + direction.y
		if in_bounds(nr, nc) and is_passable(nr, nc) and unit_at(nr, nc) == null:
			result.append(nr * GRID_SIZE + nc)
	return result


func summon_spirit(caster: TacticsUnit, row: int, col: int) -> TacticsUnit:
	if caster == null or not caster.is_alive() or caster.done or caster.attacked:
		return null
	if caster.unit_class != UnitClass.MAGE or caster.owner_id < 0 or caster.kind == TacticsUnit.Kind.ENEMY:
		return null
	if not in_bounds(row, col):
		return null
	if not summon_tiles(caster).has(row * GRID_SIZE + col):
		return null
	var spirit := add_unit(caster.team, UnitClass.WARRIOR, row, col, caster.owner_id)
	AdventureData.apply_stats(spirit, AdventureData.SUMMON_STATS)
	spirit.race = -1
	spirit.kind = TacticsUnit.Kind.SUMMON
	spirit.label = AdventureData.SUMMON_NAME
	spirit.done = false
	spirit.move_left = spirit.move_range
	spirit.attacked = false
	_insert_into_turn_order(spirit)
	caster.attacked = true
	caster.done = caster.move_left <= 0
	return spirit


func _heal_targets(unit: TacticsUnit, ability: Dictionary) -> Array[TacticsUnit]:
	var result: Array[TacticsUnit] = []
	if unit == null or not unit.is_alive():
		return result
	var radius := int(ability.get("radius", 0))
	var heal_amount := maxi(1, int(ability.get("heal", 0)))
	for other in units:
		if other == null or not other.is_alive() or other.team != unit.team or is_unowned_recruit(other):
			continue
		if other.hp >= other.max_hp or other.hp >= other.max_hp:
			continue
		var distance := maxi(absi(other.row - unit.row), absi(other.col - unit.col))
		if distance <= radius and heal_amount > 0:
			result.append(other)
	return result


func abilities_for_unit(unit: TacticsUnit) -> Array:
	if unit == null:
		return []
	return AdventureData.abilities_for(unit.unit_class)


func find_ability(unit: TacticsUnit, ability_id: String) -> Dictionary:
	if unit == null:
		return {}
	return AdventureData.find_ability(unit.unit_class, ability_id)


func ability_target_kind(unit: TacticsUnit, ability_id: String) -> String:
	var ability := find_ability(unit, ability_id)
	return str(ability.get("target", ""))


func can_use_ability(unit: TacticsUnit, ability_id: String) -> bool:
	if unit == null or not unit.is_alive() or unit.done or unit.attacked:
		return false
	var ability := find_ability(unit, ability_id)
	if ability.is_empty():
		return false
	match str(ability.get("target", "")):
		"self":
			if bool(ability.get("allies", false)):
				return not _heal_targets(unit, ability).is_empty()
			return ability.has("heal") and int(ability["heal"]) > 0 and unit.hp < unit.max_hp
		"enemy":
			return not attack_targets(unit).is_empty()
		"tile":
			return not summon_tiles(unit).is_empty()
	return false


func use_ability(unit: TacticsUnit, ability_id: String, target_id: int = -1, row: int = -1, col: int = -1) -> Dictionary:
	if unit == null or not unit.is_alive() or unit.done or unit.attacked:
		return {"ok": false}
	var ability := find_ability(unit, ability_id)
	if ability.is_empty():
		return {"ok": false}
	match str(ability.get("target", "")):
		"self":
			if bool(ability.get("allies", false)):
				var targets := _heal_targets(unit, ability)
				if targets.is_empty():
					return {"ok": false}
				var heal_amount := maxi(1, int(ability.get("heal", 0)))
				var healed_entries: Array = []
				var total_healed := 0
				for target in targets:
					var amount := mini(heal_amount, target.max_hp - target.hp)
					if amount <= 0:
						continue
					target.hp += amount
					total_healed += amount
					healed_entries.append({
						"unit_id": target.id, "healed": amount, "square": target.square_index(),
					})
				unit.attacked = true
				unit.done = unit.move_left <= 0
				return {
					"ok": true, "ability": ability_id, "kind": "self", "healed": total_healed,
					"healed_units": healed_entries, "allies": true, "square": unit.square_index(),
				}
			if not ability.has("heal") or unit.hp >= unit.max_hp:
				return {"ok": false}
			var healed := mini(int(ability["heal"]), unit.max_hp - unit.hp)
			unit.hp += healed
			unit.attacked = true
			unit.done = unit.move_left <= 0
			return {"ok": true, "ability": ability_id, "kind": "self", "healed": healed, "square": unit.square_index()}
		"enemy":
			var target := unit_by_id(target_id)
			if target == null or not target.is_alive() or not can_attack(unit, target):
				return {"ok": false}
			var ignores_def := bool(ability.get("ignore_def", false))
			var damage := maxi(1, int(unit.atk) + int(ability.get("bonus", 0)) - (0 if ignores_def else int(target.def)))
			target.hp = maxi(0, target.hp - damage)
			unit.attacked = true
			unit.done = unit.move_left <= 0
			var defeated := target.hp <= 0
			if defeated:
				target.done = true
			if not has_living_units(target.team):
				winner = unit.team
			elif winner == -1 and _heroes_alive_count() == 0:
				winner = Team.RED
			return {
				"ok": true, "ability": ability_id, "kind": "enemy", "target_id": target.id,
				"square": target.square_index(), "damage": damage, "defeated": defeated, "winner": winner,
			}
		"tile":
			var spirit := summon_spirit(unit, row, col)
			if spirit == null:
				return {"ok": false}
			return {
				"ok": true, "ability": ability_id, "kind": "tile", "spirit": spirit,
				"spirit_id": spirit.id, "square": spirit.square_index(),
				"roll": {
					"unit_id": spirit.id, "die": spirit.order_die,
					"modifier": spirit.order_modifier, "total": spirit.order_total,
					"tie_round": spirit.order_tie_rerolls,
				},
			}
	return {"ok": false}


func perform_manual_attack(attacker: TacticsUnit, target_row: int, target_col: int) -> Dictionary:
	if attacker == null or not attacker.is_alive() or attacker.done:
		return {"ok": false, "kind": "", "damage": 0, "defeated": false, "winner": winner}
	if use_movement_points and attacker.attacked:
		return {"ok": false, "kind": "", "damage": 0, "defeated": false, "winner": winner}
	if not in_attack_range(attacker, target_row, target_col):
		return {"ok": false, "kind": "", "damage": 0, "defeated": false, "winner": winner}
	var square := target_row * GRID_SIZE + target_col
	var target := unit_at(target_row, target_col)
	attacker.attacked = true
	if use_movement_points:
		attacker.done = attacker.move_left <= 0
	else:
		attacker.done = true
	if target == null:
		return {
			"ok": true, "kind": "empty", "target_id": -1, "damage": 0, "defeated": false,
			"winner": winner, "square": square,
		}
	var damage := compute_damage(attacker, target)
	target.hp = maxi(0, target.hp - damage)
	var defeated := target.hp <= 0
	if defeated:
		target.done = true
	var relation := "ally" if target.team == attacker.team else "enemy"
	if winner == -1:
		if defeated and target.team != attacker.team and not has_living_units(target.team):
			winner = attacker.team
		elif defeated and _heroes_alive_count() == 0:
			winner = Team.RED
	return {
		"ok": true, "kind": relation, "target_id": target.id, "damage": damage,
		"defeated": defeated, "winner": winner, "square": square,
	}


func settle_unit(unit: TacticsUnit) -> void:
	if unit == null or not unit.is_alive() or unit.done:
		return
	if unit.move_left > 0 and not reachable_tiles(unit).is_empty():
		return
	if not unit.attacked and not attack_range_tiles(unit).is_empty():
		return
	unit.done = true


func unit_has_followup(unit: TacticsUnit) -> bool:
	if unit == null or not unit.is_alive() or unit.done:
		return false
	if unit.move_left > 0 and not reachable_tiles(unit).is_empty():
		return true
	return not unit.attacked and not attack_range_tiles(unit).is_empty()


func unit_has_action(unit: TacticsUnit, ignore_done: bool = false) -> bool:
	if unit == null or not unit.is_alive():
		return false
	if is_unowned_recruit(unit):
		return false
	if ignore_done:
		return not reachable_tiles(unit, true).is_empty() or not attack_range_tiles(unit).is_empty()
	if unit.done:
		return false
	if unit.move_left > 0 and not reachable_tiles(unit).is_empty():
		return true
	return not unit.attacked and not attack_range_tiles(unit).is_empty()


func human_side_has_actions() -> bool:
	for unit in units:
		if not unit.is_alive() or unit.team != Team.BLUE or unit.kind == TacticsUnit.Kind.ENEMY:
			continue
		if unit.owner_id > 0 and unit_has_action(unit):
			return true
	return false


func ai_ally_has_actions() -> bool:
	for unit in units:
		if not unit.is_alive() or unit.team != Team.BLUE or unit.kind == TacticsUnit.Kind.ENEMY:
			continue
		if unit.owner_id == AdventureData.AI_OWNER_ID and unit_has_action(unit):
			return true
	return false


func perform_attack(attacker: TacticsUnit, defender: TacticsUnit) -> Dictionary:
	var result := super.perform_attack(attacker, defender)
	if bool(result["ok"]):
		if winner == -1 and _heroes_alive_count() == 0:
			winner = Team.RED
		result["winner"] = winner
	return result


func _heroes_alive_count() -> int:
	var count := 0
	for unit in units:
		if unit.is_alive() and unit.team == Team.BLUE and unit.kind == TacticsUnit.Kind.HERO:
			count += 1
	return count


func execute_enemy_plan(unit: TacticsUnit, plan: Dictionary) -> Dictionary:
	if unit == null or not unit.is_alive() or unit.done:
		return {}
	var plan_type := str(plan.get("type", "wait"))
	var idle := {"kind": "wait", "unit_id": unit.id, "from_row": unit.row, "from_col": unit.col}
	match plan_type:
		"attack":
			var target := unit_by_id(int(plan.get("target_id", -1)))
			var result := perform_attack(unit, target)
			if not bool(result["ok"]):
				finish_unit(unit)
				return idle
			finish_unit(unit)
			return {
				"kind": "attack", "unit_id": unit.id, "target_id": target.id,
				"square": target.square_index(), "damage": int(result["damage"]),
				"defeated": bool(result["defeated"]), "winner": winner,
			}
		"move_attack":
			var target := unit_by_id(int(plan.get("target_id", -1)))
			var from_row := unit.row
			var from_col := unit.col
			if not move_unit(unit, int(plan.get("row", -1)), int(plan.get("col", -1))):
				finish_unit(unit)
				return idle
			var result := perform_attack(unit, target)
			if not bool(result["ok"]):
				finish_unit(unit)
				return {"kind": "move", "unit_id": unit.id, "from_row": from_row, "from_col": from_col, "to_row": unit.row, "to_col": unit.col}
			finish_unit(unit)
			return {
				"kind": "move_attack", "unit_id": unit.id, "from_row": from_row, "from_col": from_col,
				"to_row": unit.row, "to_col": unit.col, "target_id": target.id,
				"square": target.square_index(), "damage": int(result["damage"]),
				"defeated": bool(result["defeated"]), "winner": winner,
			}
		"move":
			var from_row := unit.row
			var from_col := unit.col
			if move_unit(unit, int(plan.get("row", -1)), int(plan.get("col", -1))):
				finish_unit(unit)
				return {"kind": "move", "unit_id": unit.id, "from_row": from_row, "from_col": from_col, "to_row": unit.row, "to_col": unit.col}
			finish_unit(unit)
			return idle
		_:
			finish_unit(unit)
			return idle


func to_snapshot() -> Dictionary:
	var unit_list: Array = []
	for unit in units:
		unit_list.append({
			"id": unit.id, "team": unit.team, "unit_class": unit.unit_class,
			"row": unit.row, "col": unit.col, "hp": unit.hp, "max_hp": unit.max_hp,
			"atk": unit.atk, "def": unit.def, "move_range": unit.move_range,
			"min_range": unit.min_range, "max_range": unit.max_range, "done": unit.done,
			"move_left": unit.move_left, "attacked": unit.attacked,
			"strength": unit.strength, "dexterity": unit.dexterity,
			"intelligence": unit.intelligence, "luck": unit.luck,
			"level": unit.level, "xp": unit.xp,
			"order_die": unit.order_die, "order_modifier": unit.order_modifier,
			"order_total": unit.order_total, "order_tie_rerolls": unit.order_tie_rerolls,
			"owner_id": unit.owner_id, "race": unit.race, "kind": unit.kind, "label": unit.label,
		})
	return {
		"seed": map_seed,
		"terrain": Array(terrain),
		"units": unit_list,
		"active_team": active_team,
		"active_unit_id": active_unit_id,
		"turn_order": turn_order.duplicate(),
		"turn_roll_log": turn_roll_log.duplicate(true),
		"turn_index": turn_index,
		"inactive_owners": inactive_owners.duplicate(),
		"turn_number": turn_number,
		"winner": winner,
	}


func apply_snapshot(snapshot: Dictionary) -> void:
	use_movement_points = true
	map_seed = int(snapshot.get("seed", 0))
	terrain = PackedInt32Array(snapshot.get("terrain", []))
	units.clear()
	for entry in snapshot.get("units", []):
		var unit := TacticsUnit.new(
				int(entry["id"]), int(entry["team"]), int(entry["unit_class"]),
				int(entry["row"]), int(entry["col"])
		)
		unit.hp = int(entry["hp"])
		unit.max_hp = int(entry["max_hp"])
		unit.atk = int(entry["atk"])
		unit.def = int(entry["def"])
		unit.move_range = int(entry["move_range"])
		unit.min_range = int(entry["min_range"])
		unit.max_range = int(entry["max_range"])
		unit.done = bool(entry["done"])
		unit.move_left = int(entry.get("move_left", unit.move_range))
		unit.attacked = bool(entry.get("attacked", false))
		unit.strength = int(entry.get("strength", 0))
		unit.dexterity = int(entry.get("dexterity", 0))
		unit.intelligence = int(entry.get("intelligence", 0))
		unit.luck = int(entry.get("luck", 0))
		unit.level = int(entry.get("level", 1))
		unit.xp = int(entry.get("xp", 0))
		unit.order_die = int(entry.get("order_die", 0))
		unit.order_modifier = int(entry.get("order_modifier", unit.dexterity))
		unit.order_total = int(entry.get("order_total", 0))
		unit.order_tie_rerolls = int(entry.get("order_tie_rerolls", 0))
		unit.owner_id = int(entry["owner_id"])
		unit.race = int(entry["race"])
		unit.kind = int(entry["kind"])
		unit.label = String(entry["label"])
		units.append(unit)
	active_team = int(snapshot.get("active_team", 0))
	turn_number = int(snapshot.get("turn_number", 1))
	winner = int(snapshot.get("winner", -1))
	inactive_owners.clear()
	for owner_variant in snapshot.get("inactive_owners", []):
		inactive_owners.append(int(owner_variant))
	turn_order.clear()
	for id_variant in snapshot.get("turn_order", []):
		turn_order.append(int(id_variant))
	turn_roll_log.clear()
	for log_variant in snapshot.get("turn_roll_log", []):
		if log_variant is Dictionary:
			turn_roll_log.append((log_variant as Dictionary).duplicate(true))
	if turn_order.is_empty():
		turn_order = _sorted_ready_ids()
	turn_index = clampi(int(snapshot.get("turn_index", 0)), 0, maxi(0, turn_order.size() - 1))
	active_unit_id = int(snapshot.get("active_unit_id", -1))
	if active_unit_id >= 0 and unit_by_id(active_unit_id) == null:
		active_unit_id = -1
	if active_unit_id < 0 and not turn_order.is_empty():
		var fallback := unit_by_id(turn_order[turn_index])
		if fallback != null and fallback.is_alive():
			active_unit_id = fallback.id
	var active := active_unit()
	if active != null:
		active_team = active.team
