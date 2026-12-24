extends SceneTree

## Headless checks for Los Cuatro Reinos: PVP rules, movement, combat, turns and UI flow.

const CS := TacticsGame.UnitClass
const TM := TacticsGame.Team
const TR := TacticsGame.Terrain

var _checks := 0
var _failures := 0


func _init() -> void:
	_run_tests()


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		print("FAIL: ", message)


func _run_tests() -> void:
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
	_test_settings_store()
	_test_gothic_identity()
	await _test_scene_flow()
	await _test_auto_end_flow()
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
				_check(unit.move_range == 4 and unit.min_range == 2 and unit.max_range == 2, "archer moves 4 and attacks at range 2")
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
	_check(not game.move_unit(warrior, 2, 2), "move beyond range rejected")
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
	_check(not game.can_attack(blue_archer, red_archer), "archer cannot attack adjacent enemy")
	red_archer.col = 2
	_check(game.can_attack(blue_archer, red_archer), "archer attacks at distance 2")
	red_archer.row = 5
	red_archer.col = 1
	_check(game.can_attack(blue_archer, red_archer), "archer attacks diagonally at Manhattan distance 2")
	red_archer.row = 4
	red_archer.col = 3
	_check(not game.can_attack(blue_archer, red_archer), "archer cannot attack at distance 3")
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
	var blue_warrior := _find_unit(game, TM.BLUE, CS.WARRIOR, 0)
	game.finish_unit(blue_warrior)
	_check(blue_warrior.done, "finish_unit marks unit done")
	_check(not game.all_team_done(TM.BLUE), "team is not fully done with one unit still ready")
	game.finish_unit(_find_unit(game, TM.BLUE, CS.WARRIOR, 1))
	game.finish_unit(_find_unit(game, TM.BLUE, CS.ARCHER))
	_check(game.all_team_done(TM.BLUE), "all_team_done is true when every living unit acted")
	_check(not game.all_team_done(TM.RED), "other team is not marked done")

	_check(game.end_turn(), "end_turn switches to red")
	_check(game.active_team == TM.RED and game.turn_number == 2, "red starts turn 2")
	_check(not _find_unit(game, TM.RED, CS.WARRIOR, 0).done, "red units are ready on their turn")
	_check(blue_warrior.done, "blue veteran stays done during red turn")
	_check(game.end_turn(), "end_turn returns to blue")
	_check(game.active_team == TM.BLUE and game.turn_number == 3, "blue starts turn 3")
	_check(not blue_warrior.done, "blue units are reset at the start of their turn")

	game.winner = TM.BLUE
	_check(not game.end_turn(), "end_turn does nothing after a winner exists")
	_check(game.active_team == TM.BLUE and game.turn_number == 3, "state stays frozen after victory")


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
	var blocker := _find_unit(blocked, TM.RED, CS.WARRIOR, 0)
	blocker.row = 1
	blocker.col = 0
	_check(not blocked.unit_has_action(archer), "boxed-in archer with no target has no action")
	_check(not blocked.team_has_actions(TM.BLUE), "team whose last unit is boxed in has no actions")
	_check(blocked.team_has_actions(TM.RED), "enemy next to the boxed unit still has actions")

	var stalemate := TacticsGame.new()
	stalemate.terrain.fill(TacticsGame.Terrain.ROCK)
	_check(
		not stalemate.team_has_actions(TM.BLUE) and not stalemate.team_has_actions(TM.RED),
		"two fully blocked teams have no actions for either side"
	)

	var stale := TacticsGame.new()
	for unit in stale.living_units(TM.BLUE):
		stale.finish_unit(unit)
	stale.end_turn()
	_check(not stale.team_has_actions(TM.BLUE), "previous team's stale done flags hide its next-turn actions")
	_check(stale.team_has_actions(TM.BLUE, true), "ignoring done flags reveals the previous team's next-turn actions")
	_check(stale.unit_has_action(_find_unit(stale, TM.BLUE, CS.WARRIOR, 0), true), "unit_has_action can look past done flags")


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
	_check(GameStyle.title_font().get_font_name().contains("Pirata"), "title font is Pirata One")
	_check(GameStyle.heading_font().get_font_name().contains("Grenze"), "heading font is Grenze Gotisch")
	_check(GameStyle.body_font().get_font_name().contains("Crimson"), "body font is Crimson Text")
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
	var icon := FileAccess.get_file_as_string("res://icon.svg")
	_check(icon.contains("#c9a24a") and not icon.contains("#63c6dc"), "app icon uses the old-gold gothic palette")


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
	_check(main._pause_layer != null and main._result_layer != null, "pause and result overlays exist")
	_check(main._turn_banner.get_node_or_null("Ribbon") != null, "turn banner sits on a gothic ribbon")
	_check(main._turn_banner.get_theme_font("font").get_font_name().contains("Pirata"), "turn banner uses blackletter display font")
	_check(main._status_label.get_theme_font("font").get_font_name().contains("Grenze"), "HUD headings use gothic heading font")
	_check(main._log_label.get_theme_font("font").get_font_name().contains("Crimson"), "HUD body text uses Crimson Text")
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
	_check(main.game.active_team == TM.BLUE and main.game.turn_number == 1, "new match starts with blue turn 1")
	_check(main._turn_banner.text == "TURNO DEL ALBA", "turn banner announces the blue realm")
	_check(main._status_label.text == "Turno de Azul" and main._mode_label.text.contains("TURNO 1"), "HUD shows blue turn 1")
	_check(main._end_turn_button.disabled == false and main.log_lines.has("Turno 1 · Azul"), "end turn enabled and initial log recorded")
	_check(main.log_lines.size() == 1 and main._info_title.text == "CLASES" and main._info_body.text.contains("ARQUERO"), "initial info shows both classes")

	# Selecting a unit through the real isometric click path.
	var blue_warrior := _find_unit(main.game, TM.BLUE, CS.WARRIOR, 0)
	await _click_board_view(main, blue_warrior.row, blue_warrior.col)
	_check(main.selected_unit == blue_warrior and main.phase == TacticsMain.Phase.MOVING, "clicking blue warrior selects it")
	_check(main.reachable_tiles.size() > 0 and main.board_view.reachable_tiles.size() == main.reachable_tiles.size(), "selection shows movement range")
	_check(main.board_view.selected_square == blue_warrior.square_index(), "board highlights selected square")
	_check(main._status_label.text == "Mueve o ataca", "status switches to move or attack")
	_check(main._info_title.text == "SELECCIÓN" and main._info_body.text.contains("Guerrero"), "info panel shows selected warrior")

	# Clicking water cancels the selection without moving.
	await _click_board_view(main, 4, 2)
	_check(main.selected_unit == null and main.phase == TacticsMain.Phase.NONE, "clicking an unreachable water tile deselects")
	_check(blue_warrior.row == 6 and blue_warrior.col == 2 and not blue_warrior.done, "deselecting does not move or spend the unit")

	# Move a warrior: no target in range, so it waits automatically.
	await _click_board_view(main, 6, 2)
	_check(main.selected_unit == blue_warrior, "blue warrior selected again")
	await _click_board_view(main, 5, 2)
	_check(blue_warrior.row == 5 and blue_warrior.col == 2, "clicking blue reachable tile moves warrior")
	_check(not main.board_view._move_anims.is_empty(), "movement starts a visual move animation")
	_check(blue_warrior.done and main.phase == TacticsMain.Phase.NONE and main.selected_unit == null, "unit waits automatically when no target is in range")
	_check(main.log_lines.has("Guerrero Azul se mueve"), "movement is written to log")
	_check(main.board_view.selected_square == -1 and main.reachable_tiles.is_empty(), "highlights cleared after action")

	# End turn switches to red and increments the turn.
	main._end_turn_button.pressed.emit()
	await process_frame
	_check(main.game.active_team == TM.RED and main.game.turn_number == 2, "end turn switches to red turn 2")
	_check(main._status_label.text == "Turno de Rojo" and main._mode_label.text.contains("TURNO 2"), "HUD shows red turn 2")
	_check(main._mode_label.text.contains("REINO DEL OCASO"), "HUD names the red realm")
	_check(main._turn_banner.text == "TURNO DEL OCASO", "turn banner announces the red realm")
	_check(main.log_lines.has("Turno 2 · Rojo"), "new turn recorded in log")
	_check(main._status_label.get_theme_color("font_color") == GameStyle.TEAM_RED, "red turn status uses red team color")

	# Red units can act on their turn; blue done unit cannot.
	await _click_board_view(main, 6, 2)
	_check(main.selected_unit == null, "done blue unit cannot be selected during red turn")
	var red_warrior := _find_unit(main.game, TM.RED, CS.WARRIOR, 0)
	await _click_board_view(main, red_warrior.row, red_warrior.col)
	_check(main.selected_unit == red_warrior and main.phase == TacticsMain.Phase.MOVING, "red warrior can be selected on red turn")

	# Escape cancels a selection; Escape again opens pause; Escape closes pause.
	await _send_action("back")
	_check(main.selected_unit == null and main.phase == TacticsMain.Phase.NONE and not main._pause_layer.visible, "Escape cancels selection first")
	await _send_action("back")
	_check(main._pause_layer.visible, "Escape opens pause when nothing is selected")
	main._pause_resume_button.pressed.emit()
	_check(not main._pause_layer.visible, "resume button closes pause")

	# Restart resets everything and flip toggles camera orientation.
	var blue_archer := _find_unit(main.game, TM.BLUE, CS.ARCHER)
	main._flip_button.pressed.emit()
	_check(main.board_view.flipped, "flip button toggles board orientation")
	main._flip_button.pressed.emit()
	_check(not main.board_view.flipped, "flip toggles back")
	main._restart_button.pressed.emit()
	await process_frame
	_check(main.game.turn_number == 1 and main.game.active_team == TM.BLUE and main.game.living_units().size() == 6, "restart resets match state")
	_check(main.log_lines == ["Turno 1 · Azul"] and not main.board_view.flipped, "restart resets log and orientation")

	# UI attack without moving: blue warrior hits adjacent red warrior.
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

	# Move then attack flow: moving next to an enemy enters targeting phase.
	main._restart_button.pressed.emit()
	await process_frame
	blue_warrior = _find_unit(main.game, TM.BLUE, CS.WARRIOR, 0)
	red_warrior = _find_unit(main.game, TM.RED, CS.WARRIOR, 0)
	red_warrior.row = 5
	red_warrior.col = 1
	main._sync_board()
	main._update_ui()
	await _click_board_view(main, 6, 2)
	_check(not main.attack_targets_by_square.has(red_warrior.square_index()), "enemy at distance 2 is not targetable before moving")
	await _click_board_view(main, 5, 2)
	_check(blue_warrior.row == 5 and blue_warrior.col == 2, "warrior moved next to enemy")
	_check(main.phase == TacticsMain.Phase.TARGETING and main.selected_unit == blue_warrior, "unit stays selected for attack after moving")
	_check(main._status_label.text == "Ataca o espera", "status asks to attack or wait")
	_check(main.attack_targets_by_square.has(red_warrior.square_index()), "enemy becomes targetable after moving")
	await _click_board_view(main, 5, 1)
	_check(red_warrior.hp == 18 and blue_warrior.done and main.phase == TacticsMain.Phase.NONE, "clicking red target after moving attacks")
	_check(main.log_lines.has("Guerrero Azul ataca a Guerrero Rojo (-6 PV)"), "move-then-attack logged")

	# Move then wait with Escape marks the unit done.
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
	await _send_action("end_turn")
	_check(main.game.active_team == TM.RED and main.game.turn_number == 2, "E key ends turn")

	# Archer attacks from distance 2 through the UI.
	main._restart_button.pressed.emit()
	await process_frame
	blue_archer = _find_unit(main.game, TM.BLUE, CS.ARCHER)
	red_warrior = _find_unit(main.game, TM.RED, CS.WARRIOR, 0)
	red_warrior.row = 5
	red_warrior.col = 2
	main._sync_board()
	main._update_ui()
	await _click_board_view(main, 5, 4)
	_check(main.selected_unit == blue_archer and main.attack_targets_by_square.has(red_warrior.square_index()), "archer targets enemy at distance 2")
	await _click_board_view(main, 5, 2)
	_check(red_warrior.hp == 19 and blue_archer.done, "archer attack deals 5 at range 2")

	# Win condition and result overlay.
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
	await _click_board_view(main, 6, 5)
	await _click_board_view(main, 5, 5)
	_check(not red_units[1].is_alive() and main.game.winner == -1, "second red unit defeated, match continues")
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
	_check(main.game.winner == -1 and main.game.turn_number == 1 and main.game.living_units().size() == 6, "new match resets six units and turn 1")
	_check(main.log_lines == ["Turno 1 · Azul"], "new match resets log")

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
	_check(main.game.active_team == TM.BLUE and main.game.turn_number == 1, "auto-end test starts on blue turn 1")

	# Last action is a move with no target: auto-wait, schedule automatic end of turn.
	var blue_warrior := _find_unit(main.game, TM.BLUE, CS.WARRIOR, 0)
	for unit in main.game.living_units(TM.BLUE):
		if unit != blue_warrior:
			main.game.finish_unit(unit)
	main._sync_board()
	main._update_ui()
	await _click_board_view(main, 6, 2)
	await _click_board_view(main, 5, 2)
	_check(blue_warrior.done and main._auto_end_pending, "last move with no target schedules automatic end of turn")
	_check(main.game.active_team == TM.BLUE and main.game.turn_number == 1, "turn stays blue during the short auto-end delay")
	_check(main._status_label.text == "Cambiando de turno...", "HUD announces the automatic turn change")
	_check(main._end_turn_button.disabled and main._menu_button.disabled, "turn actions lock during automatic switch")
	main._on_end_turn_pressed()
	await _click_board_view(main, 6, 5)
	_check(
		main.game.active_team == TM.BLUE and main.game.turn_number == 1 and main.selected_unit == null,
		"manual end turn and board clicks are ignored during automatic switch"
	)
	await create_timer(TacticsMain.AUTO_END_DELAY + 0.15).timeout
	await process_frame
	_check(not main._auto_end_pending, "automatic switch finishes after its delay")
	_check(main.game.active_team == TM.RED and main.game.turn_number == 2, "automatic end turn passes to red turn 2")
	_check(main._turn_banner.text == "TURNO DEL OCASO", "automatic switch announces the red turn banner")
	_check(main.log_lines.has("Turno 2 · Rojo"), "automatic switch is written to the log")
	_check(not main._end_turn_button.disabled, "turn actions unlock for the new active team")
	var red_ready := true
	for unit in main.game.living_units(TM.RED):
		if unit.done:
			red_ready = false
	_check(red_ready, "new active team starts with fresh units")

	# Red's last move must also auto-end even though blue still carries stale done flags.
	var red_leader := _find_unit(main.game, TM.RED, CS.WARRIOR, 0)
	for unit in main.game.living_units(TM.RED):
		if unit != red_leader:
			main.game.finish_unit(unit)
	main._sync_board()
	main._update_ui()
	await _click_board_view(main, 1, 2)
	await _click_board_view(main, 2, 2)
	_check(red_leader.done and main._auto_end_pending, "red's last move also schedules automatic end of turn")
	_check(main.game.active_team == TM.RED and main.game.turn_number == 2, "red turn stays active during its auto-end delay")
	await create_timer(TacticsMain.AUTO_END_DELAY + 0.15).timeout
	await process_frame
	_check(main.game.active_team == TM.BLUE and main.game.turn_number == 3, "automatic end turn passes back to blue turn 3")
	_check(main._turn_banner.text == "TURNO DEL ALBA", "automatic red end announces the blue turn banner")
	_check(main.log_lines.has("Turno 3 · Azul"), "automatic red end is written to the log")

	# Last action is an attack: feedback plays, then the turn switches by itself.
	main._restart_button.pressed.emit()
	await process_frame
	blue_warrior = _find_unit(main.game, TM.BLUE, CS.WARRIOR, 0)
	var red_warrior := _find_unit(main.game, TM.RED, CS.WARRIOR, 0)
	red_warrior.row = 5
	red_warrior.col = 2
	for unit in main.game.living_units(TM.BLUE):
		if unit != blue_warrior:
			main.game.finish_unit(unit)
	main._sync_board()
	main._update_ui()
	await _click_board_view(main, 6, 2)
	await _click_board_view(main, 5, 2)
	_check(red_warrior.hp == 18 and main._auto_end_pending, "last action as an attack schedules automatic end of turn")
	_check(main.game.active_team == TM.BLUE and main.game.turn_number == 1, "attack keeps the turn briefly before auto ending")
	await create_timer(TacticsMain.AUTO_END_DELAY + 0.15).timeout
	await process_frame
	_check(main.game.active_team == TM.RED and main.game.turn_number == 2, "automatic end after an attack switches to red turn 2")

	# Ending a turn by hand still skips a team that is structurally unable to act.
	main._restart_button.pressed.emit()
	await process_frame
	for cell in [
		Vector2i(0, 2), Vector2i(1, 1), Vector2i(1, 3), Vector2i(2, 2),
		Vector2i(0, 5), Vector2i(1, 4), Vector2i(1, 6), Vector2i(2, 5), Vector2i(2, 4),
	]:
		main.game.terrain[cell.x * TacticsGame.GRID_SIZE + cell.y] = TacticsGame.Terrain.ROCK
	_check(main.game.team_has_actions(TM.BLUE) and not main.game.team_has_actions(TM.RED), "red is walled in while blue keeps moves")
	main._end_turn_button.pressed.emit()
	await process_frame
	_check(main.game.active_team == TM.RED and main.game.turn_number == 2 and main._auto_end_pending, "walled-in red turn starts then schedules automatic skip")
	await create_timer(TacticsMain.AUTO_END_DELAY + 0.15).timeout
	await process_frame
	_check(main.game.active_team == TM.BLUE and main.game.turn_number == 3, "walled-in team is skipped automatically back to blue")
	_check(main._turn_banner.text == "TURNO DEL ALBA", "skip chain announces the blue turn banner")
	_check(main.log_lines.has("Turno 2 · Rojo") and main.log_lines.has("Turno 3 · Azul"), "skip chain logs both turn changes")

	# If neither team can act, automatic switching would loop forever: keep the manual button.
	main._restart_button.pressed.emit()
	await process_frame
	main.game.terrain.fill(TacticsGame.Terrain.ROCK)
	main._check_auto_end_turn()
	main._update_ui()
	_check(not main._auto_end_pending, "two fully blocked teams do not auto-switch in a loop")
	_check(main._status_label.text == "Pulsa Fin del turno", "stalemate asks for manual end turn")
	main._end_turn_button.pressed.emit()
	await process_frame
	_check(
		main.game.active_team == TM.RED and main.game.turn_number == 2 and not main._auto_end_pending,
		"stalemate manual end turn switches once without chaining"
	)

	main.queue_free()
	await create_timer(0.25).timeout
	await process_frame
	await process_frame
	_cleanup_settings_files(test_settings_path)
