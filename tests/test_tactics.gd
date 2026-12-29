extends SceneTree

## Headless checks for Los Cuatro Reinos: PVP rules, movement, combat, turns and UI flow.

const CS := TacticsGame.UnitClass
const TM := TacticsGame.Team
const TR := TacticsGame.Terrain

var _checks := 0
var _failures := 0


func _init() -> void:
	_run_tests()


func _default_roll_provider(unit: TacticsUnit, _is_reroll: bool) -> int:
	# Deterministic unique totals: id 1 -> 20, id 2 -> 19, ... regardless of Dex.
	return clampi(21 - unit.id - unit.dexterity, 1, 20)


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		print("FAIL: ", message)


func _run_tests() -> void:
	TacticsGame.test_roll_provider = _default_roll_provider
	_check(ProjectSettings.get_setting("application/config/name") == "Los Cuatro Reinos", "project is named Los Cuatro Reinos")
	_check(not FileAccess.file_exists("res://scripts/chess_ai.gd"), "old chess AI file is removed")
	_check(not FileAccess.file_exists("res://scripts/tactics_ai.gd"), "no tactics AI script exists")
	_test_initial_state()
	_test_terrain()
	_test_movement()
	_test_combat_rules()
	_test_attacks_and_win()
	_test_turns()
	_test_auto_end_rules()
	_test_adventure_data()
	_test_procedural_generation()
	_test_adventure_rules()
	_test_manual_targeting_rules()
	_test_movement_points_rules()
	_test_dexterity_order()
	_test_disconnect_rules()
	_test_enemy_ai()
	_test_rank_one_class_abilities()
	_test_settings_store()
	_test_gothic_identity()
	_test_update_metadata()
	await _test_scene_flow()
	await _test_auto_end_flow()
	await _test_adventure_local_flow()
	await _test_local_skirmish_lobby()
	await _test_active_unit_highlight_flow()
	await _test_adventure_local_modes_flow()
	await _test_adventure_movement_points_flow()
	await _test_manual_attack_ui()
	await _test_ability_flows()
	print("TESTS: %d checks, %d failures" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)


func _find_unit(game: TacticsGame, team: int, unit_class: int, occurrence: int = 0) -> TacticsUnit:
	var seen := 0
	for unit in game.living_units(team):
		if unit.unit_class == unit_class:
			if seen == occurrence:
				return unit
			seen += 1
	return null


func _test_initial_state() -> void:
	var game := TacticsGame.new()
	_check(game.units.size() == 6, "match starts with six units")
	_check(game.living_units(TM.BLUE).size() == 3 and game.living_units(TM.RED).size() == 3, "three units per team")
	_check(game.active_team == TM.BLUE and game.turn_number == 1 and game.winner == -1, "blue starts turn 1 with no winner")
	for team in [TM.BLUE, TM.RED]:
		var warriors := 0
		var archers := 0
		for unit in game.living_units(team):
			_check(unit.hp == unit.max_hp and not unit.done, "spawned unit starts at full health and ready")
			if unit.unit_class == CS.WARRIOR:
				warriors += 1
				_check(unit.max_hp == 24 and unit.atk == 9 and unit.def == 3, "warrior stats are 24/9/3")
				_check(unit.move_range == 4 and unit.min_range == 1 and unit.max_range == 1, "warrior moves 4 and attacks at range 1")
			elif unit.unit_class == CS.ARCHER:
				archers += 1
				_check(unit.max_hp == 18 and unit.atk == 8 and unit.def == 1, "archer stats are 18/8/1")
				_check(unit.move_range == 4 and unit.min_range == 1 and unit.max_range == 3, "archer moves 4 and attacks at range 1-3")
		_check(warriors == 2 and archers == 1, "team has two warriors and one archer")

	_check(_find_unit(game, TM.BLUE, CS.WARRIOR, 0).row == 6 and _find_unit(game, TM.BLUE, CS.WARRIOR, 0).col == 2, "blue warrior A spawns at row 6 col 2")
	_check(_find_unit(game, TM.BLUE, CS.WARRIOR, 1).row == 6 and _find_unit(game, TM.BLUE, CS.WARRIOR, 1).col == 5, "blue warrior B spawns at row 6 col 5")
	_check(_find_unit(game, TM.BLUE, CS.ARCHER).row == 5 and _find_unit(game, TM.BLUE, CS.ARCHER).col == 4, "blue archer spawns at row 5 col 4")
	_check(_find_unit(game, TM.RED, CS.WARRIOR, 0).row == 1 and _find_unit(game, TM.RED, CS.WARRIOR, 0).col == 2, "red warrior A spawns at row 1 col 2")
	_check(_find_unit(game, TM.RED, CS.WARRIOR, 1).row == 1 and _find_unit(game, TM.RED, CS.WARRIOR, 1).col == 5, "red warrior B spawns at row 1 col 5")
	_check(_find_unit(game, TM.RED, CS.ARCHER).row == 2 and _find_unit(game, TM.RED, CS.ARCHER).col == 3, "red archer spawns at row 2 col 3")

	for unit in game.units:
		var tile := game.terrain_at(unit.row, unit.col)
		_check(tile == TR.GRASS or tile == TR.STONE, "spawn tile is walkable")
		_check(game.unit_at(unit.row, unit.col) == unit, "unit_at finds spawned unit")
	var ids: Array[int] = []
	for unit in game.units:
		_check(not ids.has(unit.id), "unit ids are unique")
		ids.append(unit.id)


func _test_terrain() -> void:
	var game := TacticsGame.new()
	_check(game.terrain_at(0, 1) == TR.ROCK and game.terrain_at(7, 6) == TR.ROCK, "rock tiles placed at map corners")
	_check(game.terrain_at(3, 2) == TR.WATER and game.terrain_at(4, 5) == TR.WATER, "river water tiles placed")
	_check(game.terrain_at(3, 0) == TR.STONE and game.terrain_at(4, 7) == TR.STONE, "stone bridges placed")
	_check(not game.is_passable(3, 2) and not game.is_passable(0, 1), "water and rock block movement")
	_check(game.is_passable(3, 0) and game.is_passable(4, 7), "stone bridges are walkable")
	_check(game.is_passable(2, 2) and game.terrain_at(2, 2) == TR.GRASS, "grass is walkable")
	_check(not game.is_passable(-1, 0) and not game.is_passable(8, 0), "out of bounds is not passable")


func _test_movement() -> void:
	var game := TacticsGame.new()
	var warrior := _find_unit(game, TM.BLUE, CS.WARRIOR, 0)
	var tiles := game.reachable_tiles(warrior)
	_check(tiles.size() > 0, "warrior has reachable tiles")
	_check(not tiles.has(warrior.square_index()), "reachable tiles exclude the starting tile")
	for square in tiles:
		var row := square >> 3
		var col := square & 7
		_check(game.is_passable(row, col), "reachable tile is passable")
		_check(game.unit_at(row, col) == null, "reachable tile is unoccupied")
	_check(tiles.has((5 * 8) + 2), "warrior can step up from spawn")
	_check(tiles.has((6 * 8) + 1), "warrior can step sideways from spawn")
	_check(tiles.has((5 * 8) + 1) and game.move_cost_to(warrior, 5, 1) == 1, "warrior can step diagonally with Chebyshev cost 1")
	_check(not tiles.has((4 * 8) + 2), "warrior cannot enter river water")
	_check(not tiles.has((5 * 8) + 4), "warrior cannot enter ally archer tile")
	_check(not tiles.has((0 * 8) + 0), "warrior cannot move beyond its move range")

	# Blocking: an ally in front stops movement beyond it.
	var blocker := _find_unit(game, TM.BLUE, CS.ARCHER)
	blocker.row = 5
	blocker.col = 2
	var blocked_tiles := game.reachable_tiles(warrior)
	_check(not blocked_tiles.has((5 * 8) + 2), "unit cannot move onto blocked tile")
	_check(blocked_tiles.has((5 * 8) + 1) and blocked_tiles.has((5 * 8) + 3), "unit can route around blocker")

	game.reset()
	warrior = _find_unit(game, TM.BLUE, CS.WARRIOR, 0)
	_check(game.move_unit(warrior, 5, 2), "valid move accepted")
	_check(warrior.row == 5 and warrior.col == 2, "unit position updated after move")
	_check(not game.move_unit(warrior, 4, 2), "move into water rejected")
	_check(not game.move_unit(warrior, 6, 5), "move onto occupied tile rejected")
	_check(not game.move_unit(warrior, 99, 99), "out of bounds move rejected")
	_check(not game.move_unit(warrior, 0, 0), "move beyond range rejected")
	_check(game.move_unit(warrior, 5, 1), "second valid move accepted by pure rule")

	warrior.done = true
	_check(not game.move_unit(warrior, 5, 2), "done unit cannot move")
	warrior.done = false


func _test_combat_rules() -> void:
	var game := TacticsGame.new()
	var blue_warrior := _find_unit(game, TM.BLUE, CS.WARRIOR, 0)
	var blue_archer := _find_unit(game, TM.BLUE, CS.ARCHER)
	var red_warrior := _find_unit(game, TM.RED, CS.WARRIOR, 0)
	var red_archer := _find_unit(game, TM.RED, CS.ARCHER)

	# Place units for range checks.
	blue_warrior.row = 4
	blue_warrior.col = 0
	red_warrior.row = 4
	red_warrior.col = 1
	_check(game.can_attack(blue_warrior, red_warrior), "warrior attacks adjacent enemy")
	red_warrior.col = 2
	_check(not game.can_attack(blue_warrior, red_warrior), "warrior cannot attack at distance 2")
	red_warrior.col = 1

	blue_archer.row = 4
	blue_archer.col = 0
	red_archer.row = 4
	red_archer.col = 1
	_check(game.can_attack(blue_archer, red_archer), "archer attacks adjacent enemy")
	red_archer.col = 2
	_check(game.can_attack(blue_archer, red_archer), "archer attacks at distance 2")
	red_archer.row = 5
	red_archer.col = 1
	_check(game.can_attack(blue_archer, red_archer), "archer attacks diagonally with Chebyshev distance 1")
	red_archer.row = 4
	red_archer.col = 3
	_check(game.can_attack(blue_archer, red_archer), "archer attacks at distance 3")
	red_archer.row = 4
	red_archer.col = 4
	_check(not game.can_attack(blue_archer, red_archer), "archer cannot attack at distance 4")
	red_archer.row = 4
	red_archer.col = 2
	blue_warrior.row = 5
	blue_warrior.col = 1
	_check(game.distance_between(blue_warrior, red_warrior) == 1, "Chebyshev distance treats diagonal neighbors as distance 1")
	_check(game.can_attack(blue_warrior, red_warrior), "warrior attacks diagonally with Chebyshev adjacency")
	red_archer.row = 4
	red_archer.col = 2
	_check(not game.can_attack(blue_archer, blue_warrior), "units cannot attack allies")
	red_archer.hp = 0
	_check(not game.can_attack(blue_archer, red_archer), "dead units cannot be attacked")
	red_archer.hp = red_archer.max_hp

	# Attack range ignores water/rocks because there is no line of sight rule.
	blue_archer.row = 2
	blue_archer.col = 3
	red_archer.row = 4
	red_archer.col = 3
	_check(game.terrain_at(3, 3) == TR.WATER, "archer test crosses water")
	_check(game.can_attack(blue_archer, red_archer), "archer can attack across water")

	_check(game.compute_damage(_find_unit(game, TM.BLUE, CS.WARRIOR, 0), _find_unit(game, TM.RED, CS.WARRIOR, 0)) == 6, "warrior vs warrior damage is 6")
	_check(game.compute_damage(_find_unit(game, TM.BLUE, CS.ARCHER), _find_unit(game, TM.RED, CS.WARRIOR, 0)) == 5, "archer vs warrior damage is 5")
	_check(game.compute_damage(_find_unit(game, TM.BLUE, CS.WARRIOR, 0), _find_unit(game, TM.RED, CS.ARCHER)) == 8, "warrior vs archer damage is 8")
	_check(game.compute_damage(_find_unit(game, TM.BLUE, CS.ARCHER), _find_unit(game, TM.RED, CS.ARCHER)) == 7, "archer vs archer damage is 7")
	var tank := _find_unit(game, TM.RED, CS.WARRIOR, 1)
	tank.def = 50
	_check(game.compute_damage(_find_unit(game, TM.BLUE, CS.WARRIOR, 0), tank) == 1, "damage has a minimum of 1")


func _test_attacks_and_win() -> void:
	var game := TacticsGame.new()
	var blue_warrior := _find_unit(game, TM.BLUE, CS.WARRIOR, 0)
	var red_warrior := _find_unit(game, TM.RED, CS.WARRIOR, 0)
	blue_warrior.row = 4
	blue_warrior.col = 0
	red_warrior.row = 4
	red_warrior.col = 1
	var targets := game.attack_targets(blue_warrior)
	_check(targets.has(red_warrior), "attack_targets lists enemy in range")

	var result := game.perform_attack(blue_warrior, red_warrior)
	_check(bool(result["ok"]) and int(result["damage"]) == 6, "basic attack deals 6 damage")
	_check(red_warrior.hp == 18, "defender loses HP")
	_check(blue_warrior.done, "attacker is marked done after attacking")
	var blocked := game.perform_attack(blue_warrior, red_warrior)
	_check(not bool(blocked["ok"]) and red_warrior.hp == 18, "done unit cannot attack again")

	blue_warrior.done = false
	red_warrior.hp = 5
	result = game.perform_attack(blue_warrior, red_warrior)
	_check(bool(result["ok"]) and bool(result["defeated"]), "lethal attack reports defeated")
	_check(red_warrior.hp == 0 and not red_warrior.is_alive(), "defeated unit has 0 HP and is not alive")
	_check(game.unit_at(4, 1) == null, "defeated unit frees its tile")
	_check(game.winner == -1, "winner not decided while enemies remain")

	blue_warrior.done = false
	red_warrior.hp = 1
	var friendly := game.perform_attack(blue_warrior, _find_unit(game, TM.BLUE, CS.ARCHER))
	_check(not bool(friendly["ok"]), "friendly fire is rejected")

	# Finish the remaining red units to trigger the win condition.
	game.reset()
	var blue_units := game.living_units(TM.BLUE)
	var red_units := game.living_units(TM.RED)
	for red in red_units:
		red.hp = 1
	blue_units[0].row = 4
	blue_units[0].col = 0
	red_units[0].row = 4
	red_units[0].col = 1
	blue_units[1].row = 5
	blue_units[1].col = 0
	red_units[1].row = 5
	red_units[1].col = 1
	result = game.perform_attack(blue_units[0], red_units[0])
	_check(bool(result["defeated"]) and game.winner == -1, "first defeat does not end match")
	result = game.perform_attack(blue_units[1], red_units[1])
	_check(bool(result["defeated"]) and game.winner == -1, "second defeat does not end match")
	blue_units[2].done = false
	blue_units[2].row = 2
	blue_units[2].col = 0
	red_units[2].row = 2
	red_units[2].col = 2
	result = game.perform_attack(blue_units[2], red_units[2])
	_check(bool(result["ok"]) and bool(result["defeated"]), "final enemy is defeated")
	_check(game.winner == TM.BLUE and int(result["winner"]) == TM.BLUE, "blue wins after defeating all red units")
	_check(game.attack_targets(blue_units[2]).is_empty(), "no attack targets remain after victory")


func _test_turns() -> void:
	var game := TacticsGame.new()
	var first := game.active_unit()
	_check(first != null and first.id == game.turn_order[0], "first rolled unit starts active")
	_check(game.turn_order.size() == 6, "all six PvP units roll Destreza at start")
	var blue_warrior := _find_unit(game, TM.BLUE, CS.WARRIOR, 0)
	_check(first == blue_warrior and game.active_team == TM.BLUE and game.turn_number == 1, "blue Warrior with highest deterministic roll starts")
	_check(game.end_turn(), "end_turn advances to the next unit in order")
	var second := game.active_unit()
	_check(second != null and second.id == 2 and second.team == TM.BLUE and game.turn_number == 1, "next individual unit acts in the same round")
	_check(blue_warrior.done, "finished blue veteran stays done while another unit acts")
	var guard := 0
	while game.active_unit() != null and game.active_unit().team == TM.BLUE and guard < 3:
		guard += 1
		game.end_turn()
	var red_units_acted := 0
	while game.active_unit() != null and game.active_unit().team == TM.RED and red_units_acted < 4:
		red_units_acted += 1
		game.end_turn()
	_check(red_units_acted == 3, "red units act on their own individual turns")
	_check(game.turn_number == 2 and game.active_unit() != null and game.active_unit().id == game.turn_order[0], "round wraps to the first rolled unit")
	_check(not blue_warrior.done, "units reset when the new round starts")
	var all_blue_done := true
	for unit in game.living_units(TM.BLUE):
		game.finish_unit(unit)
		if not unit.done:
			all_blue_done = false
	_check(all_blue_done and game.all_team_done(TM.BLUE), "all_team_done is true when every living unit acted")
	_check(not game.all_team_done(TM.RED), "other team is not marked done")
	game.winner = TM.BLUE
	var frozen_unit := game.active_unit()
	_check(not game.end_turn(), "end_turn does nothing after a winner exists")
	_check(game.turn_number == 2 and game.active_unit() == frozen_unit, "state stays frozen after victory")


func _test_auto_end_rules() -> void:
	var game := TacticsGame.new()
	_check(game.team_has_actions(TM.BLUE) and game.team_has_actions(TM.RED), "both teams start with available actions")
	for unit in game.living_units(TM.BLUE):
		game.finish_unit(unit)
	_check(not game.team_has_actions(TM.BLUE), "team with every unit done has no actions left")
	_check(game.team_has_actions(TM.RED), "other team keeps its actions when one team is done")

	var blocked := TacticsGame.new()
	var archer := _find_unit(blocked, TM.BLUE, CS.ARCHER)
	for unit in blocked.living_units(TM.BLUE):
		if unit != archer:
			blocked.finish_unit(unit)
	archer.row = 0
	archer.col = 0
	blocked.terrain[0 * 8 + 1] = TacticsGame.Terrain.ROCK
	blocked.terrain[1 * 8 + 0] = TacticsGame.Terrain.ROCK
	blocked.terrain[1 * 8 + 1] = TacticsGame.Terrain.ROCK
	var red_units := blocked.living_units(TM.RED)
	red_units[0].row = 7
	red_units[0].col = 7
	red_units[1].row = 7
	red_units[1].col = 6
	red_units[2].row = 6
	red_units[2].col = 7
	_check(not blocked.unit_has_action(archer), "boxed-in archer with no target in range has no action")
	_check(not blocked.team_has_actions(TM.BLUE), "team whose last unit is boxed in has no actions")
	_check(blocked.team_has_actions(TM.RED), "far enemy team still has actions")

	var stalemate := TacticsGame.new()
	stalemate.terrain.fill(TacticsGame.Terrain.ROCK)
	var stale_blue := stalemate.living_units(TM.BLUE)
	var stale_red := stalemate.living_units(TM.RED)
	for index in stale_blue.size():
		stale_blue[index].row = 7
		stale_blue[index].col = index
	for index in stale_red.size():
		stale_red[index].row = 0
		stale_red[index].col = 7 - index
	_check(
		not stalemate.team_has_actions(TM.BLUE) and not stalemate.team_has_actions(TM.RED),
		"two fully blocked teams far apart have no actions for either side"
	)

	var stale := TacticsGame.new()
	for unit in stale.living_units(TM.BLUE):
		stale.finish_unit(unit)
	stale.end_turn()
	_check(not stale.team_has_actions(TM.BLUE), "previous team's stale done flags hide its next-turn actions")
	_check(stale.team_has_actions(TM.BLUE, true), "ignoring done flags reveals the previous team's next-turn actions")
	_check(stale.unit_has_action(_find_unit(stale, TM.BLUE, CS.WARRIOR, 0), true), "unit_has_action can look past done flags")


