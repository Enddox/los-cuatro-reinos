extends SceneTree

## Online integration test: this process hosts a match with the real main scene and spawns a
## headless client process (tests/net_client.gd). Both play through lobby, summon and round 1.
## Run: godot --headless --path . --script res://tests/test_multiplayer.gd

const PORT := 17777

var _checks := 0
var _failures := 0
var _result_path := ""


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		print("HOST FAIL: ", message)


func _initialize() -> void:
	_run()


func _wait_until(condition: Callable, timeout: float) -> bool:
	var waited := 0.0
	while waited < timeout:
		if condition.call():
			return true
		await create_timer(0.05).timeout
		waited += 0.05
	return condition.call()


func _run() -> void:
	_result_path = ProjectSettings.globalize_path("user://net_client_result.txt")
	for suffix in ["", ".round2"]:
		if FileAccess.file_exists(_result_path + suffix):
			DirAccess.remove_absolute(_result_path + suffix)
	var scene := load("res://scenes/main.tscn") as PackedScene
	var main: TacticsMain = scene.instantiate()
	main.settings_path = "user://tmp_net_host_settings.json"
	main._adventure_turn_delay = 0.12
	main._adventure_step_delay = 0.08
	root.add_child(main)
	await process_frame
	await process_frame
	await process_frame

	main._menu_port_edit.text = str(PORT)
	main._menu_host_button.pressed.emit()
	await process_frame
	_check(main.screen == TacticsMain.Screen.LOBBY and main._online.is_host, "host button opens an online lobby")
	_check(main._online.local_id == 1 and main._lobby_start_button.visible, "host owns peer id 1 and can start")
	main._lobby_self_race_button.pressed.emit()
	main._lobby_self_race_button.pressed.emit()
	await process_frame
	_check(main._lobby_self_race_button.text == "RAZA: Enano", "host can pick a race in the lobby")

	var args := [
		"--headless", "--path", ProjectSettings.globalize_path("res://"),
		"--script", "res://tests/net_client.gd", "--", str(PORT), _result_path,
	]
	var client_pid := OS.create_process(OS.get_executable_path(), args)
	_check(client_pid > 0, "client child process is spawned")

	var connected := await _wait_until(func() -> bool: return main._online.lobby_players.size() == 2, 15.0)
	_check(connected, "client connects and joins the lobby")
	if not connected:
		await _finish(main)
		return
	var client_id := -1
	for id in main._online.lobby_players.keys():
		if int(id) != 1:
			client_id = int(id)
	_check(client_id > 1, "server assigned a peer id to the client")
	var picked := await _wait_until(
			func() -> bool:
				var entry: Dictionary = main._online.lobby_players.get(client_id, {})
				return int(entry.get("race", -1)) == AdventureData.Race.ELFO and int(entry.get("unit_class", -1)) == TacticsGame.UnitClass.MAGE,
			12.0
	)
	_check(picked, "host lobby receives the client's Elf Mage pick")
	_check(main._lobby_players_box.get_child_count() == 2, "lobby lists both players")
	await create_timer(0.35).timeout

	main._lobby_start_button.pressed.emit()
	await process_frame
	_check(main.screen == TacticsMain.Screen.GAME and main.mode == TacticsMain.GameMode.ONLINE_ADVENTURE, "host starts the online adventure")
	_check(main.game is AdventureGame and not main._lobby_layer.visible, "host enters the adventure and hides the lobby")
	var adv := main.game as AdventureGame
	_check(adv != null and adv.heroes().size() == 2, "online adventure spawns both heroes")
	if adv == null:
		await _finish(main)
		return
	var host_hero: TacticsUnit = null
	var client_hero: TacticsUnit = null
	for unit in adv.heroes():
		if unit.owner_id == 1:
			host_hero = unit
		elif unit.owner_id == client_id:
			client_hero = unit
	_check(host_hero != null and host_hero.label == "Enano Guerrero", "host hero uses the host pick")
	_check(client_hero != null and client_hero.label == "Elfo Mago", "client hero uses the client pick")
	if host_hero == null or client_hero == null:
		await _finish(main)
		return
	main._on_board_square_clicked(client_hero.square_index())
	_check(main.selected_unit == null, "host cannot command the client's hero")

	# Let the client take its whole first turn first (avoids racing snapshots against input).
	var client_turn_done := await _wait_until(
			func() -> bool:
				var current := main.game as AdventureGame
				if current == null:
					return false
				var any := false
				var has_spirit := false
				for unit in current.units:
					if not unit.is_alive() or unit.owner_id != client_id:
						continue
					any = true
					if unit.kind == TacticsUnit.Kind.SUMMON:
						has_spirit = true
					if not unit.done:
						return false
				return any and has_spirit,
			15.0
	)
	_check(client_turn_done, "host applies the client's summon, spirit move and wait intents")
	_check(main.log_lines.has("Elfo Mago invoca a Espíritu"), "host log records the client's summon")
	var host_id := host_hero.id
	main._on_board_square_clicked(host_hero.square_index())
	var host_selected := main.selected_unit != null and main.selected_unit.id == host_id and main.phase == TacticsMain.Phase.MOVING
	_check(host_selected, "host selects its own hero")
	_check(main._action_menu.visible and not main._action_menu_move_button.disabled, "host hero selection opens the action menu with Move enabled")
	main._action_menu_move_button.pressed.emit()
	_check(main._action_focus == "move", "host chooses Move from the action menu")
	var has_moves := main.reachable_tiles.size() >= 1
	_check(has_moves, "host hero has reachable tiles")
	if host_selected and has_moves:
		var destination: int = main.reachable_tiles[0]
		var dest_row := destination >> 3
		var dest_col := destination & 7
		main._on_board_square_clicked(destination)
		var moved_hero := (main.game as AdventureGame).unit_by_id(host_id)
		_check(moved_hero != null and moved_hero.row == dest_row and moved_hero.col == dest_col, "host hero moves on the authoritative game")
		if moved_hero != null and not moved_hero.done:
			if main._action_menu.visible:
				main._action_menu_wait_button.pressed.emit()
			else:
				main._submit_adventure_action({"type": "wait", "unit_id": host_id})
		await process_frame

	var round_two := await _wait_until(
			func() -> bool:
				var current := main.game as AdventureGame
				return current != null and current.active_team == TacticsGame.Team.BLUE and current.turn_number >= 3 \
					and current.winner == -1 and not main._adventure_busy,
			25.0
	)
	_check(round_two, "host resolves the enemy AI phase and returns to round 2")
	_check(main.log_lines.has("Ronda 1 · Enemigos") and main.log_lines.has("Ronda 2 · Héroes"), "host log covers enemy phase and round 2")
	_check(main._mode_label.text.contains("RONDA 2") and main._turn_banner.text == "TURNO DE LOS HÉROES", "host HUD and banner show round 2")

	# Wait until the client confirms it received round 2 before closing the server.
	var client_saw_round_two := await _wait_until(func() -> bool: return FileAccess.file_exists(_result_path + ".round2"), 15.0)
	_check(client_saw_round_two, "client acknowledges round 2 before the host closes")
	main._on_main_menu_pressed()
	await process_frame
	_check(main.screen == TacticsMain.Screen.MENU and not main._online.is_active(), "host closes the match and returns to the menu")

	var client_finished := await _wait_until(func() -> bool: return FileAccess.file_exists(_result_path), 35.0)
	var client_ok := false
	if client_finished:
		var text := FileAccess.get_file_as_string(_result_path)
		print(text.strip_edges())
		client_ok = text.contains("CLIENT OK") and text.contains("failures=0")
	_check(client_ok, "client process reports all its checks passing")
	await _finish(main)


func _finish(main: TacticsMain) -> void:
	if main != null:
		main.queue_free()
	await create_timer(0.3).timeout
	await process_frame
	if FileAccess.file_exists("user://tmp_net_host_settings.json"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://tmp_net_host_settings.json"))
	print("MULTIPLAYER TESTS: %d checks, %d failures" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)
