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
		text += "STATE screen=%d mode=%d busy=%s active=%s round=%s winner=%s\n" % [
			_main.screen, _main.mode, str(_main._adventure_busy),
			str(adv.active_unit_id) if adv != null else "?", str(adv.round_number()) if adv != null else "?",
			str(adv.winner) if adv != null else "?",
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


func _find_owned_spirit(main: TacticsMain) -> TacticsUnit:
	var adv := main.game as AdventureGame
	if adv == null:
		return null
	for unit in adv.units:
		if unit.is_alive() and unit.kind == TacticsUnit.Kind.SUMMON and unit.owner_id == main._my_player_id:
			return unit
	return null


func _is_my_turn(main: TacticsMain, unit_id: int) -> bool:
	var adv := main.game as AdventureGame
	if main.screen != TacticsMain.Screen.GAME or main.mode != TacticsMain.GameMode.ONLINE_ADVENTURE:
		return false
	if adv == null or adv.winner != -1 or main._adventure_busy or main._adventure_enemy_running:
		return false
	if adv.active_unit_id != unit_id:
		return false
	var active := adv.active_unit()
	return active != null and active.is_alive() and not active.done and active.owner_id == main._my_player_id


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

	var started_cond := func() -> bool:
		return main.screen == TacticsMain.Screen.GAME and main.mode == TacticsMain.GameMode.ONLINE_ADVENTURE
	var started := await _wait_until(started_cond, 12.0)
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
	_check(adv.turn_order.size() == adv.living_units().size(), "snapshot carries the full turn order")
	var expected_order_ok := true
	for index in adv.turn_order.size():
		var unit := adv.unit_by_id(adv.turn_order[index])
		if unit == null or not unit.is_alive() or unit.order_die < 1 or unit.order_total <= 0:
			expected_order_ok = false
		elif index > 0:
			var prev := adv.unit_by_id(adv.turn_order[index - 1])
			if prev != null and prev.order_total < unit.order_total:
				expected_order_ok = false
	_check(expected_order_ok, "snapshot turn order is sorted by d20 + Destreza")
	_check(my_hero.dexterity == 3 and host_hero.dexterity == 2 and my_hero.order_die >= 1 and host_hero.order_die >= 1, "client and host heroes carry race/class attributes and d20 rolls")

	# Other faster AI units may act first; wait until the authoritative host reaches the client's mage turn.
	var hero_id := my_hero.id
	var my_turn := await _wait_until(func() -> bool: return _is_my_turn(main, hero_id), 25.0)
	_check(my_turn, "turn order reaches the client's Mage turn")
	if not my_turn:
		_finish()
		return
	adv = main.game as AdventureGame
	my_hero = _find_owned_hero(main)
	host_hero = null
	for unit in adv.heroes():
		if unit.owner_id != main._my_player_id:
			host_hero = unit
	main._on_board_square_clicked(host_hero.square_index())
	await process_frame
	_check(main.selected_unit == null and not main._action_menu.visible, "client cannot select another player's hero")
	_check(
		main._info_title.text == "AVISO" and (
			main._info_body.text.contains("No es el turno")
			or main._info_body.text.contains("pertenece a otro jugador")
		),
		"selecting another player's hero is denied with a clear notice"
	)

	# Select the active client hero; the action menu opens locally from the synced state.
	main._on_board_square_clicked(my_hero.square_index())
	await process_frame
	_check(
		main.selected_unit != null and main.selected_unit.id == hero_id and main.phase == TacticsMain.Phase.MOVING,
		"client selects its own active hero"
	)
	_check(main._action_menu.visible and main._action_menu_abilities_button.visible and not main._action_menu_abilities_button.disabled, "client mage sees Habilidades enabled in the action menu")
	_check(main.summon_tiles.size() >= 1, "client mage has summon tiles available")
	_check(main.board_view.summon_tiles.is_empty() and main.board_view.reachable_tiles.is_empty(), "client board highlights wait for a menu choice")
	main._action_menu_abilities_button.pressed.emit()
	await process_frame
	_check(main._ability_menu.visible and main._ability_buttons.has("summon_spirit") and not main._ability_buttons["summon_spirit"].disabled, "client ability list offers Invocar Espíritu")
	main._ability_buttons["summon_spirit"].pressed.emit()
	await process_frame
	_check(main._action_focus == "ability" and main._selected_ability == "summon_spirit" and not main._ability_menu.visible, "client choosing the summon ability enters target selection")
	_check(main.board_view.summon_tiles == main.summon_tiles, "client board shows summon tiles in ability targeting")
	var summon_square: int = main.summon_tiles[0]
	main._on_board_square_clicked(summon_square)
	await process_frame
	_check(main.selected_unit == null or main.selected_unit.id == hero_id, "client selection after summon clears or re-selects the caster")
	var summoned_cond := func() -> bool:
		var spirit_now := _find_owned_spirit(main)
		return spirit_now != null and main.selected_unit != null and main.selected_unit.id == hero_id
	var summoned := await _wait_until(summoned_cond, 6.0)
	_check(summoned, "client summon intent is applied by the host and synced back")
	if not summoned:
		_finish()
		return
	adv = main.game as AdventureGame
	var spirit := _find_owned_spirit(main)
	my_hero = _find_owned_hero(main)
	_check(my_hero != null and my_hero.attacked and not my_hero.done, "client hero spends its action on summon but keeps remaining movement points")
	_check(my_hero != null and my_hero.move_left == my_hero.move_range, "summoned client hero keeps its four movement points")
	_check(main.selected_unit != null and main.selected_unit.id == my_hero.id and main._action_menu.visible, "summoned caster stays selected with the action menu for remaining movement")
	_check(spirit != null and adv.turn_order.has(spirit.id) and spirit.order_die >= 1 and spirit.order_die <= 20 and spirit.order_total == mini(20, spirit.order_die + spirit.dexterity), "synced spirit rolls Destreza and joins the turn order")
	_check(adv.active_unit_id == my_hero.id and adv.turn_order.find(spirit.id) > adv.turn_index, "synced spirit is scheduled for its own later turn")
	if spirit == null or my_hero == null:
		_finish()
		return
	var spirit_id := spirit.id
	# The spirit cannot be commanded during the mage's initiative slot.
	main._on_board_square_clicked(spirit.square_index())
	await process_frame
	_check(main.selected_unit == null and main._info_title.text == "AVISO" and main._info_body.text.contains("No es el turno"), "client cannot command its spirit during the mage turn")
	main._on_board_square_clicked(my_hero.square_index())
	await process_frame
	_check(main.selected_unit != null and main.selected_unit.id == hero_id and main._action_menu.visible, "client mage can be selected again to end its turn")
	main._action_menu_wait_button.pressed.emit()
	await process_frame
	var mage_done_cond := func() -> bool:
		var current := _find_owned_hero(main)
		return current != null and current.id == hero_id and current.done
	var mage_done := await _wait_until(mage_done_cond, 6.0)
	_check(mage_done, "client Wait finishes only the active mage on the authoritative state")
	_check(not _is_my_turn(main, hero_id), "finished mage is no longer the active unit")

	# The spirit acts on its own separate initiative turn after any faster AI units resolve.
	var spirit_turn := await _wait_until(func() -> bool: return _is_my_turn(main, spirit_id), 25.0)
	_check(spirit_turn, "turn order reaches the client's summoned spirit turn")
	if not spirit_turn:
		_finish()
		return
	adv = main.game as AdventureGame
	spirit = _find_owned_spirit(main)
	my_hero = _find_owned_hero(main)
	_check(my_hero != null and my_hero.done and spirit != null and not spirit.done, "mage stays finished while the spirit gets its own turn")
	if spirit == null:
		_finish()
		return
	main._on_board_square_clicked(spirit.square_index())
	await process_frame
	_check(main.selected_unit != null and main.selected_unit.id == spirit_id and main._action_menu.visible, "client selects its summoned spirit on its own turn")
	_check(main.reachable_tiles.size() >= 1 and not main._action_menu_move_button.disabled, "client spirit has moves and Move is enabled")
	main._action_menu_move_button.pressed.emit()
	await process_frame
	_check(main._action_focus == "move" and main.board_view.reachable_tiles == main.reachable_tiles, "client choosing Move highlights reachable spirit tiles")
	var destination: int = main.reachable_tiles[0]
	var best_cost := 99
	for square_variant in main.reachable_tiles:
		var square := int(square_variant)
		var cost := adv.move_cost_to(spirit, square >> 3, square & 7)
		if cost < best_cost:
			best_cost = cost
			destination = square
	var dest_row := destination >> 3
	var dest_col := destination & 7
	main._on_board_square_clicked(destination)
	await process_frame
	var moved_cond := func() -> bool:
		var current := _find_owned_spirit(main)
		return current != null and current.id == spirit_id and current.row == dest_row and current.col == dest_col
	var moved := await _wait_until(moved_cond, 6.0)
	_check(moved, "client spirit move intent is applied and synced back")
	_check(main.log_lines.has("Elfo Mago invoca a Espíritu"), "client log records the summon")
	await process_frame
	if main.selected_unit != null and main.selected_unit.id == spirit_id and main._action_menu.visible:
		main._action_menu_wait_button.pressed.emit()
		await process_frame
	var spirit_waited_cond := func() -> bool:
		var current := _find_owned_spirit(main)
		return current != null and current.id == spirit_id and current.done
	var spirit_waited := await _wait_until(spirit_waited_cond, 6.0)
	_check(spirit_waited, "client Wait intent finishes the spirit on the authoritative state")

	# Wait for round 2 and the client's mage to get its refreshed initiative turn again.
	var my_round_two_cond := func() -> bool:
		var current := main.game as AdventureGame
		return current != null and current.round_number() >= 2 and _is_my_turn(main, hero_id) and current.winner == -1
	var my_round_two := await _wait_until(my_round_two_cond, 25.0)
	_check(my_round_two, "client reaches round 2 and the Mage gets its refreshed turn")
	_check(main.log_lines.has("Ronda 2 · Por Destreza"), "client log includes round 2")
	_check(main._mode_label.text.contains("RONDA 2"), "client HUD shows round 2")
	_check(main._turn_banner.text == "TURNO DE ELFO MAGO", "client banner announces the active Mage unit")
	var ready_hero := _find_owned_hero(main)
	_check(ready_hero != null and ready_hero.id == hero_id and not ready_hero.done and not ready_hero.attacked and ready_hero.move_left == ready_hero.move_range, "client hero is refreshed on round 2 with full movement and action")
	var ready_spirit := _find_owned_spirit(main)
	_check(
		ready_spirit == null or (not ready_spirit.done and not ready_spirit.attacked and ready_spirit.move_left == ready_spirit.move_range),
		"client summoned spirit is refreshed on round 2 (or was defeated)"
	)
	var round2_marker := FileAccess.open(_result_path + ".round2", FileAccess.WRITE)
	if round2_marker != null:
		round2_marker.store_string("ok")
		round2_marker.close()

	var back_to_menu := await _wait_until(func() -> bool: return main.screen == TacticsMain.Screen.MENU, 15.0)
	_check(back_to_menu, "client returns to the menu when the host closes the match")
	_check(not main._online.is_active(), "client session resets after the host closes")
	_check(main._menu_status_label.text.contains("anfitrión"), "client sees the host-closed message")
	_finish()