func _test_adventure_data() -> void:
	_check(AdventureData.RACES.size() == 4, "adventure defines four races")
	_check(
		AdventureData.CLASS_ORDER.size() == 6
		and AdventureData.CLASS_ORDER.has(TacticsGame.UnitClass.WARRIOR)
		and AdventureData.CLASS_ORDER.has(TacticsGame.UnitClass.ARCHER)
		and AdventureData.CLASS_ORDER.has(TacticsGame.UnitClass.MAGE)
		and AdventureData.CLASS_ORDER.has(TacticsGame.UnitClass.ROGUE)
		and AdventureData.CLASS_ORDER.has(TacticsGame.UnitClass.LANCER)
		and AdventureData.CLASS_ORDER.has(TacticsGame.UnitClass.HEALER),
		"adventure classes include the six Rank 1 base classes"
	)
	_check(
		TacticsGame.class_name_for(TacticsGame.UnitClass.MAGE) == "Mago"
		and TacticsGame.class_name_for(TacticsGame.UnitClass.ROGUE) == "Pícaro"
		and TacticsGame.class_name_for(TacticsGame.UnitClass.LANCER) == "Lancer"
		and TacticsGame.class_name_for(TacticsGame.UnitClass.HEALER) == "Healer",
		"base classes have their expected names"
	)
	# Race + class distribute 5 + 5 attribute points = 10 fixed points.
	var point_totals_ok := true
	for race_index in AdventureData.RACES.size():
		var race_total := 0
		var race_attrs := AdventureData.race_attributes(race_index)
		for attribute in DiceRoll.ATTRIBUTES:
			race_total += int(race_attrs[attribute])
		if race_total != 5:
			point_totals_ok = false
	for class_value in AdventureData.CLASS_ORDER:
		var class_total := 0
		var class_attrs := AdventureData.class_attributes(class_value)
		for attribute in DiceRoll.ATTRIBUTES:
			class_total += int(class_attrs[attribute])
		if class_total != 5:
			point_totals_ok = false
	var final_range_ok := true
	var luck_zero_ok := true
	for race_index in AdventureData.RACES.size():
		if int(AdventureData.race_attributes(race_index)["luck"]) != 0:
			luck_zero_ok = false
		for class_value in AdventureData.CLASS_ORDER:
			if int(AdventureData.class_attributes(class_value)["luck"]) != 0:
				luck_zero_ok = false
			var total := 0
			var attrs := AdventureData.hero_attributes(race_index, class_value)
			if int(attrs["luck"]) != 0:
				luck_zero_ok = false
			for attribute in DiceRoll.ATTRIBUTES:
				var value := int(attrs[attribute])
				total += value
				if attribute == "luck":
					if value != 0:
						luck_zero_ok = false
					continue
				if value < 1 or value > 4:
					final_range_ok = false
			if total != 10:
				point_totals_ok = false
	_check(point_totals_ok, "each race and class grants 5 attribute points for 10 fixed points per hero")
	_check(final_range_ok, "every race + class combination keeps final attributes between 1 and 4")
	_check(luck_zero_ok, "Suerte is always 0 from race and class; only equipment changes it later")
	var human_warrior_attrs := AdventureData.hero_attributes(AdventureData.Race.HUMANO, CS.WARRIOR)
	_check(
		int(human_warrior_attrs["strength"]) == 4 and int(human_warrior_attrs["dexterity"]) == 2
		and int(human_warrior_attrs["intelligence"]) == 4 and int(human_warrior_attrs["luck"]) == 0,
		"Human Warrior attributes match the approved race + class tables"
	)
	var human_warrior := AdventureData.hero_stats(AdventureData.Race.HUMANO, CS.WARRIOR)
	_check(
		int(human_warrior["hp"]) == 32 and int(human_warrior["atk"]) == 13 and int(human_warrior["def"]) == 5
		and int(human_warrior["move_range"]) == 4 and int(human_warrior["min_range"]) == 1 and int(human_warrior["max_range"]) == 1,
		"Human Warrior level 1 stats derive from attributes (32/13/5/4)"
	)
	var dwarf_mage := AdventureData.hero_stats(AdventureData.Race.ENANO, TacticsGame.UnitClass.MAGE)
	_check(
		int(dwarf_mage["hp"]) == 22 and int(dwarf_mage["atk"]) == 11 and int(dwarf_mage["def"]) == 2
		and int(dwarf_mage["move_range"]) == 4 and int(dwarf_mage["max_range"]) == 2,
		"Dwarf Mage level 1 stats derive from attributes (22/11/2/4, range 2)"
	)
	var elf_archer := AdventureData.hero_stats(AdventureData.Race.ELFO, CS.ARCHER)
	_check(
		int(elf_archer["hp"]) == 22 and int(elf_archer["atk"]) == 12 and int(elf_archer["def"]) == 5
		and int(elf_archer["move_range"]) == 5,
		"Elf Archer gets +1 MOV from Dexterity 4"
	)
	var human_rogue := AdventureData.hero_stats(AdventureData.Race.HUMANO, CS.ROGUE)
	_check(
		int(human_rogue["hp"]) == 24 and int(human_rogue["atk"]) == 11 and int(human_rogue["def"]) == 4
		and int(human_rogue["move_range"]) == 4 and int(human_rogue["max_range"]) == 1,
		"Human Rogue level 1 stats derive from attributes (24/11/4/4, range 1)"
	)
	var dwarf_lancer := AdventureData.hero_stats(AdventureData.Race.ENANO, CS.LANCER)
	_check(
		int(dwarf_lancer["hp"]) == 30 and int(dwarf_lancer["atk"]) == 13 and int(dwarf_lancer["def"]) == 5
		and int(dwarf_lancer["move_range"]) == 4 and int(dwarf_lancer["max_range"]) == 2,
		"Dwarf Lancer level 1 stats derive from attributes (30/13/5/4, range 2)"
	)
	var elf_healer := AdventureData.hero_stats(AdventureData.Race.ELFO, CS.HEALER)
	_check(
		int(elf_healer["hp"]) == 20 and int(elf_healer["atk"]) == 10 and int(elf_healer["def"]) == 5
		and int(elf_healer["move_range"]) == 5 and int(elf_healer["max_range"]) == 2,
		"Elf Healer level 1 stats derive from attributes (20/10/5/5, range 2)"
	)
	_check(
		AdventureData.primary_attribute(CS.WARRIOR) == "strength"
		and AdventureData.primary_attribute(CS.ARCHER) == "dexterity"
		and AdventureData.primary_attribute(CS.MAGE) == "intelligence"
		and AdventureData.primary_attribute(CS.ROGUE) == "dexterity"
		and AdventureData.primary_attribute(CS.LANCER) == "strength"
		and AdventureData.primary_attribute(CS.HEALER) == "intelligence",
		"primary attribute matches each of the six base classes"
	)
	_check(
		String(AdventureData.abilities_for(CS.ROGUE)[0]["id"]) == "backstab"
		and String(AdventureData.abilities_for(CS.LANCER)[0]["id"]) == "lance_thrust"
		and String(AdventureData.abilities_for(CS.HEALER)[0]["id"]) == "prayer",
		"Rogue, Lancer and Healer have their own base ability"
	)
	# Level 20 exponential growth with approved percentages.
	var grown_warrior := AdventureData.hero_stats(AdventureData.Race.ENANO, CS.WARRIOR, 20)
	_check(
		int(grown_warrior["hp"]) == 138 and int(grown_warrior["atk"]) == 56 and int(grown_warrior["def"]) == 15,
		"level 20 exponential growth matches verified balance (138/56/15)"
	)
	var raw_level_1 := AdventureData.raw_hero_stats(AdventureData.Race.ENANO, CS.WARRIOR, 1)
	var raw_level_2 := AdventureData.raw_hero_stats(AdventureData.Race.ENANO, CS.WARRIOR, 2)
	_check(
		is_equal_approx(float(raw_level_2["hp"]) / float(raw_level_1["hp"]), 1.08),
		"Fuerza 4 compounds 8% PV per level"
	)
	_check(
		AdventureData.xp_for_next_level(1) == 100 and AdventureData.xp_for_next_level(2) == 150
		and AdventureData.xp_for_next_level(3) == 225 and AdventureData.xp_for_next_level(5) == 506
		and AdventureData.xp_for_next_level(10) == 3844 and AdventureData.xp_for_next_level(20) > AdventureData.xp_for_next_level(10),
		"XP needed for the next level grows exponentially with 100 base and 1.5 factor"
	)
	_check(
		AdventureData.hero_label(AdventureData.Race.ELFO, TacticsGame.UnitClass.ARCHER) == "Elfo Arquero",
		"hero label combines race and class names"
	)
	_check(
		not AdventureData.SUMMON_STATS.has("initiative") and not AdventureData.MERCENARY_STATS.has("initiative")
		and int(AdventureData.SUMMON_STATS["attributes"]["dexterity"]) == 2,
		"summons and mercenaries use attributes and no INIC"
	)
	_check(AdventureData.MAX_SUMMONS_PER_OWNER == 2, "summon cap is two spirits per owner")
	# DiceRoll helpers: d20 + attribute, cap 20, passive 10 + attribute.
	_check(
		DiceRoll.total_with_attribute(7, 4) == 11 and DiceRoll.total_with_attribute(18, 4) == 20
		and DiceRoll.total_with_attribute(1, 0) == 1,
		"attribute rolls add the attribute with a cap of 20"
	)
	_check(
		DiceRoll.passive_value(4) == 14 and DiceRoll.DC_EASY == 10 and DiceRoll.DC_NORMAL == 12
		and DiceRoll.DC_HARD == 15 and DiceRoll.DC_VERY_HARD == 18,
		"passive defence is 10 + attribute and difficulty constants are defined"
	)
	var dice_rng := RandomNumberGenerator.new()
	dice_rng.seed = 12345
	var rolled := DiceRoll.roll_with_attribute(dice_rng, 4)
	_check(
		int(rolled["die"]) >= 1 and int(rolled["die"]) <= 20 and int(rolled["modifier"]) == 4
		and int(rolled["total"]) == mini(20, int(rolled["die"]) + 4),
		"d20 roll helper reports die, modifier and capped total"
	)
	_check(
		DiceRoll.is_critical_success(20) and DiceRoll.is_critical_failure(1)
		and not DiceRoll.is_critical_success(19),
		"natural 20 and natural 1 helpers are available for future team rules"
	)


func _terrain_is_connected(terrain: PackedInt32Array, start: Vector2i, goals: Array[Vector2i]) -> bool:
	for cell in goals:
		if terrain[cell.x * 8 + cell.y] == TR.WATER or terrain[cell.x * 8 + cell.y] == TR.ROCK:
			return false
	var visited := PackedInt32Array()
	visited.resize(64)
	visited.fill(0)
	var queue: Array[Vector2i] = [start]
	visited[start.x * 8 + start.y] = 1
	var head := 0
	while head < queue.size():
		var current := queue[head]
		head += 1
		for direction in TacticsGame.DIRECTIONS:
			var nr := current.x + direction.x
			var nc := current.y + direction.y
			if nr < 0 or nr > 7 or nc < 0 or nc > 7:
				continue
			var index := nr * 8 + nc
			if visited[index] == 1 or terrain[index] == TR.WATER or terrain[index] == TR.ROCK:
				continue
			visited[index] = 1
			queue.append(Vector2i(nr, nc))
	for cell in goals:
		if visited[cell.x * 8 + cell.y] == 0:
			return false
	return true


func _test_procedural_generation() -> void:
	var first := BattlefieldGenerator.generate(12345, 2)
	var second := BattlefieldGenerator.generate(12345, 2)
	_check(first["terrain"] == second["terrain"], "battlefield generation is deterministic for the same seed")
	_check(first["party_spawns"] == second["party_spawns"] and first["enemy_spawns"] == second["enemy_spawns"], "spawns are deterministic for the same seed")
	_check(first["enemy_specs"] == second["enemy_specs"], "enemy roster is deterministic for the same seed")
	var varied := false
	var base_terrain: PackedInt32Array = first["terrain"]
	for map_seed in range(1, 12):
		var other: PackedInt32Array = BattlefieldGenerator.generate(map_seed, 2)["terrain"]
		if other != base_terrain:
			varied = true
			break
	_check(varied, "different seeds produce different battlefields")
	var all_ok := true
	for map_seed in range(1, 26):
		for hero_count in range(1, 5):
			var data := BattlefieldGenerator.generate(map_seed * 37 + hero_count, hero_count)
			var terrain: PackedInt32Array = data["terrain"]
			var party: Array = data["party_spawns"]
			var enemies: Array = data["enemy_spawns"]
			var specs: Array = data["enemy_specs"]
			var expected_enemies := maxi(2, hero_count)
			if terrain.size() != 64 or party.size() != hero_count or enemies.size() != expected_enemies or specs.size() != expected_enemies:
				all_ok = false
				break
			if data.has("mercenary_cell"):
				all_ok = false
			var seen: Array[Vector2i] = []
			var goals: Array[Vector2i] = []
			for cell in party:
				if seen.has(cell) or cell.x < 5:
					all_ok = false
				seen.append(cell)
				goals.append(cell)
			for cell in enemies:
				if seen.has(cell) or cell.x > 2:
					all_ok = false
				seen.append(cell)
				goals.append(cell)
			for spec in specs:
				if int(spec["race"]) < 0 or int(spec["race"]) >= AdventureData.RACES.size():
					all_ok = false
				if int(spec["unit_class"]) != CS.WARRIOR and int(spec["unit_class"]) != CS.ARCHER:
					all_ok = false
			if not _terrain_is_connected(terrain, party[0], goals):
				all_ok = false
			if not all_ok:
				break
		if not all_ok:
			break
	_check(all_ok, "generated 2v2 battlefields connect all spawns, respect zones and contain no recruitable mercenary")
	# Explicit enemy count independent from hero count, including large skirmishes.
	var explicit_ok := true
	for enemy_count in range(1, 7):
		var one_hero := BattlefieldGenerator.generate(3050 + enemy_count, 1, enemy_count)
		var party: Array = one_hero["party_spawns"]
		var enemies: Array = one_hero["enemy_spawns"]
		var specs: Array = one_hero["enemy_specs"]
		if party.size() != 1 or enemies.size() != enemy_count or specs.size() != enemy_count:
			explicit_ok = false
			break
		if not _terrain_is_connected(one_hero["terrain"], party[0], enemies):
			explicit_ok = false
			break
	_check(explicit_ok, "generator accepts explicit enemy counts from 1 to 6 with one hero")
	var full_skirmish := BattlefieldGenerator.generate(9999, 4, 6)
	_check(
		full_skirmish["party_spawns"].size() == 4 and full_skirmish["enemy_spawns"].size() == 6
		and full_skirmish["enemy_specs"].size() == 6,
		"generator supports a 4-hero vs 6-enemy skirmish"
	)
	_check(BattlefieldGenerator.MAX_ENEMIES == 6, "generator exposes a maximum of 6 enemies")
	_check(BattlefieldGenerator.generate(12345, 1)["enemy_specs"].size() == 2, "legacy generator calls keep the minimum 2v2 enemy roster")


func _test_adventure_rules() -> void:
	var adv := AdventureGame.new()
	adv.reset_adventure(4242, [
		{"owner_id": 1, "race": AdventureData.Race.HUMANO, "unit_class": CS.WARRIOR},
		{"owner_id": 7, "race": AdventureData.Race.ELFO, "unit_class": TacticsGame.UnitClass.MAGE},
	])
	_check(adv.map_seed == 4242 and adv.active_team == TM.BLUE and adv.turn_number == 1, "adventure starts on blue round 1 with map seed")
	var heroes := adv.heroes()
	_check(heroes.size() == 2, "adventure places one hero per player")
	var human_hero: TacticsUnit = null
	var elf_mage: TacticsUnit = null
	for hero in heroes:
		if hero.owner_id == 1:
			human_hero = hero
		elif hero.owner_id == 7:
			elf_mage = hero
	_check(human_hero != null and human_hero.team == TM.BLUE and human_hero.kind == TacticsUnit.Kind.HERO, "player one owns the Human Warrior hero")
	_check(human_hero.max_hp == 32 and human_hero.atk == 13 and human_hero.def == 5 and human_hero.label == "Humano Guerrero", "Human Warrior hero gets race and class stats")
	_check(elf_mage != null and elf_mage.owner_id == 7 and elf_mage.max_hp == 20 and elf_mage.atk == 11 and elf_mage.def == 3 and elf_mage.luck == 0 and elf_mage.label == "Elfo Mago", "Elf Mage hero gets fragile glass-cannon stats and zero luck")
	var enemies := adv.living_units(TM.RED)
	_check(enemies.size() == 2, "the two-hero demo is 2v2")
	var solo_adv := AdventureGame.new()
	solo_adv.reset_adventure(4242, [
		{"owner_id": 1, "race": AdventureData.Race.HUMANO, "unit_class": CS.WARRIOR},
	], 1)
	_check(solo_adv.heroes().size() == 1 and solo_adv.living_units(TM.RED).size() == 1, "explicit enemy count 1 creates a 1v1 encounter")
	_check(not solo_adv.ai_ally_has_actions(), "1v1 encounter has no AI ally")
	var skirmish_adv := AdventureGame.new()
	skirmish_adv.reset_adventure(4243, [
		{"owner_id": 1, "race": AdventureData.Race.HUMANO, "unit_class": CS.WARRIOR},
		{"owner_id": AdventureData.AI_OWNER_ID, "race": AdventureData.Race.ELFO, "unit_class": CS.ARCHER},
		{"owner_id": AdventureData.AI_OWNER_ID, "race": AdventureData.Race.ENANO, "unit_class": CS.WARRIOR},
	], 4)
	_check(skirmish_adv.heroes().size() == 3 and skirmish_adv.living_units(TM.RED).size() == 4, "explicit enemy count works with multiple AI allies")
	_check(skirmish_adv.ai_ally_has_actions(), "multiple AI allies have actions")
	var enemy_ok := true
	for enemy in enemies:
		if enemy.team != TM.RED or enemy.owner_id != -1 or enemy.kind != TacticsUnit.Kind.ENEMY or enemy.label.is_empty():
			enemy_ok = false
	_check(enemy_ok, "enemies are AI-owned units with label")
	var has_recruit := false
	for unit in adv.units:
		if unit.kind == TacticsUnit.Kind.RECRUIT:
			has_recruit = true
	_check(not has_recruit, "battlefield contains no recruitable units during battle")
	_check(adv.human_side_has_actions() and not adv.ai_ally_has_actions(), "two human heroes have actions and no AI companion exists")
	_check(adv.summon_tiles(human_hero).is_empty(), "non-mage heroes cannot summon")
	var tiles := adv.summon_tiles(elf_mage)
	_check(not tiles.is_empty(), "mage has adjacent tiles to summon")
	var summon_square: int = tiles[0]
	var spirit := adv.summon_spirit(elf_mage, summon_square >> 3, summon_square & 7)
	_check(
		spirit != null and spirit.kind == TacticsUnit.Kind.SUMMON and spirit.owner_id == 7
		and spirit.team == TM.BLUE and spirit.label == "Espíritu" and spirit.max_hp == 10
		and spirit.atk == 5 and spirit.def == 1 and spirit.move_range == 4 and spirit.max_range == 1,
		"mage summons an owned Spirit with tamed stats"
	)
	_check(elf_mage.attacked and not elf_mage.done, "summoning uses the mage action but keeps its movement points")
	_check(elf_mage.move_left == elf_mage.move_range and not adv.reachable_tiles(elf_mage).is_empty(), "mage can still move with remaining movement after summoning")
	_check(adv.summon_tiles(elf_mage).is_empty(), "a mage that already used its action cannot summon again this turn")
	_check(adv.summon_spirit(elf_mage, summon_square >> 3, summon_square & 7) == null, "a spent mage action rejects another summon")
	_check(spirit.move_left == spirit.move_range and not spirit.attacked and not spirit.done, "summoned spirit starts with full movement and its action available")
	elf_mage.attacked = false
	elf_mage.done = false
	var second_spirit := adv.summon_spirit(elf_mage, summon_square >> 3, summon_square & 7)
	_check(second_spirit == null, "summon rejects an occupied tile")
	var free_tiles := adv.summon_tiles(elf_mage)
	_check(free_tiles.size() >= 1, "mage keeps free adjacent tiles after the first summon")
	second_spirit = adv.summon_spirit(elf_mage, free_tiles[0] >> 3, free_tiles[0] & 7)
	_check(second_spirit != null, "second spirit is summoned")
	elf_mage.attacked = false
	elf_mage.done = false
	_check(adv.summon_tiles(elf_mage).is_empty(), "summon cap of two spirits per owner is enforced")
	_check(adv.summon_spirit(elf_mage, free_tiles[0] >> 3, free_tiles[0] & 7) == null, "no third spirit above the cap")
	_check(adv.owned_units(7).size() == 3, "owned units include hero and two spirits")

	# AI companion is a real hero controlled by the team-agnostic AI planner.
	var ai_game := AdventureGame.new()
	ai_game.reset_adventure(2468, [
		{"owner_id": 1, "race": AdventureData.Race.HUMANO, "unit_class": CS.WARRIOR},
		{"owner_id": AdventureData.AI_OWNER_ID, "race": AdventureData.Race.ELFO, "unit_class": CS.ARCHER},
	])
	_check(ai_game.heroes().size() == 2 and ai_game.living_units(TM.RED).size() == 2, "one human plus AI companion is still a 2v2")
	var human_only: TacticsUnit = null
	var ai_ally: TacticsUnit = null
	for hero in ai_game.heroes():
		if hero.owner_id == 1:
			human_only = hero
		elif hero.owner_id == AdventureData.AI_OWNER_ID:
			ai_ally = hero
	_check(ai_ally != null and ai_ally.label == "Elfo Arquero", "AI companion is an Elf Archer hero owned by the AI")
	_check(ai_game.human_side_has_actions() and ai_game.ai_ally_has_actions(), "human and AI companion both have actions")
	ai_game.finish_unit(human_only)
	_check(not ai_game.human_side_has_actions(), "human side has no actions once the player hero is spent")
	_check(ai_game.ai_ally_has_actions(), "AI companion still has actions when the human is done")
	ai_game.terrain.fill(TacticsGame.Terrain.GRASS)
	var enemy: TacticsUnit = ai_game.living_units(TM.RED)[0]
	ai_ally.row = 4
	ai_ally.col = 4
	enemy.row = 4
	enemy.col = 6
	enemy.done = false
	for other in ai_game.living_units(TM.RED):
		if other != enemy:
			other.hp = 0
	var ally_plan := EnemyAI.plan_action(ai_game, ai_ally)
	_check(str(ally_plan["type"]) == "attack" and int(ally_plan["target_id"]) == enemy.id, "AI companion attacks enemies with the same simple AI")
	var enemy_hp := enemy.hp
	var ally_event := ai_game.execute_enemy_plan(ai_ally, ally_plan)
	_check(str(ally_event["kind"]) == "attack" and enemy.hp < enemy_hp and ai_ally.done, "AI companion attack is applied and spends its action")
	_check(not ai_game.ai_ally_has_actions(), "AI companion has no actions left after attacking")

	# Class abilities: each class has its own, usable once per turn with the action.
	_check(
		AdventureData.abilities_for(CS.WARRIOR).size() >= 1 and AdventureData.abilities_for(CS.ARCHER).size() >= 1
		and AdventureData.abilities_for(TacticsGame.UnitClass.MAGE).size() >= 1,
		"each class has at least one ability"
	)
	_check(
		String(AdventureData.abilities_for(CS.WARRIOR)[0]["id"]) == "second_wind"
		and String(AdventureData.abilities_for(CS.ARCHER)[0]["id"]) == "precise_shot"
		and String(AdventureData.abilities_for(TacticsGame.UnitClass.MAGE)[0]["id"]) == "summon_spirit",
		"each class has a different ability"
	)
	var war_adv := AdventureGame.new()
	war_adv.reset_adventure(600, [{"owner_id": 1, "race": AdventureData.Race.HUMANO, "unit_class": CS.WARRIOR}])
	var war_hero: TacticsUnit = war_adv.heroes()[0]
	_check(not war_adv.can_use_ability(war_hero, "second_wind"), "heal ability is disabled at full health")
	war_hero.hp = 10
	_check(war_adv.can_use_ability(war_hero, "second_wind"), "heal ability is available when damaged")
	var heal_result := war_adv.use_ability(war_hero, "second_wind")
	_check(
		bool(heal_result["ok"]) and int(heal_result["healed"]) == 6 and war_hero.hp == 16,
		"Segundo aliento heals 6 health"
	)
	_check(war_hero.attacked and not war_hero.done and not war_adv.can_use_ability(war_hero, "second_wind"), "heal ability spends the action once per turn")
	_check(not bool(war_adv.use_ability(war_hero, "second_wind")["ok"]), "second use of the heal ability is rejected")
	war_hero.hp = war_hero.max_hp - 2
	war_hero.attacked = false
	var heal_clamped := war_adv.use_ability(war_hero, "second_wind")
	_check(
		bool(heal_clamped["ok"]) and war_hero.hp == war_hero.max_hp and int(heal_clamped["healed"]) == 2,
		"healing ability is clamped to max health"
	)
	war_hero.attacked = false
	_check(not bool(war_adv.use_ability(war_hero, "precise_shot")["ok"]), "a class cannot use another class's ability")

	var arc_adv := AdventureGame.new()
	arc_adv.reset_adventure(601, [{"owner_id": 1, "race": AdventureData.Race.HUMANO, "unit_class": CS.ARCHER}])
	arc_adv.terrain.fill(TacticsGame.Terrain.GRASS)
	var arc_hero: TacticsUnit = arc_adv.heroes()[0]
	var arc_enemy: TacticsUnit = arc_adv.living_units(TM.RED)[0]
	for other in arc_adv.living_units(TM.RED):
		if other != arc_enemy:
			other.hp = 0
	arc_hero.row = 4
	arc_hero.col = 1
	arc_enemy.row = 4
	arc_enemy.col = 3
	arc_enemy.hp = 24
	arc_enemy.max_hp = 24
	arc_enemy.def = 3
	_check(arc_adv.can_use_ability(arc_hero, "precise_shot"), "precise shot is available with an enemy at range 2")
	var shot := arc_adv.use_ability(arc_hero, "precise_shot", arc_enemy.id)
	_check(
		bool(shot["ok"]) and int(shot["damage"]) == arc_hero.atk + 2 and arc_enemy.hp == 24 - (arc_hero.atk + 2),
		"precise shot adds +2 damage and ignores defense"
	)
	_check(arc_hero.attacked and not arc_adv.can_use_ability(arc_hero, "precise_shot"), "damage ability spends the action")
	arc_hero.attacked = false
	arc_enemy.row = 4
	arc_enemy.col = 4
	_check(arc_adv.can_use_ability(arc_hero, "precise_shot"), "precise shot is available at Chebyshev distance 3")
	arc_enemy.row = 4
	arc_enemy.col = 5
	_check(not arc_adv.can_use_ability(arc_hero, "precise_shot"), "precise shot requires a target within range 3")
	_check(not bool(arc_adv.use_ability(arc_hero, "precise_shot", arc_enemy.id)["ok"]), "precise shot rejects targets at distance 4")

	var mage_adv := AdventureGame.new()
	mage_adv.reset_adventure(602, [{"owner_id": 1, "race": AdventureData.Race.ELFO, "unit_class": TacticsGame.UnitClass.MAGE}])
	var mage_hero: TacticsUnit = mage_adv.heroes()[0]
	_check(String(mage_adv.find_ability(mage_hero, "summon_spirit").get("name", "")) == "Invocar Espíritu", "mage ability is Invocar Espíritu")
	_check(mage_adv.can_use_ability(mage_hero, "summon_spirit"), "summon ability is available when there is room")
	var mage_tile: int = mage_adv.summon_tiles(mage_hero)[0]
	var summon_ability := mage_adv.use_ability(mage_hero, "summon_spirit", -1, mage_tile >> 3, mage_tile & 7)
	_check(
		bool(summon_ability["ok"]) and mage_adv.owned_units(1).size() == 2 and mage_hero.attacked and not mage_hero.done,
		"summon ability creates a spirit, spends the action and keeps movement"
	)
	_check(not mage_adv.can_use_ability(mage_hero, "summon_spirit"), "summon ability cannot be used twice in one turn")

	# Snapshot round-trip.
	var snap := adv.to_snapshot()
	var copy := AdventureGame.new()
	copy.apply_snapshot(snap)
	_check(copy.map_seed == adv.map_seed and copy.turn_number == adv.turn_number and copy.winner == adv.winner, "snapshot keeps match metadata")
	_check(copy.terrain == adv.terrain, "snapshot keeps terrain")
	_check(copy.units.size() == adv.units.size(), "snapshot keeps every unit")
	var copy_ok := true
	for index in adv.units.size():
		var a := adv.units[index]
		var b := copy.units[index]
		if a.id != b.id or a.team != b.team or a.unit_class != b.unit_class or a.row != b.row or a.col != b.col:
			copy_ok = false
		if a.hp != b.hp or a.max_hp != b.max_hp or a.atk != b.atk or a.def != b.def or a.done != b.done:
			copy_ok = false
		if a.move_left != b.move_left or a.attacked != b.attacked:
			copy_ok = false
		if a.owner_id != b.owner_id or a.race != b.race or a.kind != b.kind or a.label != b.label:
			copy_ok = false
	_check(copy_ok, "snapshot round-trips every unit field")
	_check(copy.heroes().size() == 2 and copy.owned_units(7).size() == 3, "rebuilt snapshot keeps ownership queries")

	# Victory and defeat.
	var win := AdventureGame.new()
	win.reset_adventure(900, [{"owner_id": 1, "race": AdventureData.Race.HUMANO, "unit_class": CS.WARRIOR}])
	var win_hero: TacticsUnit = win.heroes()[0]
	var win_enemies := win.living_units(TM.RED)
	for index in win_enemies.size():
		win_enemies[index].hp = 1 if index == 0 else 0
	var last_enemy: TacticsUnit = win_enemies[0]
	win_hero.row = 4
	win_hero.col = 4
	last_enemy.row = 4
	last_enemy.col = 5
	win_hero.done = false
	var win_result := win.perform_attack(win_hero, last_enemy)
	_check(bool(win_result["ok"]) and win.winner == TM.BLUE, "defeating the last enemy wins the adventure for the heroes")

	var lose := AdventureGame.new()
	lose.reset_adventure(901, [{"owner_id": 1, "race": AdventureData.Race.HUMANO, "unit_class": CS.WARRIOR}])
	var lose_hero: TacticsUnit = lose.heroes()[0]
	var killer: TacticsUnit = lose.living_units(TM.RED)[0]
	lose_hero.hp = 1
	lose_hero.row = 4
	lose_hero.col = 4
	killer.row = 4
	killer.col = 5
	killer.done = false
	var lose_result := lose.perform_attack(killer, lose_hero)
	_check(bool(lose_result["ok"]) and lose.winner == TM.RED, "losing every hero loses the adventure")


