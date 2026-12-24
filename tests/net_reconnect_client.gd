extends SceneTree

## Online client for the disconnect/reconnect integration test.
## Usage: godot --headless --path . --script res://tests/net_reconnect_client.gd -- <port> <result_file>

var _checks := 0
var _failures := 0
var _lines: Array[String] = []
var _result_path := ""
var _port := 17778
var _main: TacticsMain = null


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		_lines.append("FAIL: " + message)
		print("RECONNECT CLIENT FAIL: ", message)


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


func _write_marker(suffix: String, text: String = "ok") -> void:
	var file := FileAccess.open(_result_path + suffix, FileAccess.WRITE)
	if file != null:
		file.store_string(text)
		file.close()


func _finish() -> void:
	var ok := _failures == 0
	var text := "CLIENT %s checks=%d failures=%d\n" % ["OK" if ok else "FAIL", _checks, _failures]
	text += "\n".join(_lines) + "\n"
	var file := FileAccess.open(_result_path, FileAccess.WRITE)
	if file != null:
		file.store_string(text)
		file.close()
	quit(1 if not ok else 0)


func _find_owned_hero(owner_id: int) -> TacticsUnit:
	var adv := _main.game as AdventureGame
	if adv == null:
		return null
	for unit in adv.heroes():
		if unit.owner_id == owner_id:
			return unit
	return null


func _connect_to_host() -> void:
	_main._menu_ip_edit.text = "127.0.0.1"
	_main._menu_port_edit.text = str(_port)
	_main._menu_join_button.pressed.emit()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	_port = int(args[0]) if args.size() > 0 else 17778
	_result_path = String(args[1]) if args.size() > 1 else ProjectSettings.globalize_path("user://net_reconnect_client_result.txt")
	var scene := load("res://scenes/main.tscn") as PackedScene
	var main: TacticsMain = scene.instantiate()
	main.settings_path = "user://tmp_net_reconnect_client_settings.json"
	_main = main
	root.add_child(main)
	await process_frame
	await process_frame
	await process_frame

	_connect_to_host()
	var lobby := await _wait_until(func() -> bool: return main.screen == TacticsMain.Screen.LOBBY, 10.0)
	_check(lobby, "reconnect client reaches the lobby")
	if not lobby:
		_finish()
		return
	var started_cond := func() -> bool:
		return main.screen == TacticsMain.Screen.GAME and main.mode == TacticsMain.GameMode.ONLINE_ADVENTURE
	var started := await _wait_until(started_cond, 12.0)
	_check(started, "reconnect client enters the online adventure")
	if not started:
		_finish()
		return
	var owner_id := main._my_player_id
	var hero := _find_owned_hero(owner_id)
	_check(hero != null, "reconnect client owns its hero before disconnecting")
	if hero == null:
		_finish()
		return
	var hero_id := hero.id
	var units_before := (main.game as AdventureGame).units.size()
	var my_turn_cond := func() -> bool:
		var adv := main.game as AdventureGame
		return adv != null and adv.winner == -1 and adv.active_unit_id == hero_id \
			and not main._adventure_busy and not main._adventure_enemy_running
	var my_turn := await _wait_until(my_turn_cond, 25.0)
	_check(my_turn, "reconnect client reaches its own initiative turn before disconnecting")
	if not my_turn:
		_finish()
		return

	# First disconnect: the host must pause the match and wait.
	main._online.leave()
	main._show_menu("")
	await create_timer(0.25).timeout
	_check(main.screen == TacticsMain.Screen.MENU and not main._online.is_active(), "client leaves to the menu for the first disconnect")
	var host_waiting := await _wait_until(func() -> bool: return FileAccess.file_exists(_result_path + ".host_waiting"), 20.0)
	_check(host_waiting, "host confirms it chose to keep waiting while paused")
	if not host_waiting:
		_finish()
		return

	# Reconnect with the same process/token: should resume directly into the paused match.
	_connect_to_host()
	var rejoined_cond := func() -> bool:
		return main.screen == TacticsMain.Screen.GAME and main.mode == TacticsMain.GameMode.ONLINE_ADVENTURE \
			and main.game is AdventureGame and not main._adventure_paused
	var rejoined := await _wait_until(rejoined_cond, 15.0)
	_check(rejoined, "reconnecting client returns directly to the online adventure after the host waited")
	if not rejoined:
		_finish()
		return
	_check(main._my_player_id == owner_id, "reconnected client recovers its original player slot id")
	var hero_after := _find_owned_hero(owner_id)
	_check(hero_after != null and hero_after.id == hero_id, "reconnected client keeps its original hero after reconnect")
	_check((main.game as AdventureGame).units.size() == units_before, "reconnect keeps every unit on the battlefield")
	_check(main._online.is_client() and main._online.in_match, "reconnected session is recognized as an active online match client")
	_write_marker(".client_reconnected")

	var host_ready := await _wait_until(func() -> bool: return FileAccess.file_exists(_result_path + ".host_ready_disconnect2"), 20.0)
	_check(host_ready, "host confirms the game resumed after reconnect before the second disconnect")
	if not host_ready:
		_finish()
		return

	# Second disconnect: host will choose to continue without this player.
	main._online.leave()
	main._show_menu("")
	_check(main.screen == TacticsMain.Screen.MENU, "client leaves to the menu for the second disconnect")
	_write_marker(".client_disconnected2")
	var host_done := await _wait_until(func() -> bool: return FileAccess.file_exists(_result_path + ".host_done"), 25.0)
	_check(host_done, "host confirms it continued without the disconnected player")
	_finish()
