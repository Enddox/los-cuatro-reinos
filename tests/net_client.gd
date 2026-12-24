extends SceneTree

## Headless online client used by tests/test_multiplayer.gd.
## Usage: godot --headless --path . --script res://tests/net_client.gd -- <port> <result_file>

var _checks := 0
var _failures := 0
var _lines: Array[String] = []
var _result_path := ""
var _main: TacticsMain = null


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		_lines.append("FAIL: " + message)
		print("CLIENT FAIL: ", message)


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


func _finish() -> void:
	var ok := _failures == 0
	var text := "CLIENT %s checks=%d failures=%d\n" % ["OK" if ok else "FAIL", _checks, _failures]
	if _main != null:
		var adv := _main.game as AdventureGame
		text += "STATE screen=%d mode=%d busy=%s active=%s turn=%s winner=%s\n" % [
			_main.screen, _main.mode, str(_main._adventure_busy),
			str(adv.active_team) if adv != null else "?", str(adv.turn_number) if adv != null else "?", str(adv.winner) if adv != null else "?",
		]
	text += "\n".join(_lines) + "\n"
	var file := FileAccess.open(_result_path, FileAccess.WRITE)
	if file != null:
		file.store_string(text)
		file.close()
	quit(1 if not ok else 0)


func _pick_until(main: TacticsMain, field: String, target: int) -> void:
	for _attempt in 6:
		var entry: Dictionary = main._online.lobby_players.get(main._online.local_id, {})
		if int(entry.get(field, -1)) == target:
			return
		if field == "race":
			main._lobby_self_race_button.pressed.emit()
		else:
			main._lobby_self_class_button.pressed.emit()
		await create_timer(0.15).timeout