func _test_manual_targeting_rules() -> void:
	var adv := AdventureGame.new()
	adv.reset_adventure(4242, [
		{"owner_id": 1, "race": AdventureData.Race.HUMANO, "unit_class": CS.ARCHER},
		{"owner_id": 2, "race": AdventureData.Race.HUMANO, "unit_class": CS.WARRIOR},
	])
	adv.terrain.fill(TacticsGame.Terrain.GRASS)
	var hero: TacticsUnit = null
	var ally: TacticsUnit = null
	for unit in adv.heroes():
		if unit.owner_id == 1:
			hero = unit
		elif unit.owner_id == 2:
			ally = unit
	var enemies := adv.living_units(TM.RED)
	for index in enemies.size():
		enemies[index].hp = 0
	var enemy := enemies[0]
	enemy.hp = 24
	enemy.max_hp = 24
	enemy.def = 3
	enemy.done = false
	enemy.attacked = false
	enemy.row = 0
	enemy.col = 0
	hero.row = 4
	hero.col = 4
	hero.move_left = hero.move_range
	hero.attacked = false
	hero.done = false
	ally.row = 4
	ally.col = 5
	ally.hp = ally.max_hp
	ally.done = false
	ally.attacked = false
	_check(hero.min_range == 1 and hero.max_range == 3, "archer has no minimum dead zone and reaches 3 tiles")
	_check(adv.in_attack_range(hero, 4, 6), "archer can attack an empty tile in range")
	_check(adv.in_attack_range(hero, 5, 5), "archer can attack diagonally in range")
	_check(adv.in_attack_range(hero, 7, 7), "archer can attack at Chebyshev distance 3")
	_check(not adv.in_attack_range(hero, 4, 4), "a unit cannot target its own tile")
	_check(not adv.in_attack_range(hero, 0, 4), "archer cannot attack at Chebyshev distance 4")
	_check(adv.attack_range_tiles(hero).size() == 48, "archer attack range covers every tile within Chebyshev radius 3 except itself")
	var warrior_range := adv.attack_range_tiles(ally)
	_check(warrior_range.size() == 8 and warrior_range.has((5 * 8) + 6), "warrior attack range covers all 8 surrounding tiles including diagonals")
	_check(adv.unit_has_action(hero) and not adv.attack_targets(hero).has(enemy), "unit can still act with only empty/ally tiles in attack range")
	hero.move_left = 0
	adv.settle_unit(hero)
	_check(not hero.done, "unit with manual attack available is not auto-finished")
	hero.move_left = hero.move_range

	var empty_result: Dictionary = adv.perform_manual_attack(hero, 4, 6)
	_check(bool(empty_result["ok"]) and str(empty_result["kind"]) == "empty" and int(empty_result["square"]) == 4 * 8 + 6, "basic attack accepts an empty tile in range")
	_check(hero.attacked and not hero.done and enemy.hp == 24, "attacking empty ground spends the action and damages nobody")
	_check(not bool(adv.perform_manual_attack(hero, 4, 7)["ok"]), "a spent attack action cannot attack again")
	hero.attacked = false
	hero.done = false
	_check(not bool(adv.perform_manual_attack(hero, 0, 4)["ok"]), "manual attack rejects tiles out of range")
	_check(not hero.attacked, "rejected attack does not consume the action")

	hero.attacked = false
	hero.done = false
	var ally_hp_before := ally.hp
	var ally_result: Dictionary = adv.perform_manual_attack(hero, ally.row, ally.col)
	_check(
		bool(ally_result["ok"]) and str(ally_result["kind"]) == "ally"
		and int(ally_result["damage"]) == maxi(1, hero.atk - ally.def) and ally.hp < ally_hp_before,
		"basic attack can hit an ally (friendly fire)"
	)
	_check(hero.attacked and adv.winner == -1, "friendly fire spends the action without ending the battle")
	hero.attacked = false
	hero.done = false
	ally.hp = 1
	var ally_kill: Dictionary = adv.perform_manual_attack(hero, ally.row, ally.col)
	_check(bool(ally_kill["ok"]) and bool(ally_kill["defeated"]) and not ally.is_alive() and adv.winner == -1, "friendly fire can defeat an ally without declaring blue victory")
	ally.hp = ally.max_hp
	ally.done = false
	hero.attacked = false
	hero.done = false
	enemy.hp = 1
	enemy.row = 4
	enemy.col = 7
	var kill: Dictionary = adv.perform_manual_attack(hero, 4, 7)
	_check(bool(kill["ok"]) and str(kill["kind"]) == "enemy" and bool(kill["defeated"]) and adv.winner == TM.BLUE, "manual attack still wins when defeating the last enemy")


func _test_movement_points_rules() -> void:
	var adv := AdventureGame.new()
	adv.reset_adventure(555, [{"owner_id": 1, "race": AdventureData.Race.HUMANO, "unit_class": CS.WARRIOR}])
	adv.terrain.fill(TacticsGame.Terrain.GRASS)
	var hero: TacticsUnit = adv.heroes()[0]
	var enemies := adv.living_units(TM.RED)
	for enemy in enemies:
		enemy.hp = 0
	enemies[0].hp = 24
	enemies[0].max_hp = 24
	enemies[0].atk = 9
	enemies[0].def = 3
	enemies[0].move_range = 4
	enemies[0].min_range = 1
	enemies[0].max_range = 1
	# Only the human hero and one enemy are alive; no AI companion in this rules test.
	hero.row = 7
	hero.col = 0
	hero.move_left = 4
	hero.attacked = false
	hero.done = false
	enemies[0].row = 3
	enemies[0].col = 0
	_check(adv.move_cost_to(hero, 5, 0) == 2, "moving two tiles costs two movement points")
	_check(adv.move_unit(hero, 5, 0), "hero can move two tiles with four movement points")
	_check(hero.move_left == 2, "two-tile move spends two of four movement points")
	_check(not hero.done and adv.unit_has_action(hero), "hero with movement and action left stays active")
	var reach := adv.reachable_tiles(hero)
	_check(reach.has(5 * 8 + 2) and not reach.has(5 * 8 + 3), "remaining movement limits the next reachable tiles")
	_check(adv.unit_has_action(hero, true), "next-turn peek ignores spent movement")
	_check(adv.move_unit(hero, 4, 0), "hero can move again with remaining movement points")
	_check(hero.move_left == 1, "one-tile move spends one movement point")
	_check(adv.can_attack(hero, enemies[0]) and absi(hero.row - enemies[0].row) + absi(hero.col - enemies[0].col) == 1, "hero is now adjacent to the enemy")
	var result := adv.perform_attack(hero, enemies[0])
	_check(bool(result["ok"]) and hero.attacked and not hero.done, "attacking marks the action used but keeps the unit active with movement left")
	_check(hero.move_left == 1 and adv.unit_has_action(hero), "unit can still move after attacking if movement remains")
	_check(adv.attack_targets(hero).is_empty(), "a unit cannot attack twice in the same turn")
	_check(adv.move_unit(hero, 4, 1), "unit can spend its last movement point after attacking")
	adv.settle_unit(hero)
	_check(hero.move_left == 0 and hero.done, "unit finishes automatically when movement and action are spent")
	_check(not adv.unit_has_action(hero), "finished unit has no actions left")

	# Attacking from range with movement left also keeps the unit active; attacking with 0 movement finishes it.
	var adv2 := AdventureGame.new()
	adv2.reset_adventure(556, [{"owner_id": 1, "race": AdventureData.Race.HUMANO, "unit_class": CS.WARRIOR}])
	adv2.terrain.fill(TacticsGame.Terrain.GRASS)
	var hero2: TacticsUnit = adv2.heroes()[0]
	var target: TacticsUnit = adv2.living_units(TM.RED)[0]
	hero2.row = 4
	hero2.col = 4
	hero2.move_left = 0
	hero2.attacked = false
	hero2.done = false
	target.row = 4
	target.col = 5
	target.hp = 24
	target.max_hp = 24
	target.def = 3
	_check(adv2.unit_has_action(hero2), "unit with no movement left can still act if it can attack")
	var hit := adv2.perform_attack(hero2, target)
	_check(bool(hit["ok"]) and hero2.attacked and hero2.done, "attacking with no movement left finishes the unit")
	adv2.settle_unit(hero2)
	_check(not adv2.unit_has_action(hero2), "used unit has no actions left")
	# Starting a new turn refreshes movement and action.
	adv2.end_turn()
	adv2.end_turn()
	adv2.end_turn()
	_check(hero2.move_left == hero2.move_range and not hero2.attacked and not hero2.done, "new round restores movement points and attack action")


func _test_dexterity_order() -> void:
	# Every living unit rolls d20 + Destreza once at combat start.
	var adv := AdventureGame.new()
	adv.reset_adventure(4242, [
		{"owner_id": 1, "race": AdventureData.Race.ELFO, "unit_class": CS.ARCHER},
		{"owner_id": 2, "race": AdventureData.Race.HUMANO, "unit_class": CS.WARRIOR},
		{"owner_id": 3, "race": AdventureData.Race.ENANO, "unit_class": TacticsGame.UnitClass.MAGE},
	])
	var living := adv.living_units()
	_check(adv.round_number() == 1 and adv.turn_order.size() == living.size(), "order roll includes every living unit")
	var order_ok := true
	var seen: Array[int] = []
	for index in adv.turn_order.size():
		var unit := adv.unit_by_id(adv.turn_order[index])
		if unit == null or not unit.is_alive() or seen.has(unit.id):
			order_ok = false
		else:
			seen.append(unit.id)
			if unit.order_die < 1 or unit.order_die > 20 or unit.order_modifier != unit.dexterity \
					or unit.order_total != mini(20, unit.order_die + unit.dexterity):
				order_ok = false
		if index > 0:
			var prev := adv.unit_by_id(adv.turn_order[index - 1])
			if prev != null and unit != null and prev.order_total < unit.order_total:
				order_ok = false
	_check(order_ok, "turn order is sorted by d20 + Destreza descending with every unit once")
	_check(not adv.turn_roll_log.is_empty(), "order roll log is recorded for the dice presentation")
	_check(adv.active_unit_id == adv.turn_order[0] and adv.active_unit() != null, "first Destreza roll starts active")
	var total := adv.turn_order.size()
	var acted_ok := true
	var advanced_ids: Array[int] = []
	for index in total:
		var active_before := adv.active_unit()
		if active_before == null or active_before.done:
			acted_ok = false
			break
		advanced_ids.append(active_before.id)
		adv.end_turn()
		if index < total - 1 and not active_before.done:
			acted_ok = false
	_check(acted_ok and advanced_ids.size() == total, "each unit acts exactly once per round through its own turn")
	_check(adv.round_number() == 2, "after every unit acts once the round advances")
	_check(adv.turn_order == seen and adv.active_unit_id == adv.turn_order[0], "new round keeps the rolled order")
	var refreshed := true
	for unit in adv.units:
		if unit.is_alive() and (unit.done or unit.attacked or unit.move_left != unit.move_range):
			refreshed = false
	_check(refreshed, "new round refreshes every living unit's movement and action")

	# Tie: only tied units reroll, repeating until the order is unique.
	TacticsGame.test_roll_provider = func(unit: TacticsUnit, is_reroll: bool) -> int:
		if not is_reroll:
			return clampi(10 - unit.dexterity, 1, 20)
		return 15 if unit.team == TM.BLUE else 5
	var tie_adv := AdventureGame.new()
	tie_adv.reset_adventure(123, [{"owner_id": 1, "race": AdventureData.Race.HUMANO, "unit_class": CS.WARRIOR}], 1)
	TacticsGame.test_roll_provider = _default_roll_provider
	var tie_units := tie_adv.living_units()
	_check(tie_units.size() == 2, "tie test has a hero and one enemy")
	var tie_rerolled := true
	for unit in tie_units:
		if unit.order_tie_rerolls < 1:
			tie_rerolled = false
	_check(tie_rerolled, "tied units reroll Destreza until the tie breaks")
	_check(
		tie_adv.turn_order.size() == 2 and tie_adv.unit_by_id(tie_adv.turn_order[0]).order_total
		> tie_adv.unit_by_id(tie_adv.turn_order[1]).order_total,
		"tie reroll produces a strict descending order"
	)
	var tied_log_entries := 0
	for entry in tie_adv.turn_roll_log:
		if int(entry.get("tie_round", 0)) > 0:
			tied_log_entries += 1
	_check(tied_log_entries == 2 and tie_adv.turn_roll_log.size() == 4, "tie log records the extra roll only for tied units")

	# Controlled provider: 3-player party with interleaved order by individual rolls.
	TacticsGame.test_roll_provider = func(unit: TacticsUnit, _is_reroll: bool) -> int:
		var target := 5
		if unit.team == TM.BLUE:
			target = 20 if unit.owner_id == 1 else (14 if unit.owner_id == 3 else 8)
		return clampi(target - unit.dexterity, 1, 20)
	var trio := AdventureGame.new()
	trio.reset_adventure(999, [
		{"owner_id": 1, "race": AdventureData.Race.ELFO, "unit_class": CS.ARCHER},
		{"owner_id": 2, "race": AdventureData.Race.HUMANO, "unit_class": CS.WARRIOR},
		{"owner_id": 3, "race": AdventureData.Race.ENANO, "unit_class": TacticsGame.UnitClass.MAGE},
	])
	TacticsGame.test_roll_provider = _default_roll_provider
	var first := trio.active_unit()
	_check(first != null and first.owner_id == 1 and first.label == "Elfo Arquero", "3-player party starts with the highest Destreza roll")
	trio.end_turn()
	var other_players_ready := true
	for unit in trio.units:
		if unit.is_alive() and unit.owner_id > 1 and unit.done:
			other_players_ready = false
	_check(first.done and other_players_ready, "ending player 1's unit does not finish other players' units")
	var next_hero := trio.active_unit()
	_check(next_hero != null and next_hero.owner_id == 3 and next_hero.label == "Enano Mago", "next human hero follows its own Destreza roll")
	trio.end_turn()
	var third_hero := trio.active_unit()
	_check(third_hero != null and third_hero.owner_id == 2, "third human hero acts after its own slot")
	trio.end_turn()
	_check(third_hero.done and trio.active_unit() != null and trio.active_unit().team == TM.RED, "after the last hero the enemies act individually")
	var enemy_turns := 0
	while trio.active_unit() != null and trio.active_unit().team == TM.RED and enemy_turns < 2:
		enemy_turns += 1
		trio.end_turn()
	if trio.active_unit() != null and trio.active_unit().team == TM.RED:
		enemy_turns += 1
	_check(third_hero.done and enemy_turns == 3, "all three enemies get individual turns")
	trio.end_turn()
	_check(trio.round_number() == 2 and trio.active_unit() != null and trio.active_unit().team == TM.BLUE, "round wraps after every enemy acted")

	# Summons roll Destreza when invoked and join the order without stealing the current turn.
	TacticsGame.test_roll_provider = func(unit: TacticsUnit, _is_reroll: bool) -> int:
		var target := 5
		if unit.team == TM.BLUE:
			if unit.kind == TacticsUnit.Kind.SUMMON:
				target = 12
			elif unit.unit_class == TacticsGame.UnitClass.MAGE:
				target = 20
		else:
			target = 16 if unit.id == 2 else 5
		return clampi(target - unit.dexterity, 1, 20)
	var mage_adv := AdventureGame.new()
	mage_adv.reset_adventure(602, [{"owner_id": 1, "race": AdventureData.Race.HUMANO, "unit_class": TacticsGame.UnitClass.MAGE}], 1)
	var mage_hero: TacticsUnit = null
	var mage_enemies := mage_adv.living_units(TM.RED)
	for unit in mage_adv.units:
		if unit.team == TM.BLUE:
			mage_hero = unit
	_check(mage_enemies.size() == 1 and mage_hero != null, "summon test has a mage and one enemy")
	_check(mage_adv.active_unit_id == mage_hero.id and mage_adv.turn_order.size() == 2, "highest Destreza roll starts with the Mage")
	var mage_tile: int = mage_adv.summon_tiles(mage_hero)[0]
	var spirit := mage_adv.summon_spirit(mage_hero, mage_tile >> 3, mage_tile & 7)
	_check(
		spirit != null and spirit.order_die >= 1 and spirit.order_die <= 20
		and spirit.order_modifier == spirit.dexterity and spirit.order_total == mini(20, spirit.order_die + spirit.dexterity)
		and mage_adv.turn_order.has(spirit.id),
		"summoned spirit rolls Destreza and joins the turn order"
	)
	_check(
		spirit != null and mage_adv.turn_order.find(spirit.id) > mage_adv.turn_index,
		"new spirit is queued for a later turn without stealing the caster's current turn"
	)
	_check(spirit != null and not spirit.done and mage_adv.active_unit_id == mage_hero.id, "summon keeps the caster active")
	mage_adv.end_turn()
	_check(mage_adv.active_unit_id == mage_enemies[0].id, "enemy with higher roll acts before the newly summoned spirit")
	mage_adv.end_turn()
	_check(mage_adv.active_unit_id == spirit.id and not spirit.done, "summoned spirit receives its own separate turn")
	_check(mage_hero.done and mage_enemies[0].done, "previously finished units stay finished while the spirit acts")
	mage_adv.end_turn()
	_check(mage_adv.active_unit_id == mage_hero.id and mage_adv.round_number() == 2, "new round begins with the same rolled order")
	var snap := mage_adv.to_snapshot()
	var copy := AdventureGame.new()
	copy.apply_snapshot(snap)
	var snap_ok := copy.active_unit_id == mage_adv.active_unit_id and copy.turn_order == mage_adv.turn_order \
		and copy.turn_index == mage_adv.turn_index and copy.round_number() == mage_adv.round_number() \
		and copy.turn_roll_log.size() == mage_adv.turn_roll_log.size()
	for unit in mage_adv.units:
		var copied := copy.unit_by_id(unit.id)
		if copied == null or copied.dexterity != unit.dexterity or copied.strength != unit.strength \
				or copied.intelligence != unit.intelligence or copied.luck != unit.luck \
				or copied.level != unit.level or copied.xp != unit.xp \
				or copied.order_die != unit.order_die or copied.order_total != unit.order_total:
			snap_ok = false
	TacticsGame.test_roll_provider = _default_roll_provider
	_check(snap_ok, "snapshot round-trips attributes, level, rolls, active unit and turn order")


