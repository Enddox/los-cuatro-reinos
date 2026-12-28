extends SceneTree

## Integration test: real ENet disconnect during combat pauses the match, host waits,
## the client reconnects, and a second disconnect is resolved with "continue without player".
## Run: godot --headless --path . --script res://tests/test_disconnect.gd

const PORT := 17778

var _checks := 0
var _failures := 0
var _result_path := ""


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		print("DISCONNECT FAIL: ", message)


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


func _write_marker(suffix: String) -> void:
	var file := FileAccess.open(_result_path + suffix, FileAccess.WRITE)
	if file != null:
		file.store_string("ok")
		file.close()


func _unit_state(adv: AdventureGame) -> Array:
	var state: Array = [adv.active_unit_id, adv.turn_number, adv.turn_order.duplicate(), adv.winner]
	for unit in adv.units:
		state.append([unit.id, unit.row, unit.col, unit.hp, unit.done, unit.owner_id])
	return state


func _run() -> void:
	_result_path = ProjectSettings.globalize_path("user://net_reconnect_client_result.txt")
	for suffix in ["", ".host_waiting", ".client_reconnected", ".host_ready_disconnect2", ".client_disconnected2", ".host_done"]:
		if FileAccess.file_exists(_result_path + suffix):
			DirAccess.remove_absolute(_result_path + suffix)
	var scene := load("res://scenes/main.tscn") as PackedScene
	var main: TacticsMain = scene.instantiate()
	main.settings_path = "user://tmp_net_disconnect_host_settings.json"
	main._adventure_turn_delay = 0.08
	main._adventure_step_delay = 0.05
	main._adventure_seed_override = 31337
	root.add_child(main)
	await process_frame
	await process_frame
	await process_frame

	main._menu_port_edit.text = str(PORT)
	main._menu_host_button.pressed.emit()
	await process_frame
	_check(main.screen == TacticsMain.Screen.LOBBY and main._online.is_host, "disconnect host opens an online lobby")

	var args := [
		"--headless", "--path", ProjectSettings.globalize_path("res://"),
		"--script", "res://tests/net_reconnect_client.gd", "--", str(PORT), _result_path,
	]
	var client_pid := OS.create_process(OS.get_executable_path(), args)
	_check(client_pid > 0, "reconnect client child process is spawned")
	var connected := await _wait_until(func() -> bool: return main._online.lobby_players.size() == 2, 15.0)
	_check(connected, "reconnect client connects to the lobby")
	if not connected:
		await _finish(main)
		return
	var client_owner := -1
	for id in main._online.lobby_players.keys():
		if int(id) != 1:
			client_owner = int(id)
	await create_timer(0.35).timeout
	TacticsGame.test_roll_provider = func(unit: TacticsUnit, _is_reroll: bool) -> int:
		var target := 5
		if unit.team == TacticsGame.Team.BLUE:
			target = 20 if unit.owner_id == client_owner else 12
		return clampi(target - unit.dexterity, 1, 20)
	main._lobby_start_button.pressed.emit()
	await process_frame
	_check(main.screen == TacticsMain.Screen.GAME and main.mode == TacticsMain.GameMode.ONLINE_ADVENTURE, "disconnect host starts the online adventure")
	var adv := main.game as AdventureGame
	_check(adv != null and adv.heroes().size() == 2, "disconnect match starts with both heroes")
	if adv == null:
		await _finish(main)
		return
	var host_hero: TacticsUnit = null
	var client_hero: TacticsUnit = null
	for unit in adv.heroes():
		if unit.owner_id == 1:
			host_hero = unit
		elif unit.owner_id == client_owner:
			client_hero = unit
	_check(host_hero != null and client_hero != null, "host and client heroes belong to their owners")
	if host_hero == null or client_hero == null:
		await _finish(main)
		return
	var client_hero_id := client_hero.id

	# --- First disconnect: automatic pause + host decision ---
	var paused := await _wait_until(func() -> bool: return main._adventure_paused, 25.0)
	_check(paused, "disconnecting a client pauses the combat automatically")
	if not paused:
		await _finish(main)
		return
	_check(main._disconnect_layer.visible, "host sees the disconnect pause overlay")
	_check(main._disconnect_wait_button.visible and not main._disconnect_wait_button.disabled, "host gets the keep-waiting option")
	_check(main._disconnect_continue_button.visible and not main._disconnect_continue_button.disabled, "host gets the continue-without-player option")
	_check(main._disconnect_subtitle.text.contains("pausa") and main._disconnect_subtitle.text.contains("Jugador"), "pause overlay explains who disconnected and that the match is paused")
	_check(not main._adventure_busy and not main._adventure_enemy_running, "AI processing stops while paused")
	_check(main._adventure_timer == null or main._adventure_timer.is_stopped(), "turn and AI timers stop while paused")
	_check(main.selected_unit == null and not main._action_menu.visible, "pause clears selection and closes the action menu")
	_check(adv.unit_by_id(client_hero_id) != null, "disconnected player's hero stays in place while the host has not decided yet")
	_check(not main._server_apply_adventure_action(1, {"type": "wait", "unit_id": host_hero.id}), "no game action is accepted while paused")
	var frozen := _unit_state(adv)
	await create_timer(0.7).timeout
	_check(_unit_state(adv) == frozen and main._adventure_paused, "game state and turn order stay frozen during the pause")

	main._disconnect_wait_button.pressed.emit()
	await process_frame
	_check(main._adventure_paused and main._disconnect_layer.visible, "keep-waiting keeps the match paused")
	_check(main._disconnect_wait_button.disabled and main._disconnect_wait_button.text.contains("ESPERANDO"), "keep-waiting shows that the host is waiting for reconnection")
	_check(not main._disconnect_continue_button.disabled, "host can still decide to continue without the player later")
	_write_marker(".host_waiting")

	# --- Client reconnects with the same token: automatic resume, units intact ---
	var reconnected := await _wait_until(func() -> bool: return FileAccess.file_exists(_result_path + ".client_reconnected"), 20.0)
	_check(reconnected, "client reconnects while the host waits")
	if not reconnected:
		await _finish(main)
		return
	var resumed := await _wait_until(func() -> bool: return not main._adventure_paused and not main._disconnect_layer.visible, 8.0)
	_check(resumed, "reconnection automatically resumes the paused combat")
	_check(adv.unit_by_id(client_hero_id) != null and adv.unit_by_id(host_hero.id) != null, "reconnection keeps both heroes on the battlefield")
	_check(adv.active_unit_id == client_hero_id, "reconnected active hero keeps its turn after resume")
	_check(main._online.lobby_players.has(client_owner), "host keeps the original player slot for the reconnected client")
	_write_marker(".host_ready_disconnect2")

	# --- Second disconnect: host continues without the player, units removed ---
	var second_relog := await _wait_until(func() -> bool: return FileAccess.file_exists(_result_path + ".client_disconnected2"), 20.0)
	_check(second_relog, "client disconnects a second time")
	if not second_relog:
		await _finish(main)
		return
	var paused_again := await _wait_until(func() -> bool: return main._adventure_paused and main._disconnect_layer.visible, 20.0)
	_check(paused_again, "second disconnect pauses the match again")
	_check(not main._disconnect_wait_button.disabled, "host gets the wait option again after the second disconnect")
	var client_units_before: Array[int] = []
	for unit in adv.units:
		if unit.owner_id == client_owner:
			client_units_before.append(unit.id)
	_check(client_units_before.has(client_hero_id), "client hero is still present during the second pause")
	await create_timer(0.4).timeout
	_check(_unit_state(adv) == frozen or adv.active_unit_id == client_hero_id, "second pause keeps the active disconnected hero turn frozen")

	main._disconnect_continue_button.pressed.emit()
	await process_frame
	await process_frame
	_check(not main._adventure_paused and not main._disconnect_layer.visible, "continue-without-player closes the pause and resumes the match")
	var ghost_units := 0
	for unit in adv.units:
		if unit.owner_id == client_owner:
			ghost_units += 1
	_check(ghost_units == 0, "every unit owned by the disconnected player disappears from the battlefield")
	for removed_id in client_units_before:
		_check(adv.unit_by_id(removed_id) == null, "removed unit %d is gone from the game state" % removed_id)
		_check(not adv.turn_order.has(removed_id), "removed unit %d no longer consumes turns" % removed_id)
	_check(not main._online.lobby_players.has(client_owner), "host drops the disconnected player's slot when continuing without them")
	var removal_logged := false
	for line in main.log_lines:
		if line.contains("abandona el combate") and line.contains("retiran"):
			removal_logged = true
	_check(removal_logged, "removal of the disconnected player's units is logged")
	_check(adv.winner == -1 or adv.active_unit_id == -1, "combat continues normally or ends cleanly after removal")
	_check(adv.active_unit_id != client_hero_id and not client_units_before.has(adv.active_unit_id), "removed hero is never the active unit after continuing")
	var resumed_flow_cond := func() -> bool:
		var current := main.game as AdventureGame
		return current != null and (current.winner != -1 or current.active_unit_id != -1) \
			and (not main._adventure_busy or main._adventure_timer != null)
	var resumed_flow := await _wait_until(resumed_flow_cond, 8.0)
	_check(resumed_flow, "turn flow resumes after removing the disconnected player")
	await create_timer(0.5).timeout
	var still_no_ghosts := true
	for unit in adv.units:
		if unit.owner_id == client_owner:
			still_no_ghosts = false
	_check(still_no_ghosts, "no ghost units reappear after resumes and later turns")
	_check(not main._adventure_paused, "match stays unpaused after continuing without the player")
	_write_marker(".host_done")
	await _finish(main)


func _finish(main: TacticsMain) -> void:
	if main != null:
		main.queue_free()
	await create_timer(0.3).timeout
	await process_frame
	var client_finished := await _wait_until(func() -> bool: return FileAccess.file_exists(_result_path), 15.0)
	var client_ok := false
	if client_finished:
		var text := FileAccess.get_file_as_string(_result_path)
		print(text.strip_edges())
		client_ok = text.contains("CLIENT OK") and text.contains("failures=0")
	_check(client_ok, "reconnect client process reports all its checks passing")
	if FileAccess.file_exists("user://tmp_net_disconnect_host_settings.json"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://tmp_net_disconnect_host_settings.json"))
	print("DISCONNECT TESTS: %d checks, %d failures" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)
