extends SceneTree

## Local end-to-end checks for the updater: version logic, release parsing, real HTTP
## download/progress/SHA-256, ZIP extraction, Windows updater script on temp folders and
## the menu ACTUALIZAR button flow against a local fixture server.
## Run: godot --headless --path . --script res://tests/test_update.gd

var _checks := 0
var _failures := 0


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		print("UPDATE FAIL: ", message)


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


func _remove_tree(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for file_name in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(file_name))
	for dir_name in DirAccess.get_directories_at(path):
		_remove_tree(path.path_join(dir_name))
	DirAccess.remove_absolute(path)


func _write_text(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _read_text(path: String) -> String:
	return FileAccess.get_file_as_string(path)


func _make_fixture_zip(zip_path: String, include_pck: bool = true) -> void:
	DirAccess.make_dir_recursive_absolute(zip_path.get_base_dir())
	var packer := ZIPPacker.new()
	_check(packer.open(zip_path) == OK, "fixture ZIP can be created")
	packer.start_file("LosCuatroReinos.exe")
	packer.write_file("new-exe-bytes".to_utf8_buffer())
	packer.close_file()
	if include_pck:
		packer.start_file("LosCuatroReinos.pck")
		packer.write_file("new-pck-bytes".to_utf8_buffer())
		packer.close_file()
	packer.start_file("LEEME.txt")
	packer.write_file("nuevo leeme".to_utf8_buffer())
	packer.close_file()
	packer.close()


func _run() -> void:
	# --- Pure version and release parsing logic ---
	_check(UpdateService.current_version() == "0.5.1", "current game version is 0.5.1")
	_check(UpdateService.parse_version("v9.9.9") == [9, 9, 9], "parse_version reads v-prefixed semantic versions")
	_check(UpdateService.parse_version("1.2") == [1, 2, 0], "parse_version pads missing minor/patch parts")
	_check(UpdateService.is_newer("0.3.0", "0.2.9"), "newer patch version is detected")
	_check(UpdateService.is_newer("1.0.0", "0.9.9"), "newer major version is detected")
	_check(not UpdateService.is_newer("0.3.0", "0.3.0"), "same version is not an update")
	_check(not UpdateService.is_newer("0.2.0", "0.2.1"), "older version is not an update")
	_check(UpdateService.expected_asset_name("v9.9.9", "windows") == "LosCuatroReinos-9.9.9-windows-x64.zip", "Windows asset name uses normalized version")
	_check(UpdateService.expected_asset_name("9.9.9", "android") == "LosCuatroReinos-9.9.9-android-arm64-debug.apk", "Android asset name uses normalized version")
	_check(UpdateService.current_platform() == "windows", "test runner detects windows platform")

	var temp_root := ProjectSettings.globalize_path("user://update_test_run")
	_remove_tree(temp_root)
	DirAccess.make_dir_recursive_absolute(temp_root)
	var fixture_dir := temp_root.path_join("fixture")
	var zip_name := "LosCuatroReinos-9.9.9-windows-x64.zip"
	var fixture_zip := fixture_dir.path_join(zip_name)
	_make_fixture_zip(fixture_zip)
	var zip_sha := FileAccess.get_sha256(fixture_zip).to_lower()
	var zip_size := FileAccess.open(fixture_zip, FileAccess.READ).get_length()
	_check(zip_sha.length() == 64, "fixture ZIP SHA-256 has 64 hex characters")

	var notes_body := "# Los Cuatro Reinos — v9.9.9\n\n## Novedades\n\n- Primera novedad de prueba.\n- Segunda novedad de prueba.\n- Tercera novedad de prueba.\n- Cuarta novedad de prueba.\n- Quinta novedad de prueba.\n- Sexta novedad de prueba.\n- Séptima novedad de prueba.\n- Octava novedad de prueba.\n- Novena novedad de prueba.\n- Décima novedad de prueba.\n\n```\n%s  %s\n```" % [zip_sha, zip_name]
	var release_payload := {
		"tag_name": "v9.9.9",
		"name": "Los Cuatro Reinos v9.9.9 — Prueba",
		"draft": false,
		"html_url": "https://example.invalid/release",
		"body": notes_body,
		"assets": [{
			"name": zip_name,
			"size": zip_size,
			"browser_download_url": "http://127.0.0.1:__PORT__/%s" % zip_name,
			"digest": "sha256:%s" % zip_sha,
		}],
	}
	_write_text(fixture_dir.path_join("latest.json"), JSON.stringify(release_payload, "  "))
	var android_name := "LosCuatroReinos-9.9.9-android-arm64-debug.apk"
	var fixture_apk := fixture_dir.path_join(android_name)
	_check(DirAccess.copy_absolute(fixture_zip, fixture_apk) == OK, "fixture APK for the Android update flow is staged")
	var android_payload := release_payload.duplicate(true)
	android_payload["assets"] = [{
		"name": android_name,
		"size": zip_size,
		"browser_download_url": "http://127.0.0.1:__PORT__/%s" % android_name,
		"digest": "sha256:%s" % zip_sha,
	}]
	_write_text(fixture_dir.path_join("latest_android.json"), JSON.stringify(android_payload, "  "))
	_check(UpdateService.summarize_notes(notes_body).contains("Primera novedad de prueba"), "release notes summary keeps the useful bullet text")
	_check(UpdateService.extract_sha256_from_notes(notes_body, zip_name) == zip_sha, "SHA-256 is parsed from release notes when needed")

	var parsed := UpdateService.parse_release(release_payload, "windows", "0.2.0")
	_check(bool(parsed.get("ok", false)) and bool(parsed.get("update_available", false)), "release payload yields an available update")
	_check(parsed.get("version", "") == "9.9.9" and parsed.get("asset_name", "") == zip_name, "release parsing exposes version and expected asset")
	_check(parsed.get("sha256", "") == zip_sha and int(parsed.get("size", 0)) == zip_size, "release parsing reads digest and size")
	var no_update := UpdateService.parse_release(release_payload, "windows", "9.9.9")
	_check(bool(no_update.get("ok", false)) and not bool(no_update.get("update_available", true)), "same version reports no update available")
	var notes_only_payload := release_payload.duplicate(true)
	(notes_only_payload["assets"][0] as Dictionary).erase("digest")
	var notes_parsed := UpdateService.parse_release(notes_only_payload, "windows", "0.2.0")
	_check(bool(notes_parsed.get("ok", false)) and notes_parsed.get("sha256", "") == zip_sha, "release parsing falls back to SHA-256 in notes")
	var draft_payload := release_payload.duplicate(true)
	draft_payload["draft"] = true
	_check(not bool(UpdateService.parse_release(draft_payload, "windows", "0.2.0").get("ok", true)), "draft releases are rejected")
	var android_missing := UpdateService.parse_release(release_payload, "android", "0.2.0")
	_check(not bool(android_missing.get("ok", true)) and str(android_missing.get("error", "")).contains("archivo"), "missing platform asset is reported")
	var no_hash_payload := release_payload.duplicate(true)
	(no_hash_payload["assets"][0] as Dictionary).erase("digest")
	no_hash_payload["body"] = "Sin sumas de verificación."
	_check(not bool(UpdateService.parse_release(no_hash_payload, "windows", "0.2.0").get("ok", true)), "release without SHA-256 is rejected")

	# --- Local fixture HTTP server ---
	var port_file := temp_root.path_join("server_port.txt")
	var server_script := ProjectSettings.globalize_path("res://tests/update_fixture_server.py")
	var server_pid := OS.create_process("python", [server_script, fixture_dir, port_file])
	_check(server_pid > 0, "fixture HTTP server process starts")
	var port_ready := await _wait_until(func() -> bool: return FileAccess.file_exists(port_file), 8.0)
	_check(port_ready, "fixture HTTP server publishes its port")
	if not port_ready:
		_finish(server_pid, temp_root)
		return
	var port := int(_read_text(port_file).strip_edges())
	var base_url := "http://127.0.0.1:%d" % port

	var service := UpdateService.new()
	root.add_child(service)
	var checked: Dictionary = await service.check_for_update(base_url + "/latest.json", "windows", "0.2.0")
	_check(bool(checked.get("ok", false)) and bool(checked.get("update_available", false)), "HTTP release check finds the fixture update")
	_check(checked.get("version", "") == "9.9.9" and checked.get("sha256", "") == zip_sha, "HTTP release check returns version and SHA-256")
	_check(str(checked.get("download_url", "")).contains("127.0.0.1:%d" % port), "HTTP release check resolves the asset URL")
	var checked_same: Dictionary = await service.check_for_update(base_url + "/latest.json", "windows", "9.9.9")
	_check(bool(checked_same.get("ok", false)) and not bool(checked_same.get("update_available", true)), "HTTP check reports already up to date")
	var checked_404: Dictionary = await service.check_for_update(base_url + "/no-existe.json", "windows", "0.2.0")
	_check(not bool(checked_404.get("ok", true)) and str(checked_404.get("error", "")) != "", "HTTP 404 on release check returns an error")

	# --- Download, progress and SHA-256 verification ---
	var dl_dir := temp_root.path_join("downloads")
	var bad_dest := dl_dir.path_join("bad.zip")
	var bad_dl: Dictionary = await service.download_file(str(checked["download_url"]), bad_dest, "0".repeat(64), zip_size)
	_check(not bool(bad_dl.get("ok", true)) and str(bad_dl.get("error", "")).contains("SHA"), "download with wrong SHA-256 is rejected")
	_check(not FileAccess.file_exists(bad_dest), "rejected download is deleted")
	var good_dest := dl_dir.path_join(zip_name)
	var progress := [0]
	var on_progress := func(downloaded: int, _total: int) -> void:
		progress[0] = maxi(progress[0], downloaded)
	var good_dl: Dictionary = await service.download_file(str(checked["download_url"]), good_dest, zip_sha, zip_size, on_progress)
	_check(bool(good_dl.get("ok", false)), "valid download succeeds")
	_check(FileAccess.file_exists(good_dest) and FileAccess.get_sha256(good_dest).to_lower() == zip_sha, "downloaded file matches expected SHA-256")
	_check(int(good_dl.get("size", 0)) == zip_size and progress[0] == zip_size, "download reports progress and final size")
	var missing_dl: Dictionary = await service.download_file(base_url + "/missing.zip", dl_dir.path_join("missing.zip"), zip_sha, zip_size)
	_check(not bool(missing_dl.get("ok", true)), "HTTP 404 download fails cleanly")

	# --- ZIP extraction ---
	var stage_dir := temp_root.path_join("stage")
	var extracted: Dictionary = UpdateService.extract_windows_update_zip(good_dest, stage_dir)
	_check(bool(extracted.get("ok", false)), "Windows update ZIP extracts")
	_check(_read_text(stage_dir.path_join("LosCuatroReinos.pck")) == "new-pck-bytes", "extracted PCK has the new contents")
	_check(_read_text(stage_dir.path_join("LEEME.txt")) == "nuevo leeme", "extracted LEEME has the new contents")
	_check(_read_text(stage_dir.path_join("LosCuatroReinos.exe")) == "new-exe-bytes", "extracted executable has the new contents")
	var incomplete_zip := temp_root.path_join("incomplete.zip")
	_make_fixture_zip(incomplete_zip, false)
	var incomplete: Dictionary = UpdateService.extract_windows_update_zip(incomplete_zip, temp_root.path_join("stage_bad"))
	_check(not bool(incomplete.get("ok", true)) and str(incomplete.get("error", "")).contains("pck"), "ZIP without PCK is rejected")

	# --- Windows updater script on temporary install/source folders ---
	var updater_dir := temp_root.path_join("updater")
	var script_path := updater_dir.path_join("apply_update.ps1")
	var written := UpdateService.write_windows_updater(script_path)
	_check(bool(written.get("ok", false)) and FileAccess.file_exists(script_path), "Windows updater script is written")
	var install_dir := temp_root.path_join("install")
	DirAccess.make_dir_recursive_absolute(install_dir)
	_write_text(install_dir.path_join("LosCuatroReinos.pck"), "old-pck")
	_write_text(install_dir.path_join("LEEME.txt"), "old leeme")
	_write_text(install_dir.path_join("LosCuatroReinos.exe"), "old-exe")
	var source_dir := temp_root.path_join("source_new")
	DirAccess.make_dir_recursive_absolute(source_dir)
	var where_exe := OS.get_environment("SystemRoot").path_join("System32").path_join("where.exe")
	_check(FileAccess.file_exists(where_exe), "Windows where.exe exists for updater launch test")
	_check(DirAccess.copy_absolute(where_exe, source_dir.path_join("LosCuatroReinos.exe")) == OK, "dummy executable for updater test is staged")
	_write_text(source_dir.path_join("LosCuatroReinos.pck"), "new-pck-bytes")
	_write_text(source_dir.path_join("LEEME.txt"), "nuevo leeme")
	var update_log := updater_dir.path_join("update.log")
	var output: Array = []
	var ps_args := [
		"-NoProfile", "-ExecutionPolicy", "Bypass", "-File", script_path,
		"-GamePid", "0", "-SourceDir", source_dir, "-InstallDir", install_dir,
		"-ExeName", "LosCuatroReinos.exe", "-LogPath", update_log,
	]
	var exit_code := OS.execute("powershell.exe", ps_args, output, true)
	_check(exit_code == 0, "Windows updater script exits successfully")
	_check(_read_text(install_dir.path_join("LosCuatroReinos.pck")) == "new-pck-bytes", "updater replaces the PCK")
	_check(_read_text(install_dir.path_join("LEEME.txt")) == "nuevo leeme", "updater replaces LEEME")
	_check(FileAccess.open(install_dir.path_join("LosCuatroReinos.exe"), FileAccess.READ).get_length() == FileAccess.open(where_exe, FileAccess.READ).get_length(), "updater replaces the executable")
	_check(not DirAccess.dir_exists_absolute(source_dir), "updater removes the temporary source directory")
	_check(FileAccess.file_exists(update_log) and _read_text(update_log).contains("Files replaced"), "updater writes its log")

	# --- Menu ACTUALIZAR button flow with apply override ---
	var scene := load("res://scenes/main.tscn") as PackedScene
	var main: TacticsMain = scene.instantiate()
	var settings_path := "user://test_update_settings.json"
	main.settings_path = settings_path
	root.add_child(main)
	await process_frame
	await process_frame
	await process_frame
	_check(main._menu_update_button != null and main._menu_update_button.text == "ACTUALIZAR", "main menu has the ACTUALIZAR button")
	_check(main._update_layer != null and not main._update_layer.visible, "update overlay starts hidden")
	_check(main._menu_version_label != null and main._menu_version_label.text.contains("0.5.1"), "main menu shows the installed version v0.5.1")
	_check(not main._menu_update_auto_check and not main._menu_update_available, "headless tests start with automatic menu update check disabled")
	var applied: Array = []
	main._update_api_url = base_url + "/latest.json"
	main._update_platform_override = "windows"
	main._update_current_version_override = "0.2.0"
	var apply_override := func(payload: Dictionary) -> Dictionary:
		applied.append(payload)
		return {"ok": true, "message": "Actualización preparada (simulación)."}
	main._update_apply_override = apply_override

	# Entering the menu checks GitHub in the background and highlights ACTUALIZAR.
	main._menu_update_auto_check = true
	main._show_menu()
	var auto_highlight_cond := func() -> bool:
		return main._menu_update_available and not main._menu_update_checking \
			and main._menu_update_button.text.contains("9.9.9")
	var auto_highlight := await _wait_until(auto_highlight_cond, 15.0)
	_check(auto_highlight, "entering the menu checks GitHub automatically and highlights the available update")
	_check(main._menu_update_button.text == "ACTUALIZAR · v9.9.9", "highlighted button announces the available version")
	_check(
		main._menu_update_notice_label.visible and main._menu_update_notice_label.text.contains("ACTUALIZACIÓN DISPONIBLE")
		and main._menu_update_notice_label.text.contains("9.9.9"),
		"menu shows an update available notice with the new version"
	)
	var primary_style := main._menu_update_button.get_theme_stylebox("normal") as StyleBoxTexture
	_check(
		primary_style != null and primary_style.texture != null
		and primary_style.texture.resource_path.ends_with("button_primary_normal.png"),
		"update available button uses the highlighted primary style"
	)
	_check(main._menu_update_button.tooltip_text.contains("disponible"), "highlighted update button explains the available update in its tooltip")

	main._menu_update_button.pressed.emit()
	var flow_ready := await _wait_until(func() -> bool: return not main._update_busy and main._update_layer.visible and main._update_status_label.text.contains("Actualización lista"), 15.0)
	_check(flow_ready, "ACTUALIZAR checks, downloads, verifies and prepares the update")
	_check(main._update_layer.visible and not main._update_close_button.disabled, "update overlay stays open and enables close once download is ready")
	_check(main._update_restart_button.visible and not main._update_restart_button.disabled and main._update_restart_button.text == "REINICIAR", "ready Windows update offers a REINICIAR button")
	_check(main._update_status_label.text.contains("REINICIAR") and main._update_notes_label.text.contains("Décima novedad de prueba"), "ready update keeps the full changelog visible before restarting")
	_check(applied.size() == 0, "update apply waits until the player presses REINICIAR")
	_check(main._update_progress_bar.value >= 99.9, "progress bar reaches 100% when the update is ready")
	main._update_restart_button.pressed.emit()
	var flow_applied := await _wait_until(func() -> bool: return applied.size() == 1 and not main._update_busy and main._update_status_label.text.contains("preparada"), 10.0)
	_check(flow_applied, "pressing REINICIAR applies the prepared update")
	_check(not main._update_restart_button.visible and not main._update_close_button.disabled, "restart button hides and close stays available after applying")
	if applied.size() == 1:
		var payload: Dictionary = applied[0]
		_check(payload.get("version", "") == "9.9.9" and bool(payload.get("ok", false)), "apply callback receives parsed release info")
		_check(FileAccess.file_exists(str(payload.get("download_path", ""))), "download path exists when apply callback runs")
		_check(FileAccess.file_exists(str(payload.get("stage_dir", "")).path_join("LosCuatroReinos.pck")), "staged update files exist when apply callback runs")
	main._menu_update_auto_check = false
	main._update_close_button.pressed.emit()
	await process_frame
	_check(not main._update_layer.visible, "CERRAR hides the update overlay")

	# --- Android flow: INSTALAR waits for the player after download ---
	applied.clear()
	main._update_platform_override = "android"
	main._update_api_url = base_url + "/latest_android.json"
	main._update_current_version_override = "0.2.0"
	main._menu_update_button.pressed.emit()
	var android_ready := await _wait_until(func() -> bool: return not main._update_busy and main._update_layer.visible and main._update_status_label.text.contains("Actualización lista"), 15.0)
	_check(android_ready, "Android update downloads and becomes ready")
	_check(main._update_restart_button.visible and not main._update_restart_button.disabled and main._update_restart_button.text == "INSTALAR", "ready Android update offers an INSTALAR button")
	_check(
		main._update_notes_label.text.contains("Primera novedad de prueba") and main._update_status_label.text.contains("INSTALAR") and applied.size() == 0,
		"Android update shows the changelog and waits before opening the installer"
	)
	main._update_restart_button.pressed.emit()
	var android_done := await _wait_until(func() -> bool: return applied.size() == 1 and not main._update_busy and main._update_status_label.text.contains("preparada"), 10.0)
	_check(android_done and str((applied[0] as Dictionary).get("platform", "")) == "android", "pressing INSTALAR opens the Android update once")
	_check(not main._update_restart_button.visible, "Android install button hides after launching the installer")
	main._update_close_button.pressed.emit()
	await process_frame
	main._update_platform_override = "windows"
	main._update_api_url = base_url + "/latest.json"
	main._update_current_version_override = "0.2.0"

	# Automatic check when the game is up to date leaves the button normal.
	main._update_current_version_override = "9.9.9"
	main._update_api_url = base_url + "/latest.json"
	main._menu_update_auto_check = true
	main._show_menu()
	var auto_up_to_date_cond := func() -> bool:
		return not main._menu_update_checking and not main._menu_update_available \
			and main._menu_update_button.text == "ACTUALIZAR" and not main._menu_update_notice_label.visible
	var auto_up_to_date := await _wait_until(auto_up_to_date_cond, 10.0)
	_check(auto_up_to_date, "automatic check keeps the button normal when the game is up to date")
	var secondary_style := main._menu_update_button.get_theme_stylebox("normal") as StyleBoxTexture
	_check(
		secondary_style != null and secondary_style.texture != null
		and secondary_style.texture.resource_path.ends_with("button_normal.png"),
		"up-to-date button returns to the normal secondary style"
	)
	main._menu_update_auto_check = false
	_check(
		not main._menu_update_notice_label.visible and main._menu_update_button.text == "ACTUALIZAR",
		"up-to-date button hides the update notice"
	)

	# Manual up-to-date flow still works.
	main._menu_update_button.pressed.emit()
	var up_to_date := await _wait_until(func() -> bool: return not main._update_busy and main._update_layer.visible and main._update_status_label.text.contains("última versión"), 10.0)
	_check(up_to_date, "ACTUALIZAR reports when the game is already up to date")
	main._update_close_button.pressed.emit()
	await process_frame

	main._update_current_version_override = "0.2.0"
	main._update_api_url = base_url + "/no-existe.json"
	main._menu_update_button.pressed.emit()
	var error_shown := await _wait_until(func() -> bool: return not main._update_busy and main._update_layer.visible and main._update_status_label.text.contains("No se pudo"), 10.0)
	_check(error_shown and not main._update_close_button.disabled, "release check error is shown without breaking the menu")
	main._update_close_button.pressed.emit()
	await process_frame

	# A failed automatic background check stays silent and leaves the button normal.
	main._menu_update_auto_check = true
	main._show_menu()
	var auto_error_silent_cond := func() -> bool:
		return not main._menu_update_checking and not main._menu_update_available \
			and main._menu_update_button.text == "ACTUALIZAR" and not main._menu_update_notice_label.visible
	var auto_error_silent := await _wait_until(auto_error_silent_cond, 10.0)
	_check(auto_error_silent, "failed automatic update check stays silent and normal")
	main._menu_update_auto_check = false
	main.queue_free()
	await process_frame
	service.queue_free()
	_finish(server_pid, temp_root)


func _finish(server_pid: int, temp_root: String) -> void:
	if server_pid > 0:
		OS.kill(server_pid)
	await create_timer(0.15).timeout
	for path in [ProjectSettings.globalize_path("user://test_update_settings.json"), ProjectSettings.globalize_path("user://test_update_settings.json.bak"), temp_root]:
		if DirAccess.dir_exists_absolute(path):
			_remove_tree(path)
		elif FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	print("UPDATE TESTS: %d checks, %d failures" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)