func _test_disconnect_rules() -> void:
	var adv := AdventureGame.new()
	adv.reset_adventure(4242, [
		{"owner_id": 1, "race": AdventureData.Race.HUMANO, "unit_class": CS.WARRIOR},
		{"owner_id": 2, "race": AdventureData.Race.ELFO, "unit_class": TacticsGame.UnitClass.MAGE},
		{"owner_id": 3, "race": AdventureData.Race.ENANO, "unit_class": CS.ARCHER},
	])
	var hero1: TacticsUnit = null
	var hero2: TacticsUnit = null
	var hero3: TacticsUnit = null
	var enemies := adv.living_units(TM.RED)
	for unit in adv.heroes():
		match unit.owner_id:
			1: hero1 = unit
			2: hero2 = unit
			3: hero3 = unit
	var spirit := adv.add_unit(TM.BLUE, CS.WARRIOR, 6, 6, 2)
	AdventureData.apply_stats(spirit, AdventureData.SUMMON_STATS)
	spirit.kind = TacticsUnit.Kind.SUMMON
	spirit.label = AdventureData.SUMMON_NAME
	TacticsGame.test_roll_provider = func(unit: TacticsUnit, _is_reroll: bool) -> int:
		var target := 6
		if unit.owner_id == 1:
			target = 20
		elif unit.kind == TacticsUnit.Kind.SUMMON:
			target = 14
		elif unit.owner_id == 2:
			target = 16
		elif unit.owner_id == 3:
			target = 4
		else:
			target = 12 - enemies.find(unit) * 2
		return clampi(target - unit.dexterity, 1, 20)
	adv._roll_turn_order(1)
	adv._begin_round(false)
	TacticsGame.test_roll_provider = _default_roll_provider
	_check(adv.active_unit_id == hero1.id, "disconnect rules setup starts with owner 1 hero")
	adv.end_turn()
	_check(adv.active_unit_id == hero2.id, "owner 2 mage is active before disconnecting")
	var total_before := adv.units.size()
	var order_before := adv.turn_order.size()
	var removal: Dictionary = adv.remove_owners_units([2])
	_check(
		removal.get("removed_ids", []).has(hero2.id) and (removal.get("removed_ids", []) as Array).has(spirit.id)
		and (removal.get("removed_ids", []) as Array).size() == 2,
		"continuing without a player removes the hero and every summon owned by that player"
	)
	_check(adv.unit_by_id(hero2.id) == null and adv.unit_by_id(spirit.id) == null, "removed units disappear from the battlefield")
	_check(adv.units.size() == total_before - 2 and adv.turn_order.size() == order_before - 2, "removed units leave both units and the initiative order")
	_check(adv.active_unit_id == enemies[0].id and adv.turn_index == adv.turn_order.find(enemies[0].id), "removing the active unit advances to the next surviving initiative unit")
	_check(not adv.turn_order.has(hero2.id) and not adv.turn_order.has(spirit.id), "removed ids no longer consume turns in the order")
	var active_before := adv.active_unit_id
	var removal3: Dictionary = adv.remove_owners_units([3])
	_check(
		(removal3.get("removed_ids", []) as Array).has(hero3.id) and adv.unit_by_id(hero3.id) == null
		and adv.active_unit_id == active_before and not adv.turn_order.has(hero3.id),
		"removing a non-active player's units keeps the current active unit"
	)
	_check(adv.winner == -1 and adv.unit_by_id(hero1.id) != null, "remaining heroes and combat state stay valid after removals")
	var snap := adv.to_snapshot()
	var copy := AdventureGame.new()
	copy.apply_snapshot(snap)
	_check(
		copy.unit_by_id(hero2.id) == null and copy.unit_by_id(spirit.id) == null and copy.unit_by_id(hero3.id) == null
		and copy.active_unit_id == adv.active_unit_id and copy.turn_order == adv.turn_order,
		"snapshot after removing players carries no removed units or turn slots"
	)

	var solo := AdventureGame.new()
	solo.reset_adventure(900, [{"owner_id": 1, "race": AdventureData.Race.HUMANO, "unit_class": CS.WARRIOR}])
	var last_hero: TacticsUnit = solo.heroes()[0]
	var solo_removal: Dictionary = solo.remove_owners_units([1])
	_check(
		(solo_removal.get("removed_ids", []) as Array).has(last_hero.id) and solo.heroes().is_empty()
		and solo.winner == TM.RED and solo.active_unit_id == -1,
		"if the last hero leaves, the adventure ends in defeat without leaving a ghost unit"
	)


func _test_enemy_ai() -> void:
	var game := AdventureGame.new()
	game.reset_adventure(77, [
		{"owner_id": 1, "race": AdventureData.Race.HUMANO, "unit_class": CS.WARRIOR},
		{"owner_id": 2, "race": AdventureData.Race.HUMANO, "unit_class": CS.WARRIOR},
		{"owner_id": 3, "race": AdventureData.Race.HUMANO, "unit_class": CS.WARRIOR},
	])
	game.terrain.fill(TacticsGame.Terrain.GRASS)
	var hero: TacticsUnit = game.heroes()[0]
	for hero_unit in game.heroes():
		if hero_unit != hero:
			hero_unit.hp = 0
	var enemies := game.living_units(TM.RED)
	_check(enemies.size() == 3, "three heroes face three enemies in the AI test setup")
	for enemy in enemies:
		enemy.unit_class = CS.WARRIOR
		enemy.min_range = 1
		enemy.max_range = 1
		enemy.atk = 9
		enemy.def = 3
		enemy.max_hp = 24
		enemy.move_range = 4
		enemy.move_left = 4
		enemy.hp = enemy.max_hp
		enemy.done = false
		enemy.attacked = false
	for index in enemies.size():
		enemies[index].done = true
		enemies[index].hp = enemies[index].max_hp
	var attacker := enemies[0]
	attacker.done = false
	attacker.hp = attacker.max_hp
	hero.row = 4
	hero.col = 4
	attacker.row = 4
	attacker.col = 5
	var plan := EnemyAI.plan_action(game, attacker)
	_check(str(plan["type"]) == "attack" and int(plan["target_id"]) == hero.id, "AI attacks an adjacent target")
	var hero_hp := hero.hp
	var event := game.execute_enemy_plan(attacker, plan)
	_check(str(event["kind"]) == "attack" and int(event["damage"]) == attacker.atk - hero.def, "AI attack event reports the damage")
	_check(hero.hp == hero_hp - (attacker.atk - hero.def) and attacker.done, "AI attack applies damage and spends the enemy action")

	var mover := enemies[1]
	mover.done = false
	mover.hp = mover.max_hp
	hero.done = false
	hero.hp = hero.max_hp
	hero.row = 4
	hero.col = 4
	mover.row = 5
	mover.col = 6
	# Keep the board clear around them, with the target two Chebyshev cells away (out of range 1, inside move range).
	attacker.row = 0
	attacker.col = 0
	attacker.hp = 0
	for index in enemies.size():
		if index >= 2:
			enemies[index].row = 0
			enemies[index].col = 7 - index
			enemies[index].hp = 0
	game.terrain.fill(TacticsGame.Terrain.GRASS)
	var move_plan := EnemyAI.plan_action(game, mover)
	_check(
		str(move_plan["type"]) == "move_attack" and int(move_plan["target_id"]) == hero.id,
		"AI moves into attack range and attacks when it cannot strike from where it stands"
	)
	var hero_hp_before := hero.hp
	var move_event := game.execute_enemy_plan(mover, move_plan)
	_check(str(move_event["kind"]) == "move_attack" and mover.done, "AI move-attack moves and spends the enemy action")
	_check(game.distance_between(mover, hero) == 1, "AI move-attack ends adjacent to the target")
	_check(hero.hp == hero_hp_before - (mover.atk - hero.def), "AI move-attack applies damage after moving")

	var walker := enemies[2]
	walker.done = false
	walker.hp = walker.max_hp
	hero.hp = hero.max_hp
	hero.done = false
	hero.row = 7
	hero.col = 0
	walker.row = 1
	walker.col = 7
	for enemy in enemies:
		if enemy != walker:
			enemy.hp = 0
			enemy.done = true
	game.terrain.fill(TacticsGame.Terrain.GRASS)
	var walk_plan := EnemyAI.plan_action(game, walker)
	_check(str(walk_plan["type"]) == "move", "AI moves closer when no attack is possible this turn")
	var walk_event := game.execute_enemy_plan(walker, walk_plan)
	_check(str(walk_event["kind"]) == "move" and walker.done, "AI approach move spends the enemy action")
	var before_distance := absi(1 - 7) + absi(7 - 0)
	var after_distance := absi(walker.row - 7) + absi(walker.col - 0)
	_check(after_distance < before_distance, "AI approach reduces the distance to the target")

	var blocked := enemies[1]
	blocked.done = false
	blocked.hp = blocked.max_hp
	blocked.row = 0
	blocked.col = 0
	hero.row = 7
	hero.col = 7
	game.terrain.fill(TacticsGame.Terrain.ROCK)
	game.terrain[0] = TacticsGame.Terrain.GRASS
	var wait_plan := EnemyAI.plan_action(game, blocked)
	_check(str(wait_plan["type"]) == "wait", "boxed-in AI waits")
	var wait_event := game.execute_enemy_plan(blocked, wait_plan)
	_check(str(wait_event["kind"]) == "wait" and blocked.done, "waiting enemy still ends its action")

	# AI must path around walls instead of waiting because greedy Manhattan line is blocked.
	var maze := TacticsGame.new()
	maze.terrain.fill(TacticsGame.Terrain.ROCK)
	for row in range(8):
		maze.terrain[row * 8 + 0] = TacticsGame.Terrain.GRASS
		maze.terrain[row * 8 + 4] = TacticsGame.Terrain.GRASS
	for col in range(0, 5):
		maze.terrain[7 * 8 + col] = TacticsGame.Terrain.GRASS
	var maze_ally := _find_unit(maze, TM.BLUE, CS.ARCHER)
	var maze_prey := _find_unit(maze, TM.RED, CS.WARRIOR, 0)
	for unit in maze.units:
		if unit != maze_ally and unit != maze_prey:
			unit.hp = 0
	maze_ally.row = 4
	maze_ally.col = 0
	maze_ally.done = false
	maze_ally.attacked = false
	maze_ally.move_left = maze_ally.move_range
	maze_prey.row = 4
	maze_prey.col = 4
	maze_prey.hp = 24
	maze_prey.max_hp = 24
	maze_prey.done = false
	_check(maze.distance_between(maze_ally, maze_prey) == 4, "maze target is out of the archer's Chebyshev range")
	var maze_plan := EnemyAI.plan_action(maze, maze_ally)
	var maze_plan_type := str(maze_plan.get("type", ""))
	_check(
		(maze_plan_type == "move" or maze_plan_type == "move_attack")
		and int(maze_plan.get("row", -1)) >= 6,
		"AI moves toward the wall opening instead of waiting behind it"
	)
	maze_ally.row = 7
	maze_ally.col = 0
	maze_prey.row = 7
	maze_prey.col = 1
	var adjacent_archer_plan := EnemyAI.plan_action(maze, maze_ally)
	_check(
		str(adjacent_archer_plan["type"]) == "attack" and int(adjacent_archer_plan["target_id"]) == maze_prey.id,
		"archer AI attacks an adjacent enemy without a dead zone"
	)


func _test_rank_one_class_abilities() -> void:
	# Healer Plegaria: heals self and allied units within 2 tiles (Chebyshev).
	var heal_adv := AdventureGame.new()
	heal_adv.reset_adventure(321, [
		{"owner_id": 1, "race": AdventureData.Race.HUMANO, "unit_class": CS.HEALER},
		{"owner_id": 2, "race": AdventureData.Race.ELFO, "unit_class": CS.WARRIOR},
		{"owner_id": 3, "race": AdventureData.Race.HUMANO, "unit_class": CS.WARRIOR},
	], 1)
	heal_adv.terrain.fill(TacticsGame.Terrain.GRASS)
	var healer: TacticsUnit = null
	var ally_near: TacticsUnit = null
	var ally_far: TacticsUnit = null
	for hero in heal_adv.heroes():
		if hero.owner_id == 1:
			healer = hero
		elif hero.owner_id == 2:
			ally_near = hero
		else:
			ally_far = hero
	var heal_enemy: TacticsUnit = heal_adv.living_units(TM.RED)[0]
	_check(healer != null and ally_near != null and ally_far != null, "Healer party has three heroes")
	healer.row = 4
	healer.col = 4
	ally_near.row = 4
	ally_near.col = 5
	ally_far.row = 4
	ally_far.col = 7
	heal_enemy.row = 0
	heal_enemy.col = 0
	for unit in [healer, ally_near, ally_far]:
		unit.hp = maxi(1, unit.max_hp - 5)
		unit.attacked = false
		unit.done = false
		unit.move_left = unit.move_range
	heal_enemy.hp = maxi(1, heal_enemy.max_hp - 5)
	var enemy_hp_before := heal_enemy.hp
	_check(heal_adv.can_use_ability(healer, "prayer"), "Healer Plegaria is available when allies are wounded")
	var prayer := heal_adv.use_ability(healer, "prayer")
	_check(
		bool(prayer.get("ok", false)) and int(prayer.get("healed", 0)) == 10
		and (prayer.get("healed_units", []) as Array).size() == 2,
		"Plegaria heals the Healer and one nearby ally for 5 each"
	)
	_check(
		healer.hp == healer.max_hp and ally_near.hp == ally_near.max_hp
		and ally_far.hp == ally_far.max_hp - 5 and heal_enemy.hp == enemy_hp_before,
		"Plegaria reaches radius 2, not distance 3, and ignores enemies"
	)
	_check(healer.attacked and not heal_adv.can_use_ability(healer, "prayer"), "Plegaria spends the Healer action")
	healer.attacked = false
	healer.hp = healer.max_hp
	ally_near.hp = ally_near.max_hp
	ally_far.hp = ally_far.max_hp
	_check(not heal_adv.can_use_ability(healer, "prayer"), "Plegaria is disabled when nobody in range is wounded")

	# Rogue backstab: melee attack that ignores DEF with +3 damage.
	var rogue_adv := AdventureGame.new()
	rogue_adv.reset_adventure(322, [{"owner_id": 1, "race": AdventureData.Race.HUMANO, "unit_class": CS.ROGUE}], 1)
	rogue_adv.terrain.fill(TacticsGame.Terrain.GRASS)
	var rogue: TacticsUnit = rogue_adv.heroes()[0]
	var rogue_enemy: TacticsUnit = rogue_adv.living_units(TM.RED)[0]
	rogue.row = 4
	rogue.col = 4
	rogue_enemy.row = 4
	rogue_enemy.col = 5
	rogue_enemy.max_hp = 50
	rogue_enemy.hp = 50
	rogue_enemy.def = 50
	rogue.attacked = false
	rogue.done = false
	rogue.move_left = rogue.move_range
	_check(rogue_adv.can_use_ability(rogue, "backstab"), "Rogue backstab is available on an adjacent enemy")
	var backstab := rogue_adv.use_ability(rogue, "backstab", rogue_enemy.id)
	var expected_backstab := rogue.atk + 3
	_check(
		bool(backstab.get("ok", false)) and int(backstab.get("damage", 0)) == expected_backstab
		and rogue_enemy.hp == 50 - expected_backstab and rogue.attacked,
		"backstab adds +3 damage, ignores DEF and spends the action"
	)
	rogue_enemy.col = 6
	rogue.attacked = false
	rogue.done = false
	_check(not rogue_adv.can_use_ability(rogue, "backstab"), "Rogue backstab requires an adjacent target")

	# Lancer thrust: reach 2 attack with +2 damage.
	var lancer_adv := AdventureGame.new()
	lancer_adv.reset_adventure(323, [{"owner_id": 1, "race": AdventureData.Race.HUMANO, "unit_class": CS.LANCER}], 1)
	lancer_adv.terrain.fill(TacticsGame.Terrain.GRASS)
	var lancer: TacticsUnit = lancer_adv.heroes()[0]
	var lancer_enemy: TacticsUnit = lancer_adv.living_units(TM.RED)[0]
	lancer.row = 4
	lancer.col = 4
	lancer_enemy.row = 4
	lancer_enemy.col = 6
	lancer_enemy.max_hp = 50
	lancer_enemy.hp = 50
	lancer_enemy.def = 3
	lancer.attacked = false
	lancer.done = false
	lancer.move_left = lancer.move_range
	_check(lancer_adv.can_use_ability(lancer, "lance_thrust"), "Lancer Estocada reaches a target at distance 2")
	var thrust := lancer_adv.use_ability(lancer, "lance_thrust", lancer_enemy.id)
	var expected_thrust := maxi(1, lancer.atk + 2 - lancer_enemy.def)
	_check(
		bool(thrust.get("ok", false)) and int(thrust.get("damage", 0)) == expected_thrust
		and lancer_enemy.hp == 50 - expected_thrust and lancer.attacked,
		"Estocada adds +2 damage at range 2 and spends the action"
	)
	lancer_enemy.col = 7
	lancer.attacked = false
	lancer.done = false
	_check(not lancer_adv.can_use_ability(lancer, "lance_thrust"), "Estocada cannot reach distance 3")


