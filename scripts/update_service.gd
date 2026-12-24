class_name UpdateService
extends Node

## Self-updater backed by GitHub Releases: version comparison, release parsing, verified
## download with progress, ZIP staging for Windows and installer launch for Android.

const GITHUB_API_URL := "https://api.github.com/repos/Enddox/los-cuatro-reinos/releases/latest"
const GITHUB_RELEASES_URL := "https://github.com/Enddox/los-cuatro-reinos/releases/latest"
const WINDOWS_EXE_NAME := "LosCuatroReinos.exe"
const WINDOWS_PCK_NAME := "LosCuatroReinos.pck"
const WINDOWS_README_NAME := "LEEME.txt"
const USER_AGENT := "LosCuatroReinos-Updater"


static func current_version() -> String:
	return String(ProjectSettings.get_setting("application/config/version", "0.0.0"))


static func current_platform() -> String:
	if OS.has_feature("android"):
		return "android"
	if OS.has_feature("windows"):
		return "windows"
	return OS.get_name().to_lower()


static func normalize_version(text: String) -> String:
	var value := text.strip_edges()
	if value.begins_with("v") or value.begins_with("V"):
		value = value.substr(1)
	return value.strip_edges()


static func parse_version(text: String) -> Array[int]:
	var value := normalize_version(text)
	var cut := value.find("-")
	if cut >= 0:
		value = value.substr(0, cut)
	cut = value.find("+")
	if cut >= 0:
		value = value.substr(0, cut)
	var numbers: Array[int] = []
	for part_variant in value.split(".", false):
		var part := String(part_variant)
		var digits := ""
		for index in part.length():
			var code := part.unicode_at(index)
			if code < 48 or code > 57:
				break
			digits += part[index]
		numbers.append(int(digits) if digits != "" else 0)
	while numbers.size() < 3:
		numbers.append(0)
	var result: Array[int] = []
	for index in 3:
		result.append(numbers[index])
	return result


static func compare_versions(first: String, second: String) -> int:
	var a := parse_version(first)
	var b := parse_version(second)
	for index in 3:
		if a[index] > b[index]:
			return 1
		if a[index] < b[index]:
			return -1
	return 0


static func is_newer(latest: String, current: String) -> bool:
	return compare_versions(latest, current) > 0


static func expected_asset_name(version: String, platform_name: String) -> String:
	var normalized := normalize_version(version)
	if platform_name == "android":
		return "LosCuatroReinos-%s-android-arm64-debug.apk" % normalized
	return "LosCuatroReinos-%s-windows-x64.zip" % normalized


static func extract_sha256_from_notes(notes: String, asset_name: String) -> String:
	for raw_line in notes.split("\n"):
		var line := String(raw_line).strip_edges().replace("`", "")
		if not line.ends_with(asset_name):
			continue
		for token_variant in line.replace("\t", " ").split(" ", false):
			var token := String(token_variant).strip_edges().to_lower()
			if token.length() == 64 and token.is_valid_hex_number():
				return token
	return ""


static func summarize_notes(notes: String, max_lines: int = 6) -> String:
	var lines: Array[String] = []
	for raw_line in notes.split("\n"):
		if lines.size() >= max_lines:
			break
		var line := String(raw_line).strip_edges()
		if line == "" or line.begins_with("#") or line.begins_with("```") or line.begins_with("|"):
			continue
		if line.begins_with("- ") or line.begins_with("* ") or line.begins_with("• "):
			line = line.substr(2).strip_edges()
		line = line.replace("**", "").replace("`", "")
		if line == "":
			continue
		var tokens := line.replace("\t", " ").split(" ", false)
		if not tokens.is_empty() and String(tokens[0]).length() == 64 and String(tokens[0]).is_valid_hex_number():
			continue
		lines.append(line)
	if lines.is_empty():
		return "Consulta las novedades en la página de la release."
	return "\n".join(lines)


static func _failure(message: String) -> Dictionary:
	return {"ok": false, "error": message, "update_available": false}