func _find_owned_hero(main: TacticsMain) -> TacticsUnit:
	var adv := main.game as AdventureGame
	if adv == null:
		return null
	for unit in adv.heroes():
		if unit.owner_id == main._my_player_id:
			return unit
	return null


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var port := int(args[0]) if args.size() > 0 else 17777
	_result_path = String(args[1]) if args.size() > 1 else ProjectSettings.globalize_path("user://net_client_result.txt")
	var scene := load("res://scenes/main.tscn") as PackedScene
	var main: TacticsMain = scene.instantiate()
	main.settings_path = "user://tmp_net_client_settings.json"
	_main = main
	root.add_child(main)
	await process_frame
	await process_frame
	await process_frame

	main._menu_ip_edit.text = "127.0.0.1"
	main._menu_port_edit.text = str(port)
	main._menu_join_button.pressed.emit()
	var opened := await _wait_until(func() -> bool: return main.screen == TacticsMain.Screen.LOBBY, 10.0)
	_check(opened, "client reaches the online lobby")
	if not opened:
		_finish()
		return
	_check(main._online.is_client() and main._online.local_id > 1, "client connects with its own peer id")
	_check(main._lobby_subtitle.text.contains("INVITADO"), "client lobby shows the guest role")
	_check(not main._lobby_start_button.visible, "client cannot start the match")
	var has_two := await _wait_until(func() -> bool: return main._online.lobby_players.size() >= 2, 6.0)
	_check(has_two, "client lobby lists host and itself")

	await _pick_until(main, "race", AdventureData.Race.ELFO)
	await _pick_until(main, "unit_class", TacticsGame.UnitClass.MAGE)
	var my_entry: Dictionary = main._online.lobby_players.get(main._online.local_id, {})
	_check(
		int(my_entry.get("race", -1)) == AdventureData.Race.ELFO and int(my_entry.get("unit_class", -1)) == TacticsGame.UnitClass.MAGE,
		"client race and class picks are echoed by the host"
	)

	var started := await _wait_until(
			func() -> bool:
				return main.screen == TacticsMain.Screen.GAME and main.mode == TacticsMain.GameMode.ONLINE_ADVENTURE,
			12.0
	)
	_check(started, "client enters the online adventure when the host starts")
	if not started:
		_finish()
		return
	_check(not main._lobby_layer.visible, "lobby hides when the match starts")
	var adv := main.game as AdventureGame
	_check(adv != null and adv.heroes().size() == 2, "client receives both heroes from the snapshot")
	if adv == null:
		_finish()
		return
	var host_hero: TacticsUnit = null
	for unit in adv.heroes():
		if unit.owner_id != main._my_player_id:
			host_hero = unit
	var my_hero := _find_owned_hero(main)
	_check(my_hero != null and my_hero.label == "Elfo Mago", "client controls its Elf Mage hero")
	_check(host_hero != null and host_hero.owner_id != main._my_player_id, "host hero belongs to another owner")
	if my_hero == null or host_hero == null:
		_finish()
		return
	main._on_board_square_clicked(host_hero.square_index())
	_check(main.selected_unit == null, "client cannot select another player's hero")

	# The host waits for this whole sequence, so snapshots cannot race with these clicks.
	var hero_id := my_hero.id
	main._on_board_square_clicked(my_hero.square_index())
	_check(
		main.selected_unit != null and main.selected_unit.id == hero_id and main.phase == TacticsMain.Phase.MOVING,
		"client selects its own hero"
	)
	_check(main.summon_tiles.size() >= 1, "client mage sees the summon tiles")
	_check(main.board_view.summon_tiles == main.summon_tiles, "board view paints the client summon tiles")
	if main.summon_tiles.is_empty():
		_finish()
		return
	main._on_board_square_clicked(int(main.summon_tiles[0]))
	await process_frame
	_check(main.selected_unit == null, "client clears selection while the summon intent is in flight")
	var summoned := await _wait_until(
			func() -> bool:
				var current := main.game as AdventureGame
				if current == null:
					return false
				for unit in current.units:
					if unit.kind == TacticsUnit.Kind.SUMMON and unit.owner_id == main._my_player_id and unit.is_alive():
						return true
				return false,
			6.0
	)
	_check(summoned, "client summon intent is applied by the host and synced back")
	if not summoned:
		_finish()
		return
	adv = main.game as AdventureGame
	var spirit: TacticsUnit = null
	for unit in adv.units:
		if unit.kind == TacticsUnit.Kind.SUMMON and unit.owner_id == main._my_player_id and unit.is_alive():
			spirit = unit
	my_hero = _find_owned_hero(main)
	_check(my_hero != null and my_hero.done and spirit != null, "client hero is spent after summoning")
	if spirit == null or my_hero == null:
		_finish()
		return
	var spirit_id := spirit.id
	main._on_board_square_clicked(spirit.square_index())
	_check(
		main.selected_unit != null and main.selected_unit.id == spirit_id and main.phase == TacticsMain.Phase.MOVING,
		"client selects its summoned spirit"
	)
	_check(main.reachable_tiles.size() >= 1, "client spirit has reachable tiles")
	if main.reachable_tiles.is_empty():
		_finish()
		return
	var destination: int = main.reachable_tiles[0]
	var dest_row := destination >> 3
	var dest_col := destination & 7
	main._on_board_square_clicked(destination)
	await process_frame
	var moved := await _wait_until(
			func() -> bool:
				var current := main.game as AdventureGame
				if current == null:
					return false
				for unit in current.units:
					if unit.id == spirit_id and unit.row == dest_row and unit.col == dest_col:
						return true
				return false,
			6.0
	)
	_check(moved, "client spirit move intent is applied and synced back")
	if moved and main.phase == TacticsMain.Phase.TARGETING and main.selected_unit != null and main.selected_unit.id == spirit_id:
		main._submit_adventure_action({"type": "wait", "unit_id": spirit_id})
		await process_frame

	var round_two := await _wait_until(
			func() -> bool:
				var current := main.game as AdventureGame
				return current != null and current.active_team == TacticsGame.Team.BLUE and current.turn_number >= 3 \
					and current.winner == -1 and not main._adventure_busy,
			25.0
	)
	_check(round_two, "client receives round 2 after the enemy AI phase")
	_check(main.log_lines.has("Ronda 2 · Héroes"), "client log includes round 2")
	_check(main._mode_label.text.contains("RONDA 2"), "client HUD shows round 2")
	_check(main._turn_banner.text == "TURNO DE LOS HÉROES", "client banner announces the heroes turn")
	var round2_marker := FileAccess.open(_result_path + ".round2", FileAccess.WRITE)
	if round2_marker != null:
		round2_marker.store_string("ok")
		round2_marker.close()

	var back_to_menu := await _wait_until(func() -> bool: return main.screen == TacticsMain.Screen.MENU, 15.0)
	_check(back_to_menu, "client returns to the menu when the host closes the match")
	_check(not main._online.is_active(), "client session resets after the host closes")
	_check(main._menu_status_label.text.contains("anfitrión"), "client sees the host-closed message")
	_finish()