func _test_adventure_local_flow() -> void:
	var scene: PackedScene = load("res://scenes/main.tscn")
	var main: TacticsMain = scene.instantiate()
	var test_settings_path := "user://test_settings_reinos_adventure.json"
	_cleanup_settings_files(test_settings_path)
	main.settings_path = test_settings_path
	main._adventure_seed_override = 20261223
	main._adventure_turn_delay = 0.02
	main._adventure_step_delay = 0.01
	root.add_child(main)
	await process_frame
	await process_frame
	await process_frame

	_check(main._menu_host_button != null and main._menu_join_button != null, "menu offers host and join online actions")
	_check(main._menu_ip_edit != null and main._menu_ip_edit.text == "127.0.0.1", "menu defaults join IP to localhost")
	_check(main._menu_port_edit != null and main._menu_port_edit.text == "7777", "menu defaults port to 7777")
	_check(main._menu_adventure_button != null, "menu offers local solo adventure")
	_check(main._online != null and main._online.name == "OnlineSession", "main scene creates the OnlineSession node")
	_check(not main._lobby_layer.visible, "lobby overlay starts hidden")
	_check(main._action_menu != null and not main._action_menu.visible, "action menu exists and starts hidden")

	# Local lobby: solo defaults to 1v1 without an AI companion; pick Elf Mage for player 1.
	main._menu_adventure_button.pressed.emit()
	await process_frame
	_check(main.screen == TacticsMain.Screen.LOBBY and main._lobby_layer.visible, "local adventure opens the hero lobby")
	_check(not main.board_view.visible and not main._hud_panels[0].visible, "lobby hides the gameplay board and HUD")
	_check(main._lobby_players_box.get_child_count() == 1, "local lobby lists only player 1 by default")
	_check(main._lobby_players_toggle_button.text == "JUGADORES LOCALES: 1", "local lobby starts with one local player")
	_check(main._lobby_bots_button.visible and main._lobby_bots_button.text == "BOTS ALIADOS: 0", "local lobby starts with zero AI bot allies")
	_check(main._lobby_enemies_button.visible and main._lobby_enemies_button.text == "ENEMIGOS: 1", "local lobby starts with one enemy")
	_check(main._lobby_subtitle.text.contains("1v1"), "local lobby announces the default 1v1 matchup")
	_check(not main._lobby_p2_race_button.visible and not main._lobby_p2_class_button.visible, "local lobby hides second hero selectors with no companion")
	main._lobby_self_race_button.pressed.emit()
	main._lobby_self_class_button.pressed.emit()
	main._lobby_self_class_button.pressed.emit()
	await process_frame
	_check(main._lobby_self_race_button.text == "RAZA: Elfo", "race button cycles to Elf")
	_check(main._lobby_self_class_button.text == "CLASE: Mago", "class button cycles to Mage")
	_check(main._lobby_desc_label.text.contains("Mago"), "lobby describes the selected class")
	main._lobby_start_button.pressed.emit()
	await process_frame
	await process_frame
	_check(main.screen == TacticsMain.Screen.GAME and main.mode == TacticsMain.GameMode.LOCAL_ADVENTURE, "lobby start enters local adventure match")
	_check(main.board_view.visible and main._hud_panels[0].visible, "local adventure shows the board and HUD again")
	_check(main.game is AdventureGame, "adventure match uses AdventureGame rules")
	var adv := main.game as AdventureGame
	_check(adv.map_seed == 20261223, "local adventure uses the configured procedural seed")
	_check(main.log_lines.has("Ronda 1 · Por Destreza") and main.log_lines.has("Campo procedural · semilla 20261223"), "adventure log announces round and seed")
	_check(adv.heroes().size() == 1 and adv.living_units(TM.RED).size() == 1, "local 1-player default is a 1v1 encounter")
	_check(not main.log_lines.has("Compañero controlado por la IA: Elfo Arquero.") and not adv.ai_ally_has_actions(), "default 1-player adventure has no AI companion")
	var order_logged := false
	for line in main.log_lines:
		if line.begins_with("Orden: ") and line.contains("DES "):
			order_logged = true
	_check(order_logged, "adventure log lists the initiative order")
	_check(main._mode_label.text.contains("RONDA 1") and main._mode_label.text.contains("AVENTURA LOCAL"), "HUD shows local adventure round")
	var hero: TacticsUnit = null
	var ai_heroes := 0
	for unit in adv.heroes():
		if unit.owner_id == 1:
			hero = unit
		elif unit.owner_id == AdventureData.AI_OWNER_ID:
			ai_heroes += 1
	_check(hero != null and hero.label == "Elfo Mago" and hero.kind == TacticsUnit.Kind.HERO, "Elf Mage hero is created for the local player")
	_check(hero.max_hp == 20 and hero.atk == 11 and hero.def == 3 and hero.luck == 0 and hero.max_range == 2, "Elf Mage hero carries race and class stats")
	_check(hero.move_left == 4 and not hero.attacked, "hero starts with full movement points and attack available")
	_check(ai_heroes == 0, "default 1v1 has no AI-controlled ally")
	# Faster AI units act first on their own initiative turns; wait for the player's hero turn.
	var human_active := await _wait_for_human_active(main, 1, 8.0)
	_check(human_active != null and human_active.id == hero.id, "initiative order reaches the human Mage turn")
	_check(
		main.selected_unit == null and main.board_view.active_square == hero.square_index(),
		"board highlights the active hero tile before the unit is selected"
	)
	_check(main._turn_banner.text == "TURNO DE ELFO MAGO", "turn banner announces the active unit")
	_check(main._status_label.text.contains("Tu turno") and main._status_label.text.contains("Elfo Mago"), "HUD says it is the player's hero turn")
	_check(main._end_turn_button.text == "ESPERAR UNIDAD" and not main._end_turn_button.disabled, "adventure HUD offers per-unit Wait instead of team End Turn")
	_check(main._info_title.text == "TU HÉROE" and main._info_body.text.contains("Elfo Mago") and not main._info_body.text.contains("Compañero IA"), "info panel summarises the solo hero without a companion")
	_check(main._info_body.text.contains("Unidad activa: Elfo Mago"), "info panel shows the active unit")

	# Select the mage: the action menu opens near the unit and highlights wait for a choice.
	await _click_board_view(main, hero.row, hero.col)
	_check(main.selected_unit == hero and main.phase == TacticsMain.Phase.MOVING, "clicking the hero selects it")
	_check(main._action_menu.visible and main._action_focus == "", "selecting a unit opens the action menu")
	_check(main._action_menu_title.text == "Elfo Mago", "action menu shows the unit name")
	_check(main._action_menu_move_button.text == "MOVER (4)" and not main._action_menu_move_button.disabled, "action menu shows remaining movement points and enables Move")
	_check(main._action_menu_attack_button.disabled == main.attack_targets_by_square.is_empty(), "Attack is enabled only when a target is in range")
	_check(main._action_menu_abilities_button.visible and not main._action_menu_abilities_button.disabled, "Mage action menu shows Habilidades")
	_check(not main._action_menu_wait_button.disabled and not main._action_menu_cancel_button.disabled, "Wait and Cancel are always available")
	_check(main.board_view.reachable_tiles.is_empty() and main.board_view.summon_tiles.is_empty() and main.board_view.attack_targets.is_empty(), "board highlights wait until an action is chosen")
	_check(main._status_label.text == "Elige acción", "HUD asks the player to choose an action")

	# Open Habilidades: the class ability list offers Invocar Espíritu.
	main._action_menu_abilities_button.pressed.emit()
	await process_frame
	_check(main._ability_menu.visible and not main._action_menu.visible, "choosing Habilidades opens the class ability list")
	_check(main._status_label.text == "Elige habilidad", "HUD asks the player to choose an ability")
	_check(main._ability_buttons.has("summon_spirit") and not main._ability_buttons["summon_spirit"].disabled, "mage ability Invocar Espíritu is listed and enabled")
	_check(main._ability_desc_label.text.contains("Espíritu"), "ability list describes the mage ability")
	main._ability_buttons["summon_spirit"].pressed.emit()
	await process_frame
	_check(main._action_focus == "ability" and main._selected_ability == "summon_spirit" and not main._ability_menu.visible, "choosing the summon ability enters target selection")
	_check(main.summon_tiles.size() >= 1 and main.board_view.summon_tiles == main.summon_tiles, "summon ability highlights summon tiles")
	_check(main.board_view.reachable_tiles.is_empty() and main.board_view.attack_targets.is_empty(), "only ability targets are highlighted while targeting")
	_check(main._status_label.text == "Elige casilla violeta", "HUD guides the summon tile choice")
	var summon_square: int = main.summon_tiles[0]
	await _click_board_view(main, summon_square >> 3, summon_square & 7)
	await process_frame
	_check(hero.attacked and not hero.done and hero.move_left == hero.move_range, "summoning spends the mage action but keeps its movement points")
	var spirit: TacticsUnit = null
	for unit in adv.units:
		if unit.kind == TacticsUnit.Kind.SUMMON and unit.owner_id == 1:
			spirit = unit
	_check(spirit != null and spirit.label == "Espíritu" and spirit.row == (summon_square >> 3) and spirit.col == (summon_square & 7), "summon click places an owned Spirit on the tile")
	_check(main.log_lines.has("Elfo Mago invoca a Espíritu"), "summoning is logged")
	_check(main.selected_unit != null and main.selected_unit.id == hero.id and main._action_menu.visible, "mage stays selected with the action menu after summoning")
	_check(main._action_menu_abilities_button.disabled and not main._action_menu_move_button.disabled, "after using the ability Habilidades is disabled while Move remains available")
	_check(main._action_menu_attack_button.disabled and main._action_menu_move_button.text == "MOVER (4)", "after summoning, Attack is disabled and the remaining movement is shown")

	# Summoned spirits wait for their own initiative turn and cannot be commanded out of turn.
	_check(spirit != null and adv.turn_order.has(spirit.id) and spirit.order_die >= 1 and spirit.order_die <= 20 and spirit.order_modifier == spirit.dexterity, "summoned spirit joins the turn order with its own initiative")
	_check(adv.active_unit_id == hero.id and adv.turn_order.find(spirit.id) > adv.turn_index, "summoned spirit is scheduled for a later separate turn")
	await _click_board_view(main, spirit.row, spirit.col)
	_check(main.selected_unit == null and main._info_title.text == "AVISO" and main._info_body.text.contains("No es el turno"), "summoned spirit cannot be commanded during the mage's turn")
	await _click_board_view(main, hero.row, hero.col)
	_check(main.selected_unit != null and main.selected_unit.id == hero.id and main._action_menu.visible, "mage can be selected again with remaining movement")
	_check(main._action_menu_attack_button.disabled and main._action_menu_abilities_button.disabled and not main._action_menu_move_button.disabled, "after the ability only Move and Wait remain")
	main._action_menu_wait_button.pressed.emit()
	await process_frame
	_check(hero.done and main.selected_unit == null and not main._action_menu.visible, "Wait ends only the active mage turn and closes the menu")

	# AI units between the mage and the spirit resolve automatically; the spirit gets its own turn.
	var spirit_turn := await _wait_for_active_unit(main, spirit.id, 10.0)
	_check(spirit_turn != null and spirit_turn.id == spirit.id, "summoned spirit receives its own separate turn in initiative order")
	if spirit_turn != null:
		_check(hero.done, "the finished mage does not act again during the spirit turn")
		await _click_board_view(main, spirit.row, spirit.col)
		_check(main.selected_unit != null and main.selected_unit.id == spirit.id and main._action_menu.visible, "spirit can be selected when its own turn arrives")
		_check(main._action_menu_move_button.text == "MOVER (4)", "spirit menu shows its movement points")
		main._action_menu_move_button.pressed.emit()
		await process_frame
		_check(main._action_focus == "move" and main.board_view.reachable_tiles == main.reachable_tiles and not main.reachable_tiles.is_empty(), "choosing Move highlights the spirit's reachable tiles")
		_check(main.board_view.summon_tiles.is_empty(), "only movement tiles are highlighted in move mode")
		var spirit_move: int = main.reachable_tiles[0]
		var chosen_cost := 99
		for square_variant in main.reachable_tiles:
			var square := int(square_variant)
			var cost := adv.move_cost_to(spirit, square >> 3, square & 7)
			if cost < chosen_cost:
				chosen_cost = cost
				spirit_move = square
		await _click_board_view(main, spirit_move >> 3, spirit_move & 7)
		await process_frame
		_check(spirit.row == (spirit_move >> 3) and spirit.col == (spirit_move & 7), "spirit moves to the chosen reachable tile")
		_check(spirit.move_left == spirit.move_range - chosen_cost and chosen_cost >= 1, "moving spends the path cost in movement points")
		_check(not spirit.done and main.selected_unit != null and main.selected_unit.id == spirit.id and main._action_menu.visible, "spirit stays selected with the action menu after moving")
		main._action_menu_wait_button.pressed.emit()
		await process_frame
		_check((spirit.done or adv.round_number() >= 2) and main.selected_unit == null and not main._action_menu.visible, "Wait finishes the spirit on its own turn")

	var enemy_labels: Array[String] = []
	for enemy in adv.living_units(TM.RED):
		enemy_labels.append(_unit_label_for_log(enemy))
	var round_two_human := await _wait_for_round_human(main, 2, 12.0)
	_check(round_two_human != null, "enemy resolves its own initiative turn into round 2")
	_check(adv.round_number() >= 2 and main.log_lines.has("Ronda 2 · Por Destreza"), "round 2 is reached and announced in the log")
	_check(main._mode_label.text.contains("RONDA 2"), "HUD advances to round 2")
	_check(not hero.done and hero.move_left == hero.move_range and not hero.attacked, "hero is ready again on round 2 with restored movement points")
	if spirit != null and spirit.is_alive():
		_check(not spirit.done and spirit.move_left == spirit.move_range and not spirit.attacked, "summoned spirit is reset for round 2")
	var enemies_acted := false
	for label in enemy_labels:
		for line in main.log_lines:
			if line.begins_with(label) and (line.contains(" se mueve") or line.contains(" ataca a ") or line.contains(" derrota a ") or line.contains(" espera")):
				enemies_acted = true
	_check(enemies_acted, "enemies acted on their own initiative turns")
	var owned_ready := adv.owned_units(1).size() >= 1
	for unit in adv.owned_units(1):
		if unit.done:
			owned_ready = false
	_check(owned_ready, "owned units are ready on their round 2 initiative turns")

	# Pause overlay and local adventure restart keep the mode.
	main._menu_button.pressed.emit()
	await process_frame
	_check(main._pause_layer.visible and not main._pause_restart_button.disabled and not main._action_menu.visible, "pause opens during local adventure and hides the action menu")
	main._pause_resume_button.pressed.emit()
	await process_frame
	main._restart_button.pressed.emit()
	await process_frame
	await process_frame
	_check(main.screen == TacticsMain.Screen.GAME and main.mode == TacticsMain.GameMode.LOCAL_ADVENTURE, "restart stays in local adventure")
	_check(main.game is AdventureGame and (main.game as AdventureGame).turn_number == 1 and main.log_lines.has("Ronda 1 · Por Destreza"), "restart creates a fresh adventure round")
	_check(
		(main.game as AdventureGame).heroes().size() == 1 and (main.game as AdventureGame).living_units(TM.RED).size() == 1,
		"restart keeps the 1v1 configuration"
	)

	# Return to menu restores the PVP game object and closes overlays.
	main._on_main_menu_pressed()
	await process_frame
	_check(main.screen == TacticsMain.Screen.MENU and main.mode == TacticsMain.GameMode.LOCAL_PVP, "menu restores local PVP mode")
	_check(not (main.game is AdventureGame) and main.log_lines.is_empty() and main._menu_layer.visible, "menu resets adventure state")
	_check(not main.board_view.visible and not main._hud_panels[0].visible and main._menu_backdrop.visible, "returning to menu hides board and HUD again")

	# Hosting smoke test: opening a room shows the online lobby and closing leaves it cleanly.
	main._menu_port_edit.text = "17891"
	main._menu_host_button.pressed.emit()
	await process_frame
	_check(main.screen == TacticsMain.Screen.LOBBY and main._online.is_host and main._online.in_lobby, "host button opens an online lobby")
	_check(main._lobby_subtitle.text.contains("ANFITRIÓN") and main._lobby_start_button.visible, "host lobby shows host controls")
	_check(main._lobby_status_label.text.contains("17891"), "host lobby shows the listening port")
	_check(
		not main._lobby_p2_race_button.visible and not main._lobby_players_toggle_button.visible
		and not main._lobby_bots_button.visible and not main._lobby_enemies_button.visible,
		"online lobby hides local-only hero controls"
	)
	main._lobby_self_class_button.pressed.emit()
	await process_frame
	_check(int(main._online.lobby_players[1]["unit_class"]) == CS.ARCHER, "host class pick updates the online lobby")
	main._lobby_leave_button.pressed.emit()
	await process_frame
	_check(main.screen == TacticsMain.Screen.MENU and not main._online.is_active(), "leaving the hosted lobby returns to the menu and closes the session")

	main.queue_free()
	await create_timer(0.25).timeout
	await process_frame
	await process_frame
	_cleanup_settings_files(test_settings_path)


func _test_adventure_local_modes_flow() -> void:
	var scene: PackedScene = load("res://scenes/main.tscn")
	var main: TacticsMain = scene.instantiate()
	var test_settings_path := "user://test_settings_reinos_local_modes.json"
	_cleanup_settings_files(test_settings_path)
	main.settings_path = test_settings_path
	main._adventure_seed_override = 31337
	main._adventure_turn_delay = 0.15
	main._adventure_step_delay = 0.02
	root.add_child(main)
	await process_frame
	await process_frame
	await process_frame

	# --- One local player: defaults to 1v1; adding one bot and one extra enemy makes 2v2 ---
	main._menu_adventure_button.pressed.emit()
	await process_frame
	_check(
		main._lobby_bots_button.text == "BOTS ALIADOS: 0" and main._lobby_enemies_button.text == "ENEMIGOS: 1"
		and main._lobby_subtitle.text.contains("1v1"),
		"1-player lobby defaults to 1v1 without bots"
	)
	main._lobby_bots_button.pressed.emit()
	main._lobby_enemies_button.pressed.emit()
	await process_frame
	_check(
		main._lobby_bots_button.text == "BOTS ALIADOS: 1" and main._lobby_enemies_button.text == "ENEMIGOS: 2",
		"lobby adds one ally bot and a second enemy"
	)
	main._lobby_start_button.pressed.emit()
	await process_frame
	await process_frame
	_check(main.mode == TacticsMain.GameMode.LOCAL_ADVENTURE and main.game is AdventureGame, "1-player local adventure starts with configured bots")
	var adv := main.game as AdventureGame
	_check(adv.heroes().size() == 2 and adv.living_units(TM.RED).size() == 2, "1-player local demo is 2 heroes vs 2 enemies")
	var human_hero: TacticsUnit = null
	var ai_hero: TacticsUnit = null
	for unit in adv.heroes():
		if unit.owner_id == 1:
			human_hero = unit
		elif unit.owner_id == AdventureData.AI_OWNER_ID:
			ai_hero = unit
	_check(human_hero != null and human_hero.label == "Humano Guerrero", "player hero uses the selected race and class")
	_check(ai_hero != null and ai_hero.label == "Elfo Arquero", "companion hero is AI controlled")
	_check(adv.human_side_has_actions() and adv.ai_ally_has_actions(), "both the human hero and the AI companion have actions")
	var human_active := await _wait_for_human_active(main, 1, 8.0)
	_check(human_active != null and human_active.id == human_hero.id, "player hero gets its own initiative turn")
	_check(not main._adventure_busy, "human turn is ready for the player")
	main._on_board_square_clicked(ai_hero.square_index())
	await process_frame
	_check(main.selected_unit == null and not main._action_menu.visible, "player cannot select the AI companion hero")
	_check(main._info_title.text == "AVISO" and main._info_body.text.contains("IA"), "clicking the AI companion explains that the AI controls it")
	var human_id := human_hero.id
	main._on_board_square_clicked(human_hero.square_index())
	_check(main.selected_unit != null and main.selected_unit.id == human_id and main._action_menu.visible, "human hero selection opens the action menu on its turn")
	main._action_menu_move_button.pressed.emit()
	_check(main._action_focus == "move" and main.reachable_tiles.size() >= 1, "choosing Move shows reachable tiles for the human hero")
	var human_round2: TacticsUnit = null
	if main.reachable_tiles.size() >= 1:
		var destination: int = main.reachable_tiles[0]
		var best_cost := 99
		for square_variant in main.reachable_tiles:
			var square := int(square_variant)
			var cost := adv.move_cost_to(human_hero, square >> 3, square & 7)
			if cost < best_cost:
				best_cost = cost
				destination = square
		main._on_board_square_clicked(destination)
		if main.selected_unit != null and main.selected_unit.id == human_id and main._action_menu.visible:
			_check(main._adventure_busy == false and not human_hero.done, "hero stays active after spending part of its movement")
			main._action_menu_wait_button.pressed.emit()
		_check(human_hero.done, "Wait ends the active hero turn")
		human_round2 = await _wait_for_round_human(main, 2, 10.0)
		_check(human_round2 != null, "AI companion and enemy turns resolve into round 2")
		var companion_acted := false
		for line in main.log_lines:
			if line.begins_with("Elfo Arquero"):
				companion_acted = true
		_check(companion_acted, "AI companion takes its own action on its initiative turn")
	# Manual end turn ends only the active hero unit; the companion and enemies keep their own turns.
	if human_round2 != null:
		main._end_turn_button.pressed.emit()
		await process_frame
		_check(human_hero.done, "PASAR UNIDAD ends only the active unit turn")
		_check(not adv.ai_ally_has_actions() or adv.active_unit_id != human_hero.id, "the finished hero does not keep the turn")
		var human_round3 := await _wait_for_round_human(main, 3, 10.0)
		_check(human_round3 != null and human_round3.id == human_hero.id, "manual wait resolves through the other initiative turns into round 3")
		_check(not human_hero.done and human_hero.move_left == human_hero.move_range and not human_hero.attacked, "hero starts round 3 refreshed")
	main._on_main_menu_pressed()
	await process_frame

	# --- Two local players: both heroes are controlled on the same PC ---
	main._menu_adventure_button.pressed.emit()
	await process_frame
	main._lobby_players_toggle_button.pressed.emit()
	await process_frame
	_check(main._lobby_players_toggle_button.text == "JUGADORES LOCALES: 2", "lobby toggles to two local players")
	_check(
		main._lobby_bots_button.text == "BOTS ALIADOS: 0" and main._lobby_enemies_button.text == "ENEMIGOS: 2"
		and main._lobby_subtitle.text.contains("2v2"),
		"2 local players default to 2v2 without bots"
	)
	_check(main._lobby_players_box.get_child_count() == 2, "local 2-player lobby lists player 1 and player 2")
	_check(main._lobby_p2_race_button.text.begins_with("P2") and main._lobby_p2_class_button.text.begins_with("P2"), "second hero selector labels switch to player 2")
	main._lobby_p2_class_button.pressed.emit()
	await process_frame
	_check(main._lobby_p2_class_button.text == "P2 · CLASE: Mago", "second hero class cycles to Mage")
	main._lobby_start_button.pressed.emit()
	await process_frame
	await process_frame
	adv = main.game as AdventureGame
	_check(main.mode == TacticsMain.GameMode.LOCAL_ADVENTURE and adv.heroes().size() == 2, "local 2-player adventure spawns two hero slots")
	_check(adv.living_units(TM.RED).size() == 2, "local 2-player demo is 2v2")
	var hero1: TacticsUnit = null
	var hero2: TacticsUnit = null
	for unit in adv.heroes():
		if unit.owner_id == 1:
			hero1 = unit
		elif unit.owner_id == 2:
			hero2 = unit
	_check(hero1 != null and hero1.label == "Humano Guerrero", "player 1 hero is owned by player 1")
	_check(hero2 != null and hero2.label == "Elfo Mago", "player 2 hero uses the second slot race and class")
	_check(not adv.ai_ally_has_actions(), "local 2-player match has no AI companion")
	_check(main.log_lines.has("Ronda 1 · Por Destreza") and main._info_body.text.contains("Elfo Mago"), "local 2-player HUD lists both local heroes")
	_check(hero2.dexterity == 3 and hero1.dexterity == 2 and hero2.order_total >= 1 and hero1.order_total >= 1, "local heroes roll d20 + Destreza with their race/class attributes")
	var first_human := await _wait_for_human_active(main, -1, 8.0)
	_check(first_human != null and (first_human.id == hero1.id or first_human.id == hero2.id), "highest Destreza roll among local heroes acts first")
	var first_id := first_human.id if first_human != null else hero2.id
	var other_hero: TacticsUnit = hero1 if first_id == hero2.id else hero2
	var started_with := first_human if first_human != null else hero2
	_check(started_with.move_left == started_with.move_range and not started_with.attacked, "active local hero starts with full movement and action")
	# The other local player's hero cannot be commanded out of turn.
	main._on_board_square_clicked(other_hero.square_index())
	await process_frame
	_check(main.selected_unit == null and not main._action_menu.visible, "the other local hero cannot be selected out of initiative order")
	_check(main._info_title.text == "AVISO" and main._info_body.text.contains("No es el turno"), "out-of-turn local hero click explains turn order")
	main._on_board_square_clicked(started_with.square_index())
	_check(main.selected_unit != null and main.selected_unit.id == first_id and main._action_menu.visible, "active local hero is selectable on the same PC and opens the menu")
	main._action_menu_move_button.pressed.emit()
	_check(main._action_focus == "move" and main.reachable_tiles.size() >= 1, "active local hero can choose Move")
	if main.reachable_tiles.size() >= 1:
		var d_first := int(main.reachable_tiles[0])
		var best_first := 99
		for square_variant in main.reachable_tiles:
			var square := int(square_variant)
			var cost := adv.move_cost_to(started_with, square >> 3, square & 7)
			if cost < best_first:
				best_first = cost
				d_first = square
		main._on_board_square_clicked(d_first)
		if main.selected_unit != null and main.selected_unit.id == first_id and main._action_menu.visible:
			main._action_menu_wait_button.pressed.emit()
		_check(started_with.done, "first local hero finishes its own turn")
		var second_human := await _wait_for_human_active(main, -1, 8.0)
		_check(second_human != null and second_human.id == other_hero.id, "next local human unit gets its own initiative turn")
		_check(started_with.done and not second_human.done, "finishing one player's unit does not finish the other player's unit")
		if second_human != null:
			main._on_board_square_clicked(second_human.square_index())
			_check(main.selected_unit != null and main.selected_unit.id == second_human.id and main._action_menu.visible, "second local hero becomes selectable on its own turn")
			main._action_menu_move_button.pressed.emit()
			if main.reachable_tiles.size() >= 1:
				var d_second := int(main.reachable_tiles[0])
				var best_second := 99
				for square_variant in main.reachable_tiles:
					var square := int(square_variant)
					var cost := adv.move_cost_to(second_human, square >> 3, square & 7)
					if cost < best_second:
						best_second = cost
						d_second = square
				main._on_board_square_clicked(d_second)
				if main.selected_unit != null and main.selected_unit.id == second_human.id and main._action_menu.visible:
					main._action_menu_wait_button.pressed.emit()
				_check(second_human.done, "second local hero finishes its own turn")
				var round_two_human := await _wait_for_round_human(main, 2, 12.0)
				_check(round_two_human != null, "AI turns resolve into round 2 for local 2-player")
				var ready_ok := (main.game as AdventureGame).heroes().size() >= 1
				for unit in (main.game as AdventureGame).heroes():
					if unit.done or unit.attacked or unit.move_left != unit.move_range:
						ready_ok = false
				_check(ready_ok, "living local heroes are ready again on round 2 with restored movement points")

	main.queue_free()
	await create_timer(0.25).timeout
	await process_frame
	await process_frame
	_cleanup_settings_files(test_settings_path)