static func parse_release(payload: Dictionary, platform_name: String, current_version_override: String = "") -> Dictionary:
	if bool(payload.get("draft", false)):
		return _failure("La última release es un borrador.")
	var tag := String(payload.get("tag_name", "")).strip_edges()
	var version := normalize_version(tag)
	if version == "":
		return _failure("La release no incluye una etiqueta de versión.")
	var asset_name := expected_asset_name(version, platform_name)
	var notes := String(payload.get("body", ""))
	var download_url := ""
	var size := 0
	var digest := ""
	for asset_variant in payload.get("assets", []):
		var asset: Dictionary = asset_variant
		if String(asset.get("name", "")) != asset_name:
			continue
		download_url = String(asset.get("browser_download_url", ""))
		size = int(asset.get("size", 0))
		digest = String(asset.get("digest", ""))
		break
	if download_url == "":
		return _failure("La release no contiene el archivo esperado para esta plataforma (%s)." % asset_name)
	var sha256 := ""
	if digest.to_lower().begins_with("sha256:"):
		sha256 = digest.substr(7).strip_edges().to_lower()
	if sha256.length() != 64 or not sha256.is_valid_hex_number():
		sha256 = extract_sha256_from_notes(notes, asset_name)
	if sha256.length() != 64 or not sha256.is_valid_hex_number():
		return _failure("La release no publica un SHA-256 válido para %s." % asset_name)
	var current := current_version_override if current_version_override != "" else current_version()
	return {
		"ok": true,
		"error": "",
		"version": version,
		"tag": tag,
		"name": String(payload.get("name", "Los Cuatro Reinos %s" % version)),
		"notes": notes,
		"html_url": String(payload.get("html_url", GITHUB_RELEASES_URL)),
		"asset_name": asset_name,
		"download_url": download_url,
		"size": size,
		"sha256": sha256,
		"platform": platform_name,
		"current_version": current,
		"update_available": is_newer(version, current),
	}


func check_for_update(api_url: String = GITHUB_API_URL, platform_name: String = "", current_version_override: String = "") -> Dictionary:
	var platform := platform_name if platform_name != "" else current_platform()
	if platform != "windows" and platform != "android":
		return _failure("Las actualizaciones automáticas no están disponibles en esta plataforma.")
	var http := HTTPRequest.new()
	http.timeout = 15.0
	add_child(http)
	var request_error := http.request(api_url, [
		"Accept: application/vnd.github+json",
		"User-Agent: %s" % USER_AGENT,
	])
	if request_error != OK:
		http.queue_free()
		return _failure("No se pudo iniciar la consulta de actualizaciones (%s)." % error_string(request_error))
	var response: Array = await http.request_completed
	http.queue_free()
	var result_code := int(response[0])
	var response_code := int(response[1])
	var body: PackedByteArray = response[3]
	if result_code != HTTPRequest.RESULT_SUCCESS:
		return _failure("No se pudo conectar con GitHub para comprobar actualizaciones.")
	if response_code != 200:
		return _failure("GitHub respondió con error HTTP %d al comprobar la actualización." % response_code)
	var parsed_variant: Variant = JSON.parse_string(body.get_string_from_utf8())
	if typeof(parsed_variant) != TYPE_DICTIONARY:
		return _failure("La respuesta de GitHub no es un JSON válido.")
	return parse_release(parsed_variant as Dictionary, platform, current_version_override)


