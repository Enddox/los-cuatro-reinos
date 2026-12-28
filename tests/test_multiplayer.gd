extends SceneTree

## Online integration test: this process hosts a match with the real main scene and spawns a
## headless client process (tests/net_client.gd). Both play through lobby, initiative turns,
## summon/spirit turns and round 2.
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
	var picked_cond := func() -> bool:
		var entry: Dictionary = main._online.lobby_players.get(client_id, {})
		return int(entry.get("race", -1)) == AdventureData.Race.ELFO and int(entry.get("unit_class", -1)) == TacticsGame.UnitClass.MAGE
	var picked := await _wait_until(picked_cond, 12.0)
	_check(picked, "host lobby receives the client's Elf Mage pick")
	_check(main._lobby_players_box.get_child_count() == 2, "lobby lists both players")
	await create_timer(0.35).timeout

	TacticsGame.test_roll_provider = func(unit: TacticsUnit, _is_reroll: bool) -> int:
		var target := 5
		if unit.team == TacticsGame.Team.BLUE:
			if unit.owner_id == client_id:
				target = 18 if unit.kind == TacticsUnit.Kind.SUMMON else 20
			else:
				target = 12
		return clampi(target - unit.dexterity, 1, 20)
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
	_check(main.log_lines.has("Ronda 1 · Por Destreza"), "host starts on round 1 using Destreza order")
	_check(adv.turn_order.size() == adv.living_units().size(), "host turn order includes every living unit")
	var order_sorted := true
	for index in adv.turn_order.size():
		var unit := adv.unit_by_id(adv.turn_order[index])
		if unit == null or not unit.is_alive():
			order_sorted = false
		elif index > 0:
			var prev := adv.unit_by_id(adv.turn_order[index - 1])
			if prev != null and prev.order_total < unit.order_total:
				order_sorted = false
	_check(order_sorted, "host turn order is sorted by d20 + Destreza")
	_check(client_hero.dexterity == 3 and host_hero.dexterity == 2 and client_hero.order_die >= 1 and host_hero.order_die >= 1, "host and client heroes carry race/class attributes and d20 rolls")
	main._on_board_square_clicked(client_hero.square_index())
	_check(main.selected_unit == null, "host cannot command the client's hero")

	# Let the client play its Mage turn and its separate Spirit turn (AI turns resolve automatically).
	var client_done_cond := func() -> bool:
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
		return any and has_spirit
	var client_turn_done := await _wait_until(client_done_cond, 25.0)
	_check(client_turn_done, "host applies the client's Mage summon/wait and separate Spirit move/wait intents")
	_check(main.log_lines.has("Elfo Mago invoca a Espíritu"), "host log records the client's summon")
	_check(main.log_lines.has("Elfo Mago espera") and main.log_lines.has("Espíritu espera"), "host log records separate waits for the mage and the spirit")
	var host_hero_id := host_hero.id
	var host_turn_cond := func() -> bool:
		var current := main.game as AdventureGame
		return current != null and current.winner == -1 and current.active_unit_id == host_hero_id \
			and not main._adventure_busy and not main._adventure_enemy_running
	var host_turn := await _wait_until(host_turn_cond, 20.0)
	_check(host_turn, "turn order reaches the host hero's own turn")
	_check(host_hero.done == false and main.log_lines.has("Ronda 1 · Por Destreza"), "host hero starts ready while previous units stay finished")
	if host_turn:
		main._on_board_square_clicked(host_hero.square_index())
		var host_selected := main.selected_unit != null and main.selected_unit.id == host_hero_id and main.phase == TacticsMain.Phase.MOVING
		_check(host_selected, "host selects its own active hero")
		_check(main._action_menu.visible and not main._action_menu_move_button.disabled, "host hero selection opens the action menu with Move enabled")
		main._action_menu_move_button.pressed.emit()
		_check(main._action_focus == "move", "host chooses Move from the action menu")
		var has_moves := main.reachable_tiles.size() >= 1
		_check(has_moves, "host hero has reachable tiles")
		if host_selected and has_moves:
			var destination: int = main.reachable_tiles[0]
			var dest_row := destination >> 3
			var dest_col := destination & 7
			var round_before_move := (main.game as AdventureGame).round_number()
			main._on_board_square_clicked(destination)
			var moved_hero := (main.game as AdventureGame).unit_by_id(host_hero_id)
			_check(moved_hero != null and moved_hero.row == dest_row and moved_hero.col == dest_col, "host hero moves on the authoritative game")
			var after_move := main.game as AdventureGame
			var move_finished_turn := moved_hero == null or moved_hero.done or after_move.active_unit_id != host_hero_id or after_move.round_number() > round_before_move
			if not move_finished_turn:
				if main._action_menu.visible:
					main._action_menu_wait_button.pressed.emit()
				else:
					main._submit_adventure_action({"type": "wait", "unit_id": host_hero_id})
			await process_frame
			var after_wait := main.game as AdventureGame
			var wait_finished_turn := moved_hero != null and (moved_hero.done or after_wait.active_unit_id != host_hero_id or after_wait.round_number() > round_before_move)
			_check(wait_finished_turn, "host Wait ends only its own active hero turn")

	var host_round_cond := func() -> bool:
		var current := main.game as AdventureGame
		return current != null and current.round_number() >= 2 and current.winner == -1 \
			and not main._adventure_busy and current.active_unit() != null and current.active_unit().owner_id > 0
	var host_round_two_ready := await _wait_until(host_round_cond, 25.0)
	_check(host_round_two_ready, "host resolves remaining AI turns and reaches round 2")
	_check(main.log_lines.has("Ronda 2 · Por Destreza"), "host log announces round 2 Destreza order")
	_check(main._mode_label.text.contains("RONDA 2") and main._turn_banner.text.contains("TURNO DE"), "host HUD and banner show the active unit of round 2")
	var refreshed_host := (main.game as AdventureGame).unit_by_id(host_hero_id)
	_check(refreshed_host != null and not refreshed_host.done and not refreshed_host.attacked and refreshed_host.move_left == refreshed_host.move_range, "host hero is refreshed at the start of round 2")

	# Wait until the client confirms it received round 2 and its refreshed turn before closing the server.
	var client_saw_round_two := await _wait_until(func() -> bool: return FileAccess.file_exists(_result_path + ".round2"), 20.0)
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
	TacticsGame.test_roll_provider = Callable()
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