func _test_adventure_movement_points_flow() -> void:
	var scene: PackedScene = load("res://scenes/main.tscn")
	var main: TacticsMain = scene.instantiate()
	var test_settings_path := "user://test_settings_reinos_mp.json"
	_cleanup_settings_files(test_settings_path)
	main.settings_path = test_settings_path
	main._adventure_seed_override = 777
	main._adventure_turn_delay = 0.4
	main._adventure_step_delay = 0.05
	root.add_child(main)
	await process_frame
	await process_frame
	await process_frame
	main._menu_adventure_button.pressed.emit()
	await process_frame
	main._lobby_start_button.pressed.emit()
	main._cancel_adventure_flow()
	await process_frame
	await process_frame
	var adv := main.game as AdventureGame
	_check(main.mode == TacticsMain.GameMode.LOCAL_ADVENTURE and adv != null, "movement points flow starts a local adventure")
	# Deterministic open meadow: only the human hero and one enemy are relevant.
	adv.terrain.fill(TacticsGame.Terrain.GRASS)
	var hero: TacticsUnit = null
	for unit in adv.heroes():
		if unit.owner_id == 1:
			hero = unit
		else:
			unit.hp = 0
	var enemies := adv.living_units(TM.RED)
	for index in enemies.size():
		enemies[index].hp = 0
	var enemy := enemies[0]
	enemy.hp = 24
	enemy.max_hp = 24
	enemy.atk = 9
	enemy.def = 3
	enemy.move_range = 4
	enemy.move_left = 4
	enemy.min_range = 1
	enemy.max_range = 1
	enemy.done = false
	enemy.attacked = false
	enemy.row = 3
	enemy.col = 1
	hero.row = 6
	hero.col = 1
	hero.move_left = 4
	hero.attacked = false
	hero.done = false
	_prepare_local_adventure(main, hero, [hero.id, enemy.id])
	_check(hero.move_left == 4 and not hero.attacked and not hero.done, "hero starts with four movement points and attack available")
	_check(adv.active_unit_id == hero.id, "hero is the active initiative unit")

	# Select hero, choose Move: reachable tiles respect the four movement points.
	main._on_adventure_square_clicked(hero.square_index())
	_check(main.selected_unit != null and main.selected_unit.id == hero.id and main._action_menu.visible, "clicking the active hero opens the action menu")
	_check(main._action_menu_move_button.text == "MOVER (4)" and not main._action_menu_move_button.disabled, "Move button shows four movement points")
	main._action_menu_move_button.pressed.emit()
	_check(main._action_focus == "move", "pressing Move enters movement mode")
	_check(main.reachable_tiles.has(4 * 8 + 1), "two tiles away is reachable with four movement points")
	_check(not main.reachable_tiles.has(0 * 8 + 7), "six tiles away is out of range for four movement points")
	# Move two tiles: from (6,1) to (4,1). Two movement points are spent.
	main._on_adventure_square_clicked(4 * 8 + 1)
	_check(hero.row == 4 and hero.col == 1, "hero moved two tiles")
	_check(hero.move_left == 2, "moving two tiles spends two movement points")
	_check(not hero.done and main.selected_unit != null and main.selected_unit.id == hero.id and main._action_menu.visible, "hero stays active and the menu reopens with remaining movement")
	_check(main._action_menu_move_button.text == "MOVER (2)", "Move button shows the remaining two movement points")
	_check(not main._action_menu_attack_button.disabled, "Attack is enabled because the enemy is adjacent")
	# Attack without spending movement.
	main._action_menu_attack_button.pressed.emit()
	_check(main._action_focus == "attack", "pressing Attack enters attack targeting")
	_check(main.attack_targets_by_square.has(enemy.square_index()), "adjacent enemy is highlighted as attack target")
	main._on_adventure_square_clicked(enemy.square_index())
	_check(enemy.hp == 14 and hero.attacked, "attack deals damage and spends the attack action")
	_check(hero.move_left == 2 and not hero.done, "attacking with movement left does not end the unit turn")
	_check(main.selected_unit != null and main.selected_unit.id == hero.id and main._action_menu.visible, "attacker stays selected with the menu after attacking")
	_check(main._action_menu_attack_button.disabled and main._action_menu_move_button.text == "MOVER (2)", "after attacking, Attack is disabled and the remaining movement is still shown")
	# Spend the remaining two movement points after attacking.
	main._action_menu_move_button.pressed.emit()
	_check(main._action_focus == "move", "pressing Move again enters movement mode with two points left")
	_check(main.reachable_tiles.has(4 * 8 + 3), "two tiles away is reachable with the remaining two movement points")
	_check(not main.reachable_tiles.has(4 * 8 + 4), "three tiles away is not reachable with two movement points")
	main._on_adventure_square_clicked(4 * 8 + 3)
	_check(hero.row == 4 and hero.col == 3 and hero.move_left == 0, "hero spends the last movement points moving after attacking")
	_check(hero.done and main.selected_unit == null and not main._action_menu.visible, "unit finishes automatically when movement is exhausted after attacking")
	var attack_logged := false
	for line in main.log_lines:
		if line.begins_with("Humano Guerrero ataca a ") and line.contains("(-10 PV)"):
			attack_logged = true
	_check(attack_logged, "attack is written to the log")
	main._on_adventure_square_clicked(hero.square_index())
	_check(main.selected_unit == null, "a finished unit cannot be selected again this turn")
	_check(main._adventure_busy, "next initiative unit (enemy AI) gets its own turn once the hero is spent")

	main.queue_free()
	await create_timer(0.25).timeout
	await process_frame
	await process_frame
	_cleanup_settings_files(test_settings_path)


func _test_manual_attack_ui() -> void:
	var scene: PackedScene = load("res://scenes/main.tscn")
	var main: TacticsMain = scene.instantiate()
	var test_settings_path := "user://test_settings_reinos_manual_attack.json"
	_cleanup_settings_files(test_settings_path)
	main.settings_path = test_settings_path
	main._adventure_turn_delay = 0.4
	main._adventure_step_delay = 0.05
	root.add_child(main)
	await process_frame
	await process_frame
	await process_frame
	main._start_local_adventure([
		{"owner_id": 1, "race": AdventureData.Race.HUMANO, "unit_class": CS.ARCHER},
		{"owner_id": AdventureData.AI_OWNER_ID, "race": AdventureData.Race.HUMANO, "unit_class": CS.WARRIOR},
	], 889)
	main._cancel_adventure_flow()
	var adv := main.game as AdventureGame
	adv.terrain.fill(TacticsGame.Terrain.GRASS)
	var hero: TacticsUnit = null
	var ally: TacticsUnit = null
	for unit in adv.heroes():
		if unit.owner_id == 1:
			hero = unit
		else:
			ally = unit
	var reds := adv.living_units(TM.RED)
	for index in reds.size():
		reds[index].hp = 0
	var far_enemy := reds[0]
	far_enemy.hp = 24
	far_enemy.max_hp = 24
	far_enemy.def = 3
	far_enemy.done = false
	far_enemy.attacked = false
	far_enemy.row = 0
	far_enemy.col = 0
	hero.row = 4
	hero.col = 4
	hero.move_left = hero.move_range
	hero.attacked = false
	hero.done = false
	hero.hp = hero.max_hp
	ally.row = 4
	ally.col = 5
	ally.hp = ally.max_hp
	ally.done = false
	ally.attacked = false
	_prepare_local_adventure(main, hero, [hero.id])
	main._on_adventure_square_clicked(hero.square_index())
	_check(main.selected_unit != null and main.selected_unit.id == hero.id and main._action_menu.visible, "archer selection opens the action menu for manual targeting")
	_check(not main._action_menu_attack_button.disabled, "Attack is enabled even when only empty or ally tiles are in range")
	main._action_menu_attack_button.pressed.emit()
	_check(main._action_focus == "attack" and main._status_label.text == "Elige casilla roja", "Attack mode asks for a red tile instead of only an enemy")
	_check(
		main.attack_targets_by_square.has((5 * 8) + 5) and main.board_view.attack_targets.has((5 * 8) + 5),
		"empty diagonal tile is highlighted as an attack target"
	)
	_check(
		main.attack_targets_by_square.has(ally.square_index()) and main.board_view.attack_targets.has(ally.square_index()),
		"ally tile is highlighted as an attack target"
	)
	_check(main.attack_targets_by_square.has((4 * 8) + 7), "empty tile at Chebyshev distance 3 is highlighted")
	_check(not main.attack_targets_by_square.has(hero.square_index()), "own tile is not highlighted as an attack target")
	_check(not main.attack_targets_by_square.has(far_enemy.square_index()), "enemy beyond Chebyshev range 3 is not highlighted")
	main._on_adventure_square_clicked(4 * 8 + 7)
	await process_frame
	_check(hero.attacked and not hero.done, "clicking an empty red tile spends the attack action and keeps remaining movement")
	_check(main.log_lines.has("%s ataca una casilla vacía" % hero.label), "attack on an empty tile is logged")
	_check(far_enemy.hp == 24 and ally.hp == ally.max_hp, "attack on an empty tile damages nobody")
	_check(main.selected_unit != null and main.selected_unit.id == hero.id and main._action_menu.visible, "unit stays selected with menu after empty attack")
	_check(main._action_menu_attack_button.disabled, "Attack is disabled after spending the action on an empty tile")

	hero.attacked = false
	hero.done = false
	hero.move_left = hero.move_range
	ally.hp = ally.max_hp
	main._clear_selection()
	main._on_adventure_square_clicked(hero.square_index())
	_check(not main._action_menu_attack_button.disabled, "Attack is available again after resetting the action for the ally test")
	main._action_menu_attack_button.pressed.emit()
	_check(main.attack_targets_by_square.has(ally.square_index()), "ally tile is targetable on the second attack selection")
	var ally_hp_before := ally.hp
	main._on_adventure_square_clicked(ally.square_index())
	await process_frame
	_check(hero.attacked and ally.hp < ally_hp_before, "clicking an ally tile attacks the ally (friendly fire)")
	_check(
		main.log_lines.has("%s ataca a su aliado %s (-%d PV)" % [hero.label, ally.label, ally_hp_before - ally.hp]),
		"friendly fire damage is logged explicitly"
	)
	main.queue_free()
	await create_timer(0.25).timeout
	await process_frame
	await process_frame
	_cleanup_settings_files(test_settings_path)


func _test_ability_flows() -> void:
	var scene: PackedScene = load("res://scenes/main.tscn")
	var main: TacticsMain = scene.instantiate()
	var test_settings_path := "user://test_settings_reinos_abilities.json"
	_cleanup_settings_files(test_settings_path)
	main.settings_path = test_settings_path
	main._adventure_turn_delay = 0.4
	main._adventure_step_delay = 0.05
	root.add_child(main)
	await process_frame
	await process_frame
	await process_frame

	# --- Guerrero: Habilidades submenu with the self heal ---
	main._start_local_adventure([
		{"owner_id": 1, "race": AdventureData.Race.HUMANO, "unit_class": CS.WARRIOR},
		{"owner_id": AdventureData.AI_OWNER_ID, "race": AdventureData.Race.ELFO, "unit_class": CS.ARCHER},
	], 888)
	var adv := main.game as AdventureGame
	var hero: TacticsUnit = null
	for unit in adv.heroes():
		if unit.owner_id == 1:
			hero = unit
	_check(hero != null and hero.label == "Humano Guerrero", "ability flow starts with the Human Warrior hero")
	_prepare_local_adventure(main, hero, [hero.id])
	main._on_adventure_square_clicked(hero.square_index())
	_check(main._action_menu.visible and main._action_menu_abilities_button.visible and not main._action_menu_abilities_button.disabled, "Guerrero action menu shows Habilidades enabled")
	main._action_menu_abilities_button.pressed.emit()
	await process_frame
	_check(main._ability_menu.visible and main._status_label.text == "Elige habilidad", "Habilidades opens the ability list and updates the HUD")
	_check(main._ability_buttons.has("second_wind") and main._ability_buttons["second_wind"].disabled, "Segundo aliento is listed and disabled at full health")
	_check(main._ability_desc_label.text.contains("6 PV"), "ability list shows the heal description")
	main._ability_menu_back_button.pressed.emit()
	await process_frame
	_check(main._action_menu.visible and not main._ability_menu.visible, "Volver returns from the ability list to the action menu")
	hero.hp = 12
	main._on_adventure_square_clicked(hero.square_index())
	main._action_menu_abilities_button.pressed.emit()
	await process_frame
	_check(not main._ability_buttons["second_wind"].disabled, "Segundo aliento is enabled when the hero is hurt")
	main._ability_buttons["second_wind"].pressed.emit()
	await process_frame
	_check(hero.hp == 18 and hero.attacked and not hero.done, "using Segundo aliento from the menu heals 6 PV and spends the action")
	_check(main.log_lines.has("Humano Guerrero usa Segundo aliento (+6 PV)"), "healing ability is logged")
	_check(main.selected_unit != null and main.selected_unit.id == hero.id and main._action_menu.visible, "hero stays selected with the menu after the self ability")
	_check(main._action_menu_attack_button.disabled and main._action_menu_abilities_button.disabled and not main._action_menu_move_button.disabled, "after the ability only Move and Wait remain")
	main._action_menu_cancel_button.pressed.emit()
	await process_frame
	_check(main.selected_unit == null and not main._action_menu.visible, "Cancelar closes the action menu without spending movement")

	# --- Arquero: Disparo certero targets an enemy and deals +2 ignoring DEF ---
	main._start_local_adventure([
		{"owner_id": 1, "race": AdventureData.Race.HUMANO, "unit_class": CS.ARCHER},
		{"owner_id": AdventureData.AI_OWNER_ID, "race": AdventureData.Race.ELFO, "unit_class": CS.WARRIOR},
	], 889)
	adv = main.game as AdventureGame
	adv.terrain.fill(TacticsGame.Terrain.GRASS)
	var archer: TacticsUnit = null
	for unit in adv.heroes():
		if unit.owner_id == 1:
			archer = unit
		else:
			unit.hp = 0
	var enemies := adv.living_units(TM.RED)
	for index in enemies.size():
		enemies[index].hp = 0
	var target := enemies[0]
	target.hp = 24
	target.max_hp = 24
	target.def = 3
	target.atk = 9
	target.min_range = 1
	target.max_range = 1
	target.move_range = 4
	target.move_left = 4
	target.row = 4
	target.col = 3
	target.done = false
	target.attacked = false
	archer.row = 4
	archer.col = 1
	archer.move_left = 4
	archer.attacked = false
	archer.done = false
	_prepare_local_adventure(main, archer, [archer.id])
	main._on_adventure_square_clicked(archer.square_index())
	_check(main.selected_unit != null and main.selected_unit.id == archer.id and main._action_menu.visible, "Archer selection opens the action menu")
	_check(not main._action_menu_attack_button.disabled, "basic Attack is enabled with an enemy at range 2")
	main._action_menu_abilities_button.pressed.emit()
	await process_frame
	_check(main._ability_buttons.has("precise_shot") and not main._ability_buttons["precise_shot"].disabled, "Disparo certero is listed and enabled for the Archer")
	main._ability_buttons["precise_shot"].pressed.emit()
	await process_frame
	_check(main._action_focus == "ability" and main._selected_ability == "precise_shot" and main._status_label.text == "Elige enemigo rojo", "targeted ability enters enemy targeting")
	_check(not main._action_menu.visible and not main._ability_menu.visible and main.board_view.attack_targets.has(target.square_index()), "ability targeting highlights the enemy")
	main._on_adventure_square_clicked(target.square_index())
	await process_frame
	var expected_damage := archer.atk + 2
	_check(target.hp == 24 - expected_damage and archer.attacked and not archer.done, "Disparo certero deals +2 damage ignoring DEF and keeps remaining movement")
	_check(main.selected_unit != null and main.selected_unit.id == archer.id and main._action_menu.visible, "archer stays selected with the menu after the ability")
	_check(main._action_menu_attack_button.disabled and main._action_menu_abilities_button.disabled and not main._action_menu_move_button.disabled, "after the ability the archer can only move or wait")
	var shot_logged := false
	for line in main.log_lines:
		if line.contains("usa Disparo certero sobre") and line.contains("(-%d PV)" % expected_damage):
			shot_logged = true
	_check(shot_logged, "ability attack is logged with damage")
	var target_hp_after := target.hp
	main._action_menu_attack_button.pressed.emit()
	_check(target.hp == target_hp_after, "a spent action cannot attack again from the menu")

	main.queue_free()
	await create_timer(0.25).timeout
	await process_frame
	await process_frame
	_cleanup_settings_files(test_settings_path)


func _send_action(action_name: String) -> void:
	var event := InputEventAction.new()
	event.action = action_name
	event.pressed = true
	Input.parse_input_event(event)
	await process_frame
	var release := InputEventAction.new()
	release.action = action_name
	release.pressed = false
	Input.parse_input_event(release)
	await process_frame


func _click_board_view(main: TacticsMain, row: int, col: int) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	event.position = main.board_view.square_center(row * 8 + col)
	main.board_view._gui_input(event)
	await process_frame


func _wait_until_main(main: TacticsMain, condition: Callable, timeout: float) -> bool:
	var waited := 0.0
	while waited < timeout:
		if condition.call():
			return true
		await create_timer(0.05).timeout
		waited += 0.05
	return condition.call()


func _unit_label_for_log(unit: TacticsUnit) -> String:
	if unit == null:
		return ""
	if unit.label != "":
		return unit.label
	return "%s %s" % [TacticsGame.class_name_for(unit.unit_class), TacticsGame.team_name(unit.team)]


func _wait_pvp_auto(main: TacticsMain) -> void:
	if main._auto_end_pending:
		await create_timer(TacticsMain.AUTO_END_DELAY + 0.15).timeout
		await process_frame


func _wait_for_human_active(main: TacticsMain, owner_id: int = -1, timeout: float = 10.0) -> TacticsUnit:
	var waited := 0.0
	while waited < timeout:
		var adv := main.game as AdventureGame
		if main.screen == TacticsMain.Screen.GAME and adv != null and adv.winner == -1 \
				and not main._adventure_busy and not main._adventure_enemy_running:
			var active := adv.active_unit()
			if active != null and active.is_alive() and not active.done and active.owner_id > 0 \
					and (owner_id < 0 or active.owner_id == owner_id):
				return active
		if adv != null and adv.winner != -1:
			return null
		await create_timer(0.03).timeout
		waited += 0.03
	return null


func _wait_for_active_unit(main: TacticsMain, unit_id: int, timeout: float = 10.0) -> TacticsUnit:
	var waited := 0.0
	while waited < timeout:
		var adv := main.game as AdventureGame
		if main.screen == TacticsMain.Screen.GAME and adv != null and adv.winner == -1 \
				and not main._adventure_busy and not main._adventure_enemy_running \
				and adv.active_unit_id == unit_id:
			var active := adv.active_unit()
			if active != null and active.is_alive():
				return active
		if adv != null and adv.winner != -1:
			return null
		await create_timer(0.03).timeout
		waited += 0.03
	return null


func _wait_for_round_human(main: TacticsMain, target_round: int, timeout: float = 12.0) -> TacticsUnit:
	var waited := 0.0
	while waited < timeout:
		var adv := main.game as AdventureGame
		if main.screen == TacticsMain.Screen.GAME and adv != null and adv.winner == -1 \
				and adv.round_number() >= target_round and not main._adventure_busy \
				and not main._adventure_enemy_running:
			var active := adv.active_unit()
			if active != null and active.is_alive() and not active.done and active.owner_id > 0:
				return active
		if adv != null and adv.winner != -1:
			return null
		await create_timer(0.03).timeout
		waited += 0.03
	return null


func _set_adventure_active(adv: AdventureGame, unit: TacticsUnit, order: Array = []) -> void:
	adv.turn_order.clear()
	if order.is_empty():
		adv.turn_order.append(unit.id)
	else:
		for entry in order:
			adv.turn_order.append(int(entry))
	adv.turn_index = maxi(0, adv.turn_order.find(unit.id))
	adv.active_unit_id = unit.id
	adv.active_team = unit.team


func _prepare_local_adventure(main: TacticsMain, unit: TacticsUnit, order: Array = []) -> void:
	var adv := main.game as AdventureGame
	main._cancel_adventure_flow()
	_set_adventure_active(adv, unit, order)
	main._adventure_busy = false
	main._adventure_enemy_running = false
	main._adventure_ally_running = false
	main._clear_selection()
	main._sync_board()
	main._update_ui()


func _cleanup_settings_files(path: String) -> void:
	for suffix in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))


func _action_has_physical_key(action: StringName, keycode: int) -> bool:
	for event in InputMap.action_get_events(action):
		if event is InputEventKey and (event as InputEventKey).physical_keycode == keycode:
			return true
	return false


func _test_settings_store() -> void:
	var path := "user://test_settings_store_reinos.json"
	_cleanup_settings_files(path)
	var defaults := SettingsStore.defaults()
	_check(int(defaults["version"]) == 1, "settings defaults are versioned")
	_check(is_equal_approx(float(defaults["audio"]["master"]), 85.0), "default master volume is 85")
	_check(int(defaults["controls"]["flip"]) == KEY_F and int(defaults["controls"]["end_turn"]) == KEY_E, "default keybindings match project")
	_check(SettingsStore.save_settings(defaults, path) == OK, "settings save succeeds")
	_check(FileAccess.file_exists(path), "settings file exists after save")
	var first_load := SettingsStore.load_settings(path)
	_check(is_equal_approx(float(first_load["audio"]["master"]), 85.0) and bool(first_load["video"]["vsync"]), "settings load round-trips defaults")
	var changed := SettingsStore.defaults()
	changed["audio"]["master"] = 40.0
	changed["accessibility"]["shake"] = 25.0
	changed["controls"]["flip"] = KEY_R
	_check(SettingsStore.save_settings(changed, path) == OK, "second settings save succeeds")
	var loaded := SettingsStore.load_settings(path)
	_check(is_equal_approx(float(loaded["audio"]["master"]), 40.0) and is_equal_approx(float(loaded["accessibility"]["shake"]), 25.0), "settings load returns updated values")
	_check(int(loaded["controls"]["flip"]) == KEY_R, "settings load returns rebound key")
	var broken := FileAccess.open(path, FileAccess.WRITE)
	broken.store_string("{not valid json")
	broken.close()
	var backup_load := SettingsStore.load_settings(path)
	_check(is_equal_approx(float(backup_load["audio"]["master"]), 85.0), "corrupt settings fall back to backup")
	var clamped := SettingsStore.normalize({
		"version": 1,
		"audio": {"master": 300.0, "music": -10.0, "sfx": 50.0, "muted": 1},
		"controls": {"flip": 0},
	})
	_check(is_equal_approx(float(clamped["audio"]["master"]), 100.0) and is_equal_approx(float(clamped["audio"]["music"]), 0.0), "normalize clamps slider ranges")
	_check(bool(clamped["audio"]["muted"]) and int(clamped["controls"]["flip"]) == KEY_F, "normalize fills missing or invalid settings")
	_cleanup_settings_files(path)