func download_file(url: String, dest_path: String, expected_sha256: String, expected_size: int = -1, progress_callback: Callable = Callable()) -> Dictionary:
	DirAccess.make_dir_recursive_absolute(dest_path.get_base_dir())
	if FileAccess.file_exists(dest_path):
		DirAccess.remove_absolute(dest_path)
	var http := HTTPRequest.new()
	http.download_file = dest_path
	http.timeout = 300.0
	http.use_threads = false
	add_child(http)
	var state := {"done": false, "result": -1, "code": 0}
	http.request_completed.connect(func(result: int, code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
		state["done"] = true
		state["result"] = result
		state["code"] = code
	)
	var request_error := http.request(url, ["User-Agent: %s" % USER_AGENT])
	if request_error != OK:
		http.queue_free()
		return _failure("No se pudo iniciar la descarga (%s)." % error_string(request_error))
	while not bool(state["done"]):
		await get_tree().process_frame
		if progress_callback.is_valid():
			progress_callback.call(http.get_downloaded_bytes(), http.get_body_size())
	http.queue_free()
	if int(state["result"]) != HTTPRequest.RESULT_SUCCESS:
		if FileAccess.file_exists(dest_path):
			DirAccess.remove_absolute(dest_path)
		return _failure("La descarga de la actualización se interrumpió.")
	if int(state["code"]) != 200:
		if FileAccess.file_exists(dest_path):
			DirAccess.remove_absolute(dest_path)
		return _failure("El servidor respondió con error HTTP %d al descargar la actualización." % int(state["code"]))
	if not FileAccess.file_exists(dest_path):
		return _failure("No se encontró el archivo descargado.")
	var actual_size := FileAccess.open(dest_path, FileAccess.READ).get_length()
	if expected_size > 0 and actual_size != expected_size:
		DirAccess.remove_absolute(dest_path)
		return _failure("El tamaño del archivo descargado no coincide con el publicado.")
	var actual_sha := FileAccess.get_sha256(dest_path).strip_edges().to_lower()
	if actual_sha != expected_sha256.strip_edges().to_lower():
		DirAccess.remove_absolute(dest_path)
		return _failure("La verificación SHA-256 del archivo descargado falló.")
	if progress_callback.is_valid():
		progress_callback.call(actual_size, actual_size)
	return {"ok": true, "error": "", "path": dest_path, "size": actual_size, "sha256": actual_sha}


static func remove_dir_recursive(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for file_name in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(file_name))
	for dir_name in DirAccess.get_directories_at(path):
		remove_dir_recursive(path.path_join(dir_name))
	DirAccess.remove_absolute(path)


static func extract_windows_update_zip(zip_path: String, dest_dir: String) -> Dictionary:
	var zip := ZIPReader.new()
	if zip.open(zip_path) != OK:
		return _failure("No se pudo abrir el ZIP de la actualización.")
	remove_dir_recursive(dest_dir)
	if DirAccess.make_dir_recursive_absolute(dest_dir) != OK and not DirAccess.dir_exists_absolute(dest_dir):
		zip.close()
		return _failure("No se pudo preparar la carpeta temporal de la actualización.")
	var expected_files: Array[String] = [WINDOWS_EXE_NAME, WINDOWS_PCK_NAME, WINDOWS_README_NAME]
	var extracted: Array[String] = []
	for file_name in expected_files:
		if not zip.file_exists(file_name):
			if file_name == WINDOWS_README_NAME:
				continue
			zip.close()
			remove_dir_recursive(dest_dir)
			return _failure("El ZIP de la actualización no contiene %s." % file_name)
		var data := zip.read_file(file_name)
		if data.size() == 0:
			zip.close()
			remove_dir_recursive(dest_dir)
			return _failure("El archivo %s del ZIP está vacío." % file_name)
		var out := FileAccess.open(dest_dir.path_join(file_name), FileAccess.WRITE)
		if out == null:
			zip.close()
			remove_dir_recursive(dest_dir)
			return _failure("No se pudo escribir %s en la carpeta temporal." % file_name)
		out.store_buffer(data)
		out.close()
		extracted.append(file_name)
	zip.close()
	return {"ok": true, "error": "", "dir": dest_dir, "files": extracted}


static func build_windows_updater_script() -> String:
	return """param(
    [int]$GamePid = 0,
    [string]$SourceDir = "",
    [string]$InstallDir = "",
    [string]$ExeName = "LosCuatroReinos.exe",
    [string]$LogPath = ""
)
$ErrorActionPreference = "Stop"
function Write-UpdateLog([string]$Message) {
    if ($LogPath -ne "") {
        try {
            $line = "[{0}] {1}" -f (Get-Date -Format "yyyy-MM-dd HH:mm:ss"), $Message
            Add-Content -LiteralPath $LogPath -Value $line -Encoding UTF8
        } catch {}
    }
}
Write-UpdateLog "Updater started."
if ($GamePid -gt 0) {
    try { Wait-Process -Id $GamePid -Timeout 90 -ErrorAction SilentlyContinue } catch {}
}
Start-Sleep -Milliseconds 600
$backupDir = Join-Path $env:TEMP ("los-cuatro-reinos-backup-" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Force -Path $backupDir | Out-Null
$files = @($ExeName, "LosCuatroReinos.pck", "LEEME.txt")
try {
    if (-not (Test-Path -LiteralPath (Join-Path $SourceDir $ExeName))) {
        throw "Source executable not found."
    }
    foreach ($f in $files) {
        $src = Join-Path $SourceDir $f
        if (Test-Path -LiteralPath $src) {
            $dest = Join-Path $InstallDir $f
            if (Test-Path -LiteralPath $dest) {
                Copy-Item -LiteralPath $dest -Destination (Join-Path $backupDir $f) -Force
            }
            Copy-Item -LiteralPath $src -Destination $dest -Force
        }
    }
    Write-UpdateLog "Files replaced."
    Start-Process -FilePath (Join-Path $InstallDir $ExeName) -WorkingDirectory $InstallDir
    Write-UpdateLog "New version launched."
} catch {
    Write-UpdateLog ("Update failed: " + $_.Exception.Message)
    foreach ($f in $files) {
        $bak = Join-Path $backupDir $f
        if (Test-Path -LiteralPath $bak) {
            try { Copy-Item -LiteralPath $bak -Destination (Join-Path $InstallDir $f) -Force } catch {}
        }
    }
    try {
        if (Test-Path -LiteralPath (Join-Path $InstallDir $ExeName)) {
            Start-Process -FilePath (Join-Path $InstallDir $ExeName) -WorkingDirectory $InstallDir
        }
    } catch {}
} finally {
    try { Remove-Item -LiteralPath $backupDir -Recurse -Force -ErrorAction SilentlyContinue } catch {}
    try { Remove-Item -LiteralPath $SourceDir -Recurse -Force -ErrorAction SilentlyContinue } catch {}
}
"""


static func write_windows_updater(script_path: String) -> Dictionary:
	DirAccess.make_dir_recursive_absolute(script_path.get_base_dir())
	var file := FileAccess.open(script_path, FileAccess.WRITE)
	if file == null:
		return _failure("No se pudo crear el script del actualizador.")
	file.store_string(build_windows_updater_script())
	file.close()
	return {"ok": true, "error": "", "path": script_path}


static func launch_windows_updater(script_path: String, source_dir: String, install_dir: String, game_pid: int, log_path: String, exe_name: String = WINDOWS_EXE_NAME) -> Dictionary:
	var args := PackedStringArray([
		"-NoProfile", "-ExecutionPolicy", "Bypass", "-WindowStyle", "Hidden", "-File", script_path,
		"-GamePid", str(game_pid), "-SourceDir", source_dir, "-InstallDir", install_dir,
		"-ExeName", exe_name, "-LogPath", log_path,
	])
	var updater_pid := OS.create_process("powershell.exe", args)
	if updater_pid <= 0:
		return _failure("No se pudo iniciar el actualizador de Windows.")
	return {"ok": true, "error": "", "updater_pid": updater_pid}


func open_android_installer(apk_path: String, fallback_url: String = "") -> Dictionary:
	var err := OS.shell_open(apk_path)
	if err == OK:
		return {"ok": true, "error": "", "mode": "installer", "message": "Instalador de Android abierto. Confirma la instalación para actualizar."}
	if fallback_url != "":
		var fallback_err := OS.shell_open(fallback_url)
		if fallback_err == OK:
			return {"ok": true, "error": "", "mode": "browser", "message": "No se pudo abrir el instalador; se abrió la página de la release en el navegador."}
	return _failure("No se pudo abrir el instalador de Android.")