func _test_gothic_identity() -> void:
	var texture_names: Array[String] = [
		"panel", "panel_inset", "button_normal", "button_hover", "button_pressed",
		"button_disabled", "button_focus", "button_primary_normal", "button_primary_hover",
		"button_primary_pressed", "button_primary_disabled", "ribbon", "slider_track",
		"slider_fill", "grabber", "grabber_hl", "divider",
	]
	var missing: Array[String] = []
	for texture_name in texture_names:
		if not ResourceLoader.exists("res://assets/ui/%s.png" % texture_name):
			missing.append(texture_name)
	_check(missing.is_empty(), "all gothic UI textures exist")
	for font_file in [
		"PirataOne-Regular.ttf", "GrenzeGotisch.ttf", "CrimsonText-Regular.ttf",
		"CrimsonText-SemiBold.ttf", "OFL-PirataOne.txt", "OFL-GrenzeGotisch.txt", "OFL-CrimsonText.txt",
	]:
		_check(FileAccess.file_exists("res://assets/fonts/" + font_file), "font asset exists: " + font_file)
	_check(GameStyle.title_font() is SystemFont, "title font is the system default font")
	_check(GameStyle.heading_font() is SystemFont, "heading font is the system default font")
	_check(GameStyle.body_font() is SystemFont, "body font is the system default font")
	_check(
		not GameStyle.title_font().get_font_name().contains("Pirata")
		and not GameStyle.heading_font().get_font_name().contains("Grenze")
		and not GameStyle.body_font().get_font_name().contains("Crimson"),
		"UI fonts no longer use the old gothic typefaces"
	)
	var panel := GameStyle.panel_style()
	_check(panel is StyleBoxTexture and panel.texture != null, "panel style uses generated gothic texture")
	_check(GameStyle.inset_style() is StyleBoxTexture, "inset style uses generated texture")
	_check(GameStyle.ribbon_style() is StyleBoxTexture, "ribbon style uses generated texture")
	var primary_button := GameStyle.make_button("X", true)
	var primary_normal := primary_button.get_theme_stylebox("normal") as StyleBoxTexture
	_check(
		primary_normal != null and primary_normal.texture.resource_path.ends_with("button_primary_normal.png"),
		"primary button uses crimson gothic skin"
	)
	var secondary_button := GameStyle.make_button("X", false)
	_check(secondary_button.get_theme_stylebox("hover") is StyleBoxTexture, "secondary button uses gothic skin")
	var toggle := GameStyle.make_toggle_button("X")
	_check(toggle.get_theme_stylebox("pressed") is StyleBoxTexture, "toggle pressed state uses gothic skin")
	var divider := GameStyle.make_divider()
	_check(divider is TextureRect, "divider is a texture ornament")
	primary_button.free()
	secondary_button.free()
	toggle.free()
	divider.free()
	_check(GameStyle.ACCENT.r > GameStyle.ACCENT.g and GameStyle.ACCENT.g > GameStyle.ACCENT.b, "accent is antique gold")
	_check(GameStyle.ACCENT_GOLD.r > GameStyle.ACCENT_GOLD.b, "heading accent is warm gold, not cyan")
	_check(
		GameStyle.BG.get_luminance() < 0.08 and GameStyle.TEXT.get_luminance() > 0.65,
		"dark gothic contrast between background and bone text"
	)
	_check(
		GameStyle.TEAM_BLUE.b > GameStyle.TEAM_BLUE.r and GameStyle.TEAM_RED.r > GameStyle.TEAM_RED.b,
		"heraldic blue and crimson team colors"
	)
	_check(TacticsBoardView.BACKDROP.get_luminance() < 0.05, "board backdrop is near-black")
	_check(
		TacticsBoardView.WATER_LIGHT.get_luminance() < 0.30 and TacticsBoardView.WATER_LIGHT.b > TacticsBoardView.WATER_LIGHT.r,
		"moat water is dark blue-green"
	)
	_check(TacticsBoardView.GRASS_LIGHT.get_luminance() < 0.42, "churchyard grass is dark")
	_check(TacticsBoardView.REACHABLE_EDGE.b > TacticsBoardView.REACHABLE_EDGE.r, "movement highlight is heraldic blue")
	_check(TacticsBoardView.ATTACK_EDGE.r > TacticsBoardView.ATTACK_EDGE.g, "attack highlight is crimson")
	_check(TacticsBoardView.SELECTED_EDGE.r > TacticsBoardView.SELECTED_EDGE.b, "selection highlight is gold")
	_check(
		TacticsBoardView.TEAM_COLORS[0] == GameStyle.TEAM_BLUE and TacticsBoardView.TEAM_COLORS[1] == GameStyle.TEAM_RED,
		"board team colors match game palette"
	)
	for team_index in 2:
		for class_value in AdventureData.CLASS_ORDER:
			var unit_texture := UnitArt.get_texture(team_index, class_value)
			_check(
				unit_texture != null and unit_texture.get_width() == 24 and unit_texture.get_height() == 24,
				"sprite exists for team %d class %d" % [team_index, class_value]
			)
	var icon := FileAccess.get_file_as_string("res://icon.svg")
	_check(icon.contains("#c9a24a") and not icon.contains("#63c6dc"), "app icon uses the old-gold gothic palette")


func _test_update_metadata() -> void:
	_check(UpdateService.current_version() == "0.7.2", "project version is 0.7.2 for the updater")
	var presets := FileAccess.get_file_as_string("res://export_presets.cfg")
	_check(
		presets.contains("version/name=\"0.7.2\"") and presets.contains("version/code=15"),
		"Android export version matches project version 0.7.2 (code 15)"
	)
	_check(
		presets.contains("android.permission.REQUEST_INSTALL_PACKAGES"),
		"Android export requests install package permission for APK updates"
	)


func _test_scene_flow() -> void:
	var scene: PackedScene = load("res://scenes/main.tscn")
	_check(scene != null, "main scene loads")
	if scene == null:
		return
	var test_settings_path := "user://test_settings_reinos_scene.json"
	_cleanup_settings_files(test_settings_path)
	var main: TacticsMain = scene.instantiate()
	main.settings_path = test_settings_path
	root.add_child(main)
	await process_frame
	await process_frame
	await process_frame

	_check(main.screen == TacticsMain.Screen.MENU, "scene starts in menu")
	_check(main._menu_layer.visible and not main._pause_layer.visible and not main._result_layer.visible, "menu overlay visible and others hidden")
	_check(main._menu_backdrop != null and main._menu_backdrop is MenuBackdrop and main._menu_backdrop.visible, "menu uses a dedicated gothic backdrop")
	_check(not main.board_view.visible, "gameplay board is hidden on the main menu")
	_check(main._hud_panels.size() == 5, "HUD has five gameplay panels")
	var menu_hud_hidden := true
	for panel in main._hud_panels:
		if panel.visible:
			menu_hud_hidden = false
	_check(menu_hud_hidden, "all gameplay HUD panels are hidden on the main menu")
	_check(not main._turn_banner.visible and not main._action_menu.visible and not main._ability_menu.visible, "turn banner and action menus are hidden on the main menu")
	_check(main._menu_hint_label.text.contains("Esc en el menú") and not main._menu_hint_label.text.contains("mover y atacar"), "main menu hint only mentions menu controls")
	_check(main._pause_layer != null and main._result_layer != null, "pause and result overlays exist")
	_check(main._turn_banner.get_node_or_null("Ribbon") != null, "turn banner sits on a gothic ribbon")
	_check(main._turn_banner.get_theme_font("font") is SystemFont, "turn banner uses the system default font")
	_check(main._status_label.get_theme_font("font") is SystemFont, "HUD headings use the system default font")
	_check(main._log_label.get_theme_font("font") is SystemFont, "HUD body text uses the system default font")
	_check(main.board_view.game == main.game and main.board_view.game.units.size() == 6, "board view bound to six-unit game")
	_check(AudioServer.get_bus_index(&"Music") != -1 and AudioServer.get_bus_index(&"SFX") != -1, "Music and SFX buses exist")
	_check(main._music_player != null and main._music_player.playing, "theme music starts playing")
	_check(main._music_player.bus == &"Music" and main._hit_player.bus == &"SFX", "audio players routed to buses")
	var music_wav := main._music_player.stream as AudioStreamWAV
	_check(music_wav != null and music_wav.loop_mode == AudioStreamWAV.LOOP_FORWARD and music_wav.loop_end > 0, "theme music loops")
	_check(main._hint_tertiary.text.contains("silenciar"), "hint shows mute key")
	await _send_action("mute")
	_check(main._audio_muted and AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Music")) and AudioServer.is_bus_mute(AudioServer.get_bus_index(&"SFX")), "M action mutes both buses")
	await _send_action("mute")
	_check(not main._audio_muted and not AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Music")), "M action unmutes buses")

	# Settings overlay: audio, video, accessibility and rebinding.
	_check(main._settings_layer != null and not main._settings_layer.visible, "settings overlay exists and starts hidden")
	_check(main._menu_settings_button != null and main._pause_settings_button != null, "menu and pause have settings buttons")
	_check(main._menu_update_button != null and main._menu_update_button.text == "ACTUALIZAR", "main menu has the ACTUALIZAR button")
	_check(main._update_layer != null and not main._update_layer.visible and main._update_progress_bar != null, "update overlay exists and starts hidden")
	_check(
		main._menu_version_label != null and main._menu_version_label.text.contains(UpdateService.current_version()),
		"main menu shows the installed version"
	)
	_check(
		main._menu_update_notice_label != null and not main._menu_update_notice_label.visible,
		"update available notice starts hidden without a background update"
	)
	main._menu_settings_button.pressed.emit()
	await process_frame
	await process_frame
	_check(main._settings_layer.visible and main._settings_tab_buttons.size() == 4 and main._settings_tab_panels.size() == 4, "settings opens from menu with four tabs")
	_check(main.get_viewport().gui_get_focus_owner() == main._settings_tab_buttons[0], "settings focuses first tab on open")
	var master_slider: HSlider = main._settings_sliders["master"]
	master_slider.value = 50.0
	_check(is_equal_approx(float(main._settings["audio"]["master"]), 50.0), "master slider updates settings")
	var master_index := AudioServer.get_bus_index(&"Master")
	_check(absf(db_to_linear(AudioServer.get_bus_volume_db(master_index)) - 0.25) < 0.01, "master slider maps squared gain")
	_check((main._settings_value_labels["master"] as Label).text == "50%", "slider value label updates")
	main._settings_sliders["music"].value = 0.0
	_check(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Music")), "music slider at zero mutes music bus")
	main._settings_sliders["music"].value = 55.0
	_check(not AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Music")), "music slider above zero unmutes music")
	var muted_button: Button = main._settings_toggles["muted"]
	muted_button.button_pressed = true
	muted_button.pressed.emit()
	_check(main._audio_muted and AudioServer.is_bus_mute(AudioServer.get_bus_index(&"SFX")), "mute toggle mutes audio")
	_check((main._settings_toggles["muted"] as Button).text == "SÍ", "mute toggle shows active state")
	muted_button.button_pressed = false
	muted_button.pressed.emit()
	_check(not main._audio_muted and not AudioServer.is_bus_mute(AudioServer.get_bus_index(&"SFX")), "mute toggle unmutes audio")
	main._settings_tab_buttons[2].pressed.emit()
	_check(main._settings_tab == 2 and main._settings_tab_panels[2].visible and not main._settings_tab_panels[0].visible, "game tab switches panel")
	main._settings_sliders["shake"].value = 0.0
	_check(is_zero_approx(main.board_view.shake_strength), "shake slider reaches board view")
	var flash_button: Button = main._settings_toggles["reduce_flash"]
	flash_button.button_pressed = true
	flash_button.pressed.emit()
	_check(main.board_view.reduce_flash and bool(main._settings["accessibility"]["reduce_flash"]), "reduce flash reaches board view")
	main._settings_tab_buttons[1].pressed.emit()
	var fullscreen_button: Button = main._settings_toggles["fullscreen"]
	fullscreen_button.button_pressed = true
	fullscreen_button.pressed.emit()
	_check(bool(main._settings["video"]["fullscreen"]), "fullscreen toggle updates setting")
	var vsync_button: Button = main._settings_toggles["vsync"]
	vsync_button.button_pressed = false
	vsync_button.pressed.emit()
	_check(not bool(main._settings["video"]["vsync"]), "vsync toggle updates setting")
	main._settings_tab_buttons[3].pressed.emit()
	_check(main._settings_tab == 3 and main._settings_key_buttons.size() == 5, "controls tab shows five rebindable actions")
	main._on_rebind_button_pressed(&"flip")
	var rebind_key := InputEventKey.new()
	rebind_key.pressed = true
	rebind_key.keycode = KEY_R
	rebind_key.physical_keycode = KEY_R
	main._input(rebind_key)
	_check(main._settings_key(&"flip") == KEY_R and _action_has_physical_key(&"flip", KEY_R), "rebinding flip to R updates settings and InputMap")
	_check(not _action_has_physical_key(&"flip", KEY_F), "old flip binding is replaced")
	main._assign_rebind(&"end_turn", KEY_R)
	_check(main._settings_key(&"end_turn") == KEY_R and main._settings_key(&"flip") == KEY_E, "conflicting rebind swaps keys")
	_check(_action_has_physical_key(&"end_turn", KEY_R) and _action_has_physical_key(&"flip", KEY_E), "swapped keys reach InputMap")
	_check(not main._assign_rebind(&"flip", KEY_ESCAPE) and main._rebind_status_label.text.contains("reservada"), "escape is reserved with feedback")
	_check(main._hint_tertiary.text.contains("E") and main._hint_tertiary.text.contains("girar"), "HUD hint reflects rebound keys")
	main._save_settings()
	_check(FileAccess.file_exists(test_settings_path), "settings file written")
	var stored := SettingsStore.load_settings(test_settings_path)
	_check(is_equal_approx(float(stored["audio"]["master"]), 50.0) and int(stored["controls"]["end_turn"]) == KEY_R, "saved settings persist changes")
	main._on_settings_reset_pressed()
	_check(is_equal_approx(float(main._settings["audio"]["master"]), 85.0) and main._settings_key(&"flip") == KEY_F and main._settings_key(&"end_turn") == KEY_E, "reset restores audio and key defaults")
	_check(is_equal_approx(main.board_view.shake_strength, 1.0) and not main.board_view.reduce_flash, "reset restores accessibility defaults")
	_check(_action_has_physical_key(&"flip", KEY_F) and _action_has_physical_key(&"end_turn", KEY_E), "reset restores InputMap defaults")
	_check(not bool(main._settings["video"]["fullscreen"]) and bool(main._settings["video"]["vsync"]), "reset restores video defaults")
	await _send_action("back")
	await process_frame
	await process_frame
	_check(not main._settings_layer.visible and main.screen == TacticsMain.Screen.MENU, "Escape closes settings back to menu")
	_check(main.get_viewport().gui_get_focus_owner() == main._menu_settings_button, "focus returns to menu settings button")

	const PICK_OFFSETS: Array[Vector2] = [
		Vector2.ZERO,
		Vector2(-20.0, -8.0),
		Vector2(20.0, 8.0),
		Vector2(-20.0, 8.0),
		Vector2(20.0, -8.0),
		Vector2(0.0, 16.0),
		Vector2(0.0, -16.0),
	]
	for test_flipped in [false, true]:
		main.board_view.flipped = test_flipped
		for square in 64:
			var center: Vector2 = main.board_view.square_center(square)
			var all_inside := true
			for offset in PICK_OFFSETS:
				if main.board_view.square_at(center + offset) != square:
					all_inside = false
					break
			_check(all_inside, "isometric picking stays in square %d (flipped=%s)" % [square, str(test_flipped)])
	main.board_view.flipped = false
	_check(main.board_view.square_at(Vector2(10.0, 10.0)) == -1, "point outside board returns -1")
	_check(main.board_view.square_at(main.board_view.square_center(27) + Vector2(20.0, 8.0)) == 27, "offset inside tile 27 stays on tile 27")
	var hover_event := InputEventMouseMotion.new()
	hover_event.position = main.board_view.square_center(27) + Vector2(20.0, 8.0)
	main.board_view._gui_input(hover_event)
	_check(main.board_view.hover_square == 27, "hovering lower-right area highlights the same tile")
	main.board_view.hover_square = -1

	main._menu_play_button.pressed.emit()
	await process_frame
	_check(main.screen == TacticsMain.Screen.GAME and not main._menu_layer.visible, "play button starts PVP match")
	_check(main.board_view.visible and main._turn_banner.visible, "starting a match shows the board and turn banner")
	var match_hud_visible := true
	for panel in main._hud_panels:
		if not panel.visible:
			match_hud_visible = false
	_check(match_hud_visible, "starting a match shows all gameplay HUD panels")
	_check(main.game.active_team == TM.BLUE and main.game.turn_number == 1, "new match starts on round 1")
	_check(main.game.active_unit() != null and main.game.active_unit().id == 1, "first rolled PvP unit starts active")
	_check(main._turn_banner.text == "TURNO DEL ALBA", "turn banner announces the blue realm")
	_check(main._status_label.text == "Turno de Guerrero Azul" and main._mode_label.text.contains("RONDA 1"), "HUD shows the active individual unit")
	_check(main._end_turn_button.disabled == false and main.log_lines.has("Ronda 1 · Por Destreza"), "end turn enabled and round log recorded")
	_check(main.log_lines.size() == 2 and main._info_title.text == "CLASES" and main._info_body.text.contains("ARQUERO"), "initial log lists order and info shows both classes")
	_check(main._dice_overlay != null and main._dice_overlay.has_signal("finished"), "dice overlay exists for the roll presentation")

	# Selecting the active unit through the real isometric click path.
	var blue_warrior := _find_unit(main.game, TM.BLUE, CS.WARRIOR, 0)
	await _click_board_view(main, blue_warrior.row, blue_warrior.col)
	_check(main.selected_unit == blue_warrior and main.phase == TacticsMain.Phase.MOVING, "clicking active blue warrior selects it")
	_check(main.reachable_tiles.size() > 0 and main.board_view.reachable_tiles.size() == main.reachable_tiles.size(), "selection shows movement range")
	_check(main.board_view.selected_square == blue_warrior.square_index(), "board highlights selected square")
	_check(main._status_label.text == "Mueve o ataca", "status switches to move or attack")
	_check(main._info_title.text == "SELECCIÓN" and main._info_body.text.contains("Guerrero"), "info panel shows selected warrior")

	# Clicking water cancels the selection without moving.
	await _click_board_view(main, 4, 2)
	_check(main.selected_unit == null and main.phase == TacticsMain.Phase.NONE, "clicking an unreachable water tile deselects")
	_check(blue_warrior.row == 6 and blue_warrior.col == 2 and not blue_warrior.done, "deselecting does not move or spend the unit")

	# Move a warrior: no target in range, so it waits automatically and the next unit advances.
	await _click_board_view(main, 6, 2)
	_check(main.selected_unit == blue_warrior, "blue warrior selected again")
	await _click_board_view(main, 5, 2)
	_check(blue_warrior.row == 5 and blue_warrior.col == 2, "clicking blue reachable tile moves warrior")
	_check(not main.board_view._move_anims.is_empty(), "movement starts a visual move animation")
	_check(blue_warrior.done and main.phase == TacticsMain.Phase.NONE and main.selected_unit == null, "unit waits automatically when no target is in range")
	_check(main.log_lines.has("Guerrero Azul se mueve"), "movement is written to log")
	_check(main.board_view.selected_square == -1 and main.reachable_tiles.is_empty(), "highlights cleared after action")
	await _wait_pvp_auto(main)
	_check(main.game.active_unit() != null and main.game.active_unit().id == 2 and main.game.turn_number == 1, "auto-end advances to the next individual unit")

	# Finish the next blue warrior and archer to reach the red warrior's own turn.
	main._end_turn_button.pressed.emit()
	await process_frame
	_check(main.game.active_unit() != null and main.game.active_unit().id == 3, "second blue unit hands over to the blue archer")
	main._end_turn_button.pressed.emit()
	await process_frame
	_check(main.game.active_unit() != null and main.game.active_unit().id == 4 and main.game.active_team == TM.RED, "red warrior acts on its own interleaved turn")
	_check(main._status_label.text == "Turno de Guerrero Rojo" and main._mode_label.text.contains("RONDA 1"), "HUD shows red warrior turn")
	_check(main._mode_label.text.contains("GUERRERO ROJO"), "HUD names the active red unit")
	_check(main._turn_banner.text == "TURNO DEL OCASO", "turn banner announces the red realm")
	_check(main.log_lines.has("Turno 1 · Guerrero Rojo"), "individual turn recorded in log")
	_check(main._status_label.get_theme_color("font_color") == GameStyle.TEAM_RED, "red turn status uses red team color")
	await _click_board_view(main, 6, 2)
	_check(main.selected_unit == null, "done blue unit cannot be selected during red turn")
	var red_warrior := _find_unit(main.game, TM.RED, CS.WARRIOR, 0)
	await _click_board_view(main, red_warrior.row, red_warrior.col)
	_check(main.selected_unit == red_warrior and main.phase == TacticsMain.Phase.MOVING, "red warrior can be selected on its turn")

	# Escape cancels a selection; Escape again opens pause; Escape closes pause.
	await _send_action("back")
	_check(main.selected_unit == null and main.phase == TacticsMain.Phase.NONE and not main._pause_layer.visible, "Escape cancels selection first")
	await _send_action("back")
	_check(main._pause_layer.visible, "Escape opens pause when nothing is selected")
	main._pause_resume_button.pressed.emit()
	_check(not main._pause_layer.visible, "resume button closes pause")

	# Restart resets everything and flip toggles camera orientation.
	main._flip_button.pressed.emit()
	_check(main.board_view.flipped, "flip button toggles board orientation")
	main._flip_button.pressed.emit()
	_check(not main.board_view.flipped, "flip toggles back")
	main._restart_button.pressed.emit()
	await process_frame
	_check(main.game.turn_number == 1 and main.game.active_team == TM.BLUE and main.game.living_units().size() == 6, "restart resets match state")
	_check(main.log_lines.has("Ronda 1 · Por Destreza") and main.log_lines.size() == 2 and not main.board_view.flipped, "restart resets log and orientation")

	# UI attack without moving: active blue warrior hits adjacent red warrior.
	blue_warrior = _find_unit(main.game, TM.BLUE, CS.WARRIOR, 0)
	red_warrior = _find_unit(main.game, TM.RED, CS.WARRIOR, 0)
	red_warrior.row = 5
	red_warrior.col = 2
	main._sync_board()
	main._update_ui()
	await _click_board_view(main, 6, 2)
	_check(main.selected_unit == blue_warrior and main.attack_targets_by_square.has(red_warrior.square_index()), "adjacent enemy highlighted as attack target")
	_check(main.board_view.attack_targets.has(red_warrior.square_index()), "board view receives attack targets")
	await _click_board_view(main, 5, 2)
	_check(red_warrior.hp == 18 and blue_warrior.done, "attack without moving deals 6 and spends unit")
	_check(main.phase == TacticsMain.Phase.NONE and main.selected_unit == null, "selection clears after attack")
	_check(not main.board_view._popups.is_empty() and main.board_view._trauma > 0.0, "attack starts damage popup, particles and shake feedback")
	_check(main.board_view._popups[0]["text"] == "-6", "damage popup shows the damage dealt")
	_check(main.log_lines.has("Guerrero Azul ataca a Guerrero Rojo (-6 PV)"), "attack is logged with damage")
	await _wait_pvp_auto(main)

	# Move then attack flow: moving next to an enemy enters targeting phase.
	main._restart_button.pressed.emit()
	await process_frame
	blue_warrior = _find_unit(main.game, TM.BLUE, CS.WARRIOR, 0)
	red_warrior = _find_unit(main.game, TM.RED, CS.WARRIOR, 0)
	red_warrior.row = 4
	red_warrior.col = 1
	main._sync_board()
	main._update_ui()
	await _click_board_view(main, 6, 2)
	_check(not main.attack_targets_by_square.has(red_warrior.square_index()), "enemy at Chebyshev distance 2 is not targetable by a warrior before moving")
	await _click_board_view(main, 5, 2)
	_check(blue_warrior.row == 5 and blue_warrior.col == 2, "warrior moved next to enemy")
	_check(main.phase == TacticsMain.Phase.TARGETING and main.selected_unit == blue_warrior, "unit stays selected for attack after moving")
	_check(main._status_label.text == "Ataca o espera", "status asks to attack or wait")
	_check(main.attack_targets_by_square.has(red_warrior.square_index()), "enemy becomes targetable after moving")
	await _click_board_view(main, 4, 1)
	_check(red_warrior.hp == 18 and blue_warrior.done and main.phase == TacticsMain.Phase.NONE, "clicking red target after moving attacks")
	_check(main.log_lines.has("Guerrero Azul ataca a Guerrero Rojo (-6 PV)"), "move-then-attack logged")
	await _wait_pvp_auto(main)

	# Move then wait with Escape marks the unit done; E ends the next active unit turn.
	main._restart_button.pressed.emit()
	await process_frame
	blue_warrior = _find_unit(main.game, TM.BLUE, CS.WARRIOR, 0)
	red_warrior = _find_unit(main.game, TM.RED, CS.WARRIOR, 0)
	red_warrior.row = 5
	red_warrior.col = 1
	main._sync_board()
	main._update_ui()
	await _click_board_view(main, 6, 2)
	await _click_board_view(main, 5, 2)
	_check(main.phase == TacticsMain.Phase.TARGETING, "targeting phase before wait")
	await _send_action("back")
	_check(main.phase == TacticsMain.Phase.NONE and blue_warrior.done and not main._pause_layer.visible, "Escape waits instead of pausing during targeting")
	_check(main.log_lines.has("Guerrero Azul espera"), "waiting is logged")
	await _wait_pvp_auto(main)
	var before_e := main.game.active_unit_id
	await _send_action("end_turn")
	_check(main.game.active_unit_id != before_e, "E key ends the active unit's turn")

	# Archer attacks from distance 2 through the UI once its turn arrives.
	main._restart_button.pressed.emit()
	await process_frame
	var blue_archer := _find_unit(main.game, TM.BLUE, CS.ARCHER)
	red_warrior = _find_unit(main.game, TM.RED, CS.WARRIOR, 0)
	red_warrior.row = 5
	red_warrior.col = 2
	main._sync_board()
	main._update_ui()
	main.game.finish_unit(_find_unit(main.game, TM.BLUE, CS.WARRIOR, 0))
	main.game.finish_unit(_find_unit(main.game, TM.BLUE, CS.WARRIOR, 1))
	main.game.active_unit_id = blue_archer.id
	main.game.active_team = blue_archer.team
	main._sync_board()
	main._update_ui()
	await _click_board_view(main, 5, 4)
	_check(main.selected_unit == blue_archer and main.attack_targets_by_square.has(red_warrior.square_index()), "archer targets enemy at distance 2")
	await _click_board_view(main, 5, 2)
	_check(red_warrior.hp == 19 and blue_archer.done, "archer attack deals 5 at range 2")
	await _wait_pvp_auto(main)

	# Win condition and result overlay with interleaved individual turns.
	main._restart_button.pressed.emit()
	await process_frame
	var blue_units := main.game.living_units(TM.BLUE)
	var red_units := main.game.living_units(TM.RED)
	for red in red_units:
		red.hp = 1
	red_units[0].row = 5
	red_units[0].col = 2
	red_units[1].row = 5
	red_units[1].col = 5
	red_units[2].row = 5
	red_units[2].col = 6
	blue_units[0].row = 6
	blue_units[0].col = 2
	blue_units[1].row = 6
	blue_units[1].col = 5
	blue_units[2].row = 5
	blue_units[2].col = 4
	main._sync_board()
	main._update_ui()
	await _click_board_view(main, 6, 2)
	await _click_board_view(main, 5, 2)
	_check(not red_units[0].is_alive() and main.game.winner == -1, "first red unit defeated, match continues")
	await _wait_pvp_auto(main)
	await _click_board_view(main, 6, 5)
	await _click_board_view(main, 5, 5)
	_check(not red_units[1].is_alive() and main.game.winner == -1, "second red unit defeated, match continues")
	await _wait_pvp_auto(main)
	await _click_board_view(main, 5, 4)
	_check(main.attack_targets_by_square.has(red_units[2].square_index()), "blue archer can target last red unit at distance 2")
	await _click_board_view(main, 5, 6)
	_check(not red_units[2].is_alive() and main.game.winner == TM.BLUE, "defeating last red unit gives blue the win")
	_check(main._result_layer.visible and main._result_title.text == "¡VICTORIA DE AZUL!", "victory result overlay appears")
	_check(main._result_subtitle.text.contains("Reino del Alba") and main._result_subtitle.text.contains("conquista"), "result subtitle names the winning realm")
	_check(main._status_label.text == "¡Victoria de Azul!", "status announces blue victory")
	_check(main._end_turn_button.disabled, "end turn disabled after victory")
	_check(main.log_lines.has("¡Victoria de Azul!"), "victory recorded in log")
	_check(main.game.winner == TM.BLUE and main.board_view.game == main.game, "board stays bound to finished match")

	main._result_new_button.pressed.emit()
	await process_frame
	_check(main.screen == TacticsMain.Screen.GAME and not main._result_layer.visible, "new match button hides result overlay")
	_check(main.game.winner == -1 and main.game.turn_number == 1 and main.game.living_units().size() == 6, "new match resets six units and round 1")
	_check(main.log_lines.has("Ronda 1 · Por Destreza") and main.log_lines.size() == 2, "new match resets log")

	# Pause menu button opens pause; settings can be opened over pause and resume returns to game.
	main._menu_button.pressed.emit()
	await process_frame
	_check(main._pause_layer.visible, "MENU HUD button opens pause")
	main._pause_settings_button.pressed.emit()
	await process_frame
	_check(main._settings_layer.visible and main._pause_layer.visible, "settings opens on top of pause")
	await _send_action("back")
	await process_frame
	await process_frame
	_check(not main._settings_layer.visible and main._pause_layer.visible, "closing settings returns to pause")
	_check(main.get_viewport().gui_get_focus_owner() == main._pause_settings_button, "focus returns to pause settings button")
	main._pause_resume_button.pressed.emit()
	_check(not main._pause_layer.visible and main.screen == TacticsMain.Screen.GAME, "resume returns to active match")

	# New game key resets and goes back to menu path works.
	await _send_action("new_game")
	_check(main.game.turn_number == 1 and main.game.unit_at(6, 2) != null, "N action restarts match")

	main.queue_free()
	await create_timer(0.25).timeout
	await process_frame
	await process_frame
	_cleanup_settings_files(test_settings_path)

func _test_auto_end_flow() -> void:
	var scene: PackedScene = load("res://scenes/main.tscn")
	var main: TacticsMain = scene.instantiate()
	var test_settings_path := "user://test_settings_reinos_autoend.json"
	_cleanup_settings_files(test_settings_path)
	main.settings_path = test_settings_path
	root.add_child(main)
	await process_frame
	await process_frame
	await process_frame
	main._menu_play_button.pressed.emit()
	await process_frame
	_check(is_equal_approx(TacticsMain.AUTO_END_DELAY, 0.45), "auto end delay is 0.45 seconds")
	_check(main.game.active_team == TM.BLUE and main.game.turn_number == 1, "auto-end test starts on round 1 with blue unit active")

	# Last action is a move with no target: auto-wait, schedule automatic advance to next unit.
	var blue_warrior := _find_unit(main.game, TM.BLUE, CS.WARRIOR, 0)
	main._sync_board()
	main._update_ui()
	await _click_board_view(main, 6, 2)
	await _click_board_view(main, 5, 2)
	_check(blue_warrior.done and main._auto_end_pending, "move with no target schedules automatic turn advance")
	_check(main.game.active_unit_id == blue_warrior.id and main.game.turn_number == 1, "active unit stays briefly during auto-end delay")
	_check(main._status_label.text == "Cambiando de turno...", "HUD announces the automatic turn change")
	_check(main._end_turn_button.disabled and main._menu_button.disabled, "turn actions lock during automatic switch")
	main._on_end_turn_pressed()
	await _click_board_view(main, 6, 5)
	_check(
		main.game.active_unit_id == blue_warrior.id and main.game.turn_number == 1 and main.selected_unit == null,
		"manual end turn and board clicks are ignored during automatic switch"
	)
	await create_timer(TacticsMain.AUTO_END_DELAY + 0.15).timeout
	await process_frame
	_check(not main._auto_end_pending, "automatic switch finishes after its delay")
	_check(main.game.active_unit_id == 2 and main.game.turn_number == 1, "automatic end passes to the next individual unit")
	_check(main.log_lines.has("Turno 1 · Guerrero Azul"), "automatic switch is written to the log")
	_check(not main._end_turn_button.disabled, "turn actions unlock for the next active unit")

	# Last action is an attack: feedback plays, then the next unit advances by itself.
	main._restart_button.pressed.emit()
	await process_frame
	blue_warrior = _find_unit(main.game, TM.BLUE, CS.WARRIOR, 0)
	var red_warrior := _find_unit(main.game, TM.RED, CS.WARRIOR, 0)
	red_warrior.row = 5
	red_warrior.col = 2
	main._sync_board()
	main._update_ui()
	await _click_board_view(main, 6, 2)
	await _click_board_view(main, 5, 2)
	_check(red_warrior.hp == 18 and main._auto_end_pending, "attack schedules automatic turn advance")
	_check(main.game.active_unit_id == blue_warrior.id and main.game.turn_number == 1, "attack keeps the active unit briefly before auto ending")
	await create_timer(TacticsMain.AUTO_END_DELAY + 0.15).timeout
	await process_frame
	_check(main.game.active_unit_id == 2 and main.game.turn_number == 1, "automatic end after an attack passes to the next unit")

	# Finishing every unit wraps to round 2 and resets the rolled order.
	main._restart_button.pressed.emit()
	await process_frame
	for i in 6:
		main.game.end_turn()
	main._sync_board()
	main._update_ui()
	_check(main.game.turn_number == 2 and main.game.active_unit() != null and main.game.active_unit().id == main.game.turn_order[0], "finishing all units wraps to round 2 at the first rolled unit")
	_check(main.game.active_unit().done == false, "new round resets the first unit")
	var blue_ready := true
	for unit in main.game.living_units(TM.BLUE):
		if unit.done:
			blue_ready = false
	_check(blue_ready, "new round resets all units")

	# A blocked active unit auto-advances when others can still act.
	main._restart_button.pressed.emit()
	await process_frame
	main.game.terrain.fill(TacticsGame.Terrain.ROCK)
	for row in range(4, 8):
		for col in range(8):
			main.game.terrain[row * TacticsGame.GRID_SIZE + col] = TacticsGame.Terrain.GRASS
	var walled_active := main.game.active_unit()
	walled_active.row = 0
	walled_active.col = 0
	main._sync_board()
	main._update_ui()
	_check(not main.game.unit_has_action(walled_active), "active unit walled in has no action")
	main._check_auto_end_turn()
	_check(main._auto_end_pending, "blocked active unit schedules automatic advance when others can act")
	await create_timer(TacticsMain.AUTO_END_DELAY + 0.15).timeout
	await process_frame
	_check(main.game.active_unit() != null and main.game.active_unit().id != walled_active.id, "blocked unit is skipped automatically")

	# If nobody can act even after reset, keep the manual button to avoid an endless loop.
	main._restart_button.pressed.emit()
	await process_frame
	main.game.terrain.fill(TacticsGame.Terrain.ROCK)
	var stale_blue_units := main.game.living_units(TM.BLUE)
	var stale_red_units := main.game.living_units(TM.RED)
	for index in stale_blue_units.size():
		stale_blue_units[index].row = 7
		stale_blue_units[index].col = index
	for index in stale_red_units.size():
		stale_red_units[index].row = 0
		stale_red_units[index].col = 7 - index
	main._check_auto_end_turn()
	main._update_ui()
	_check(not main._auto_end_pending, "fully blocked sides do not auto-switch in a loop")
	_check(main._status_label.text == "Pulsa Fin del turno", "stalemate asks for manual end turn")
	var before_manual := main.game.active_unit_id
	main._end_turn_button.pressed.emit()
	await process_frame
	_check(main.game.active_unit_id != before_manual and not main._auto_end_pending, "stalemate manual end turn advances once without chaining")

	main.queue_free()
	await create_timer(0.25).timeout
	await process_frame
	await process_frame
	_cleanup_settings_files(test_settings_path)

func _test_local_skirmish_lobby() -> void:
	var scene: PackedScene = load("res://scenes/main.tscn")
	var main: TacticsMain = scene.instantiate()
	var test_settings_path := "user://test_settings_reinos_skirmish.json"
	_cleanup_settings_files(test_settings_path)
	main.settings_path = test_settings_path
	main._adventure_seed_override = 8080
	main._adventure_turn_delay = 0.02
	main._adventure_step_delay = 0.01
	root.add_child(main)
	await process_frame
	await process_frame
	await process_frame

	# Default solo lobby: 1v1, no bots.
	main._menu_adventure_button.pressed.emit()
	await process_frame
	_check(main._lobby_players_box.get_child_count() == 1, "solo local lobby starts with only the human hero")
	_check(main._lobby_bots_button.visible and main._lobby_bots_button.text == "BOTS ALIADOS: 0", "solo local lobby starts with 0 bot allies")
	_check(main._lobby_enemies_button.visible and main._lobby_enemies_button.text == "ENEMIGOS: 1", "solo local lobby starts with 1 enemy")
	_check(main._lobby_subtitle.text.contains("1v1"), "solo local lobby subtitle shows 1v1")
	_check(not main._lobby_p2_race_button.visible and not main._lobby_p2_class_button.visible, "second hero selectors stay hidden with zero bots")
	main._lobby_bots_button.pressed.emit()
	await process_frame
	_check(main._lobby_bots_button.text == "BOTS ALIADOS: 1" and main._lobby_players_box.get_child_count() == 2, "adding one bot lists bot 1")
	_check(main._lobby_p2_race_button.visible and main._lobby_p2_class_button.visible, "bot 1 selectors become visible")
	_check(
		main._lobby_p2_race_button.text.begins_with("BOT 1 · RAZA") and main._lobby_p2_class_button.text.contains("Arquero"),
		"bot 1 defaults to Elf Archer and uses the second selector row"
	)
	main._lobby_bots_button.pressed.emit()
	await process_frame
	_check(main._lobby_bots_button.text == "BOTS ALIADOS: 2" and main._lobby_players_box.get_child_count() == 3, "two bots add a second bot row")
	main._lobby_bots_button.pressed.emit()
	await process_frame
	_check(main._lobby_bots_button.text == "BOTS ALIADOS: 3" and main._lobby_players_box.get_child_count() == 4, "three bots fill the four-hero party")
	main._lobby_bots_button.pressed.emit()
	await process_frame
	_check(main._lobby_bots_button.text == "BOTS ALIADOS: 0", "bot counter wraps back to zero")

	# Two ally bots and three enemies: 3v3 skirmish.
	main._lobby_bots_button.pressed.emit()
	main._lobby_bots_button.pressed.emit()
	main._lobby_enemies_button.pressed.emit()
	main._lobby_enemies_button.pressed.emit()
	await process_frame
	_check(main._lobby_enemies_button.text == "ENEMIGOS: 3" and main._lobby_subtitle.text.contains("3v3"), "lobby subtitle reflects 3 heroes vs 3 enemies")
	main._lobby_start_button.pressed.emit()
	await process_frame
	await process_frame
	var adv := main.game as AdventureGame
	_check(adv != null and adv.heroes().size() == 3 and adv.living_units(TM.RED).size() == 3, "local skirmish starts with 3 heroes vs 3 enemies")
	var hero_labels: Array[String] = []
	var bot_count := 0
	for unit in adv.heroes():
		hero_labels.append(unit.label)
		if unit.owner_id == AdventureData.AI_OWNER_ID:
			bot_count += 1
	_check(bot_count == 2, "two AI-controlled ally bots are created")
	_check(
		hero_labels.has("Humano Guerrero") and hero_labels.has("Elfo Arquero") and hero_labels.has("Enano Guerrero"),
		"ally bots use bot 1 config plus preset loadouts"
	)
	_check(main.log_lines.has("Bots aliados controlados por la IA: Elfo Arquero, Enano Guerrero."), "log lists all AI-controlled allies")
	var human_active := await _wait_for_human_active(main, 1, 8.0)
	_check(human_active != null and human_active.owner_id == 1, "AI allies and enemies resolve their turns until the human hero acts")
	main._on_main_menu_pressed()
	await process_frame

	# Two local players: default 2v2, plus one bot and one extra enemy, kept on restart.
	main._menu_adventure_button.pressed.emit()
	await process_frame
	main._lobby_players_toggle_button.pressed.emit()
	await process_frame
	_check(main._lobby_subtitle.text.contains("2v2") and main._lobby_players_box.get_child_count() == 2, "two local players default to 2v2")
	_check(main._lobby_bots_button.text == "BOTS ALIADOS: 0" and main._lobby_enemies_button.text == "ENEMIGOS: 2", "two local players start with no bots and two enemies")
	main._lobby_bots_button.pressed.emit()
	main._lobby_enemies_button.pressed.emit()
	await process_frame
	_check(main._lobby_bots_button.text == "BOTS ALIADOS: 1" and main._lobby_enemies_button.text == "ENEMIGOS: 3", "local 2-player lobby adds one bot and a third enemy")
	main._lobby_start_button.pressed.emit()
	await process_frame
	await process_frame
	adv = main.game as AdventureGame
	_check(adv.heroes().size() == 3 and adv.living_units(TM.RED).size() == 3, "two local players plus one bot face three enemies")
	var human_owned := 0
	var ai_owned := 0
	for unit in adv.heroes():
		if unit.owner_id > 0:
			human_owned += 1
		elif unit.owner_id == AdventureData.AI_OWNER_ID:
			ai_owned += 1
	_check(human_owned == 2 and ai_owned == 1, "two human-owned heroes and one AI bot are spawned")
	main._restart_button.pressed.emit()
	await process_frame
	await process_frame
	adv = main.game as AdventureGame
	_check(adv.heroes().size() == 3 and adv.living_units(TM.RED).size() == 3, "restart keeps bots and enemy count")
	main._on_main_menu_pressed()
	await process_frame

	# Reopening the lobby resets solo defaults to 1v1.
	main._menu_adventure_button.pressed.emit()
	await process_frame
	_check(main._lobby_local_players == 1 and main._lobby_local_bots == 0 and main._lobby_local_enemies == 1, "reopening the lobby resets solo defaults to 1v1")
	main._lobby_start_button.pressed.emit()
	await process_frame
	await process_frame
	adv = main.game as AdventureGame
	_check(adv.heroes().size() == 1 and adv.living_units(TM.RED).size() == 1, "starting solo again keeps the 1v1 default")
	main._on_main_menu_pressed()
	await process_frame

	main.queue_free()
	await create_timer(0.25).timeout
	await process_frame
	await process_frame
	_cleanup_settings_files(test_settings_path)


func _test_active_unit_highlight_flow() -> void:
	var scene: PackedScene = load("res://scenes/main.tscn")
	var main: TacticsMain = scene.instantiate()
	var test_settings_path := "user://test_settings_reinos_active_highlight.json"
	_cleanup_settings_files(test_settings_path)
	main.settings_path = test_settings_path
	main._adventure_seed_override = 5151
	main._adventure_turn_delay = 0.02
	main._adventure_step_delay = 0.01
	root.add_child(main)
	await process_frame
	await process_frame
	await process_frame

	main._start_local_adventure([
		{"owner_id": 1, "race": AdventureData.Race.HUMANO, "unit_class": CS.WARRIOR},
		{"owner_id": AdventureData.AI_OWNER_ID, "race": AdventureData.Race.ELFO, "unit_class": CS.ARCHER},
	], 5151, 1)
	await process_frame
	await process_frame
	var adv := main.game as AdventureGame
	_check(adv != null and adv.heroes().size() == 2 and adv.living_units(TM.RED).size() == 1, "highlight test starts with a human hero, an AI ally and an enemy")
	if adv == null:
		main.queue_free()
		return
	var human_hero: TacticsUnit = null
	var ai_ally: TacticsUnit = null
	for unit in adv.heroes():
		if unit.owner_id == 1:
			human_hero = unit
		elif unit.owner_id == AdventureData.AI_OWNER_ID:
			ai_ally = unit
	var enemy := adv.living_units(TM.RED)[0]

	# Active human hero: highlighted without being selected.
	_prepare_local_adventure(main, human_hero)
	_check(
		main.selected_unit == null and main.board_view.active_square == human_hero.square_index(),
		"active human hero tile is highlighted before selection"
	)
	_check(main.board_view.selected_square == -1 and main.board_view.is_processing(), "active highlight starts its pulse without a selection")
	main._on_board_square_clicked(human_hero.square_index())
	await process_frame
	_check(
		main.selected_unit == human_hero and main.board_view.selected_square == human_hero.square_index()
		and main.board_view.active_square == human_hero.square_index(),
		"active highlight stays on the hero when it is selected"
	)

	# Active AI ally and enemy units also get the highlight.
	_prepare_local_adventure(main, ai_ally)
	_check(
		main.selected_unit == null and main.board_view.selected_square == -1
		and main.board_view.active_square == ai_ally.square_index(),
		"active AI ally tile is highlighted on its turn"
	)
	_prepare_local_adventure(main, enemy)
	_check(
		main.selected_unit == null and main.board_view.selected_square == -1
		and main.board_view.active_square == enemy.square_index(),
		"active enemy tile is highlighted on its turn"
	)

	# Victory clears the active highlight and stops the pulse timer.
	adv.winner = TM.BLUE
	main._sync_board()
	main.board_view.clear_effects()
	await process_frame
	await process_frame
	_check(main.board_view.active_square == -1, "victory clears the active unit highlight")
	_check(not main.board_view.is_processing(), "active highlight pulse stops when no unit is active")

	main.queue_free()
	await create_timer(0.25).timeout
	await process_frame
	await process_frame
	_cleanup_settings_files(test_settings_path)
