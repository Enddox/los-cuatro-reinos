# AGENTS.md — Los Cuatro Reinos

## Qué es este proyecto

Táctica cooperativa medieval **Dark Gothic** hecha en **Godot 4.8** con GDScript. La demo es un duelo por turnos entre héroes (cada uno con raza y clase) y enemigos controlados por IA, con campo procedural y juego en línea por ENet (anfitrión autoritativo) o local. En local con 1 jugador la aventura empieza como **1v1** por defecto y la sala permite añadir bots aliados y enemigos extra; en línea es **2v2** (hasta 4 héroes, con compañero IA si el anfitrión inicia solo), con salas guardadas locales por código `REINOS-…` o IP:puerto y apertura automática de puerto por UPnP cuando el router lo permite. La aventura usa **turnos individuales ordenados por iniciativa** (`INIC`), puntos de movimiento gastables y habilidades de clase. También conserva una **Prueba local PVP** clásica por equipos.

El rol de **Game Master** estilo D&D y el reclutamiento fuera de batalla están aplazados en `todo.md`.

- Documentación: `README.md`, `todo.md`, `docs/` (GDD, ADR, QA, arte, especificaciones históricas y web estática) y `changelogs/` (historial publicado).
- Web de documentación (GitHub Pages): https://enddox.github.io/los-cuatro-reinos/
- Repositorio: https://github.com/Enddox/los-cuatro-reinos (público).
- Releases: https://github.com/Enddox/los-cuatro-reinos/releases

## Estructura

| Ruta | Propósito |
|---|---|
| `project.godot` | Configuración de Godot 4.8 (viewport 1280×720, renderer GL Compatibility) |
| `scenes/main.tscn` | Escena raíz |
| `scripts/tactics_game.gd` | Reglas PVP puras: mapa, movimiento BFS, combate, turnos por equipo |
| `scripts/tactics_unit.gd` | Unidad: clase, raza, dueño, tipo, etiqueta, `initiative`, `move_left`, `attacked` |
| `scripts/adventure_data.gd` | Razas, clases, modificadores, `INIC`, habilidades e invocaciones |
| `scripts/update_service.gd` | Actualizador GitHub Releases: versiones, descarga SHA-256, ZIP, script Windows y Android |
| `scripts/adventure_game.gd` | Aventura: héroes, enemigos, cola de iniciativa, suma de invocaciones, snapshot |
| `scripts/enemy_ai.gd` | IA simple para enemigos y compañero |
| `scripts/battlefield_generator.gd` | Generador procedural determinista con conectividad BFS |
| `scripts/online_session.gd` | RPCs ENet de lobby, intenciones y snapshots |
| `scripts/room_code.gd` | Códigos de sala `REINOS-XXXX-XXXX-XXXX` (IPv4 + puerto + CRC-8) y parseo de `IP:puerto` |
| `scripts/saved_rooms_store.gd` | Salas guardadas locales en `user://saved_rooms.json` (JSON versionado y atómico) |
| `scripts/port_mapper.gd` | Apertura/cierre del puerto UDP por UPnP con la clase `UPNP` de Godot |
| `scripts/tactics_main.gd` | Menú, lobby, HUD, menú de acciones, flujo de turnos, ajustes y online |
| `scripts/board_view.gd` | Tablero isométrico Dark Gothic, resaltados, animaciones y feedback |
| `scripts/game_style.gd` | Paleta, fuente del sistema por defecto y skin 9-patch de piedra/oro/carmesí |
| `tests/test_tactics.gd` | Suite headless principal (reglas, aventura, UI, ajustes, identidad) |
| `tests/test_multiplayer.gd` + `tests/net_client.gd` | Integración en línea host + cliente headless |
| `tests/test_update.gd` + `tests/update_fixture_server.py` | Pruebas del actualizador: release, SHA-256, ZIP, script Windows y flujo UI |
| `export_presets.cfg` | Presets Windows Desktop y Android; versión Android en `version/name` y `version/code` |
| `changelogs/` | Un registro por versión publicada |
| `docs/GDD.md` | GDD vigente de la demo (fuente Markdown de la web) |
| `docs/adr/` | Decisiones de diseño numeradas (ADR, fuente Markdown) |
| `docs/qa-playtest.md` | QA: checklist manual, reportes del equipo y verificación vigente |
| `docs/index.html`, `docs/adr/*.html`, `docs/gdd.html`, `docs/qa.html`, `docs/roadmap.html`, `docs/changelogs/`, `docs/releases.html`, `docs/search.html` | HTML generado y versionado de la web de documentación |
| `docs/assets/` | CSS, JS (nav, releases en vivo, buscador), logo SVG e índice de búsqueda generado |
| `tools/build_docs.py` | Generador/validador estático de la web (solo Python estándar) |
| `.github/workflows/docs-pages.yml` | CI que valida la web con `--check` en PRs y pushes |

## Comandos

```powershell
$godot = 'D:\Godot\Godot_v4.8-stable_win64_console.exe'
$proj  = 'D:\Godot\LosCuatroReinos'

# Tests de reglas y flujos
& $godot --headless --path $proj --script res://tests/test_tactics.gd

# Integración en línea (usar redirección de stdout/stderr a archivo)
& $godot --headless --path $proj --script res://tests/test_multiplayer.gd

# Revisión de sintaxis GDScript
& $godot --headless --path $proj --check-only --script res://scripts/tactics_main.gd

# Jugar con ventana
& 'D:\Godot\Godot_v4.8-stable_win64.exe' --path $proj

# Exportar Windows
& $godot --headless --path $proj --export-release "Windows Desktop" "build/windows/LosCuatroReinos.exe"

# Exportar APK Android (requiere SDK y JDK configurados)
& $godot --headless --path $proj --export-debug "Android" "build/android/LosCuatroReinos-debug.apk"

# Regenerar la web de documentación en docs/
python tools/build_docs.py

# Validar HTML generado, versión y enlaces internos (CI)
python tools/build_docs.py --check
```

## Reglas críticas

1. **Motor y lenguaje**: Godot 4.8 y GDScript. No agregar plugins, librerías ni dependencias externas sin pedirlo.
2. **Pruebas frescas antes de cerrar**: ejecutar `test_tactics.gd`, `test_multiplayer.gd` y `--check-only` sobre los scripts tocados. Si cambia UI o arte, revisar además en ventana real. No afirmar que algo pasa sin la salida de esta sesión.
3. **Sin regresiones en PVP clásico**: `PRUEBA LOCAL · PVP` mantiene turnos por equipo, sin menú de acciones, sin puntos gastables ni iniciativa. Los cambios de aventura no deben tocar ese contrato.
4. **Aventura por unidad**: cada héroe, enemigo, compañero IA e invocación tiene `initiative`; el orden se reconstruye cada ronda por `INIC` descendente (empates: azul antes que rojo y luego id). Terminar una unidad solo avanza a la siguiente unidad de la cola. Las invocaciones se insertan con su propia `INIC` y actúan en un turno separado.
5. **Online autoritativo**: el anfitrión valida todo. Un cliente solo puede ordenar sus propias unidades y solo cuando la unidad activa es suya. El snapshot incluye ronda, unidad activa, cola de turnos, `INIC`, puntos de movimiento y estado de acción. Cualquier campo nuevo debe viajar en `to_snapshot()`/`apply_snapshot()`.
6. **Identidad Dark Gothic**: la UI, el tablero y los assets deben seguir la paleta de piedra oscura, oro viejo y carmesí; sin cian, rejilla tecnológica ni estética sci-fi. La interfaz usa la fuente del sistema por defecto (`SystemFont`); los archivos OFL de `assets/fonts/` se conservan sin uso activo.
6b. **Reglas de combate**: todas las distancias y el movimiento usan Chebyshev (8 direcciones, diagonal cuesta 1); el Arquero tiene alcance 1–3. En aventura, `ATACAR` es objetivo manual: muestra todas las casillas dentro del alcance y permite golpear enemigos, aliados (fuego amistoso) o casillas vacías. PVP clásico mantiene objetivos enemigos. La IA usa pathfinding BFS alrededor de obstáculos. En la aventura local, 1 jugador empieza **1v1** (0 bots aliados, 1 enemigo) y la sala permite configurar `BOTS ALIADOS` (hasta 4 héroes en total) y `ENEMIGOS` (1–6); con 2 jugadores locales el defecto es 2v2 y el reinicio conserva la configuración. El modo en línea mantiene 2v2 y el compañero IA si el anfitrión inicia solo.
6b-bis. **Salas guardadas y código en línea**: la conexión directa por IP y puerto se conserva; `SALAS GUARDADAS` persiste en `user://saved_rooms.json` y acepta códigos `REINOS-XXXX-XXXX-XXXX` (IPv4 + puerto + CRC-8, solo IPv4) o `IP:puerto`. El código no es secreto y no hay servidor central ni descubrimiento público. Al crear partida el anfitrión intenta mapear el puerto UDP con UPnP (`PortMapper`); si falla, avisa de abrir el puerto en el router y el código usa la IP local. El mapeo se cierra al salir de la sala, volver al menú o cerrar el juego; los tests no abren puertos reales y usan `_upnp_result_override`.
6c. **Documentación y web**: la web pública es https://enddox.github.io/los-cuatro-reinos/ y se publica con GitHub Pages desde `main` / `docs`. Las fuentes son Markdown versionado (`docs/GDD.md`, `docs/adr/*.md`, `docs/qa-playtest.md`, `todo.md`, `changelogs/game/*.md`); el HTML de `docs/` es generado y no se edita a mano: se cambia el Markdown, se ejecuta `python tools/build_docs.py` y se commitea junto con las fuentes en un PR. Al fusionar en `main`, GitHub Pages republica `docs/` automáticamente sin tocar la configuración de Pages. La página de versiones/releases consulta la API pública de GitHub en vivo (con listado estático de respaldo), así que las releases, notas y assets nuevos aparecen sin regenerar la web; los changelogs locales y la versión de la portada sí requieren `python tools/build_docs.py` y que la última versión del changelog coincida con `project.godot`. `python tools/build_docs.py --check` debe pasar en cada PR que toque docs, changelogs, `todo.md`, `README.md`, `project.godot` o el generador: el CI lo ejecuta y bloquea el PR si el HTML está desactualizado o hay enlaces/anclas internos rotos. Si cambia el comportamiento del juego, actualizar el GDD, QA y las decisiones que correspondan; una decisión nueva se registra como ADR en `docs/adr/` y se enlaza desde el GDD. No agregar dependencias externas al generador (solo Python estándar). El archivo `docs/.nojekyll` debe permanecer en `docs/`; `docs/.gdignore` evita que Godot importe la web estática y también debe conservarse. Toda convención, comando o flujo de trabajo nuevo debe quedar documentado en `AGENTS.md` en el mismo PR.
7. **Diseño aplazado**: no implementar el Game Master ni el reclutamiento en batalla sin que el usuario lo pida; mantener las notas en `todo.md`. El Mercenario sigue reservado para fuera de combate.
8. **Git primero**: antes de editar, revisar `git status` y respetar trabajo local. Para revertir, comparar o integrar, usar git; no reescribir archivos a ciegas.
9. **Prosa**: **todo texto** que se publique o se muestre en la web se redacta y se revisa con `@humanizer` antes de publicar (GDD, ADR, QA, README, AGENTS, changelogs, notas de release, LEEME, portada y copy de la web): claro, directo, sin relleno, sin frases de marketing ni tono de asistente.

## Versionado y releases

- La versión publicada se refleja en `project.godot` (`application/config/version`), en
  `export_presets.cfg` (`version/name="X.Y.Z"` y `version/code` entero creciente) y en el tag
  `vX.Y.Z`; las tres deben coincidir. El historial vive en `changelogs/`.
- Un arreglo o cambio publicado avanza la versión de parche (`v0.1.2`, `v0.1.3`, …); una funcionalidad nueva puede avanzar minor (`v0.2.0`). **Nunca se reemplaza un release ya publicado**: si hay que corregir, se publica una versión nueva.
- Assets por release:
  - Windows: `LosCuatroReinos-X.Y.Z-windows-x64.zip` con `LosCuatroReinos.exe`, `LosCuatroReinos.pck` y `LEEME.txt` actualizado.
  - Android: `LosCuatroReinos-X.Y.Z-android-arm64-debug.apk`, firmado en modo debug.
- Antes de publicar: exportar, abrir el `.exe` exportado y comprobar que la ventana responde; verificar el APK con `aapt2 dump badging` y `apksigner verify` (incluido `REQUEST_INSTALL_PACKAGES`); calcular SHA-256 de ambos assets e incluir las líneas `SHA-256  nombre-del-archivo` en las notas de la release (el actualizador las usa como respaldo si GitHub no devuelve `digest`); comprobar que las URLs de descarga respondan `HTTP 200`. Ejecutar también `tests/test_update.gd` cuando el cambio afecte al actualizador, la versión o el empaquetado.
- Notas de release: incluir solo los cambios de esa versión, descarga/actualización básica, verificación, SHA-256 y limitaciones conocidas. Usar `gh release create vX.Y.Z ... --notes-file ...`. **Solo lo que cambió en esta versión**: no escribir "sin cambios en…" ni "no cambia…", no repetir features o cambios de versiones anteriores (salvo que en esta versión se haya modificado algo relacionado), y no añadir secciones acumuladas tipo "Qué incluye esta demo" (para el estado general está el README). Generar las notas en UTF-8 sin BOM y no reescribirlas con `Get-Content -Raw` + `Set-Content -Encoding UTF8` en PowerShell (interpreta UTF-8 como ANSI y produce doble codificación en acentos y guiones largos): usar Python o `[IO.File]::ReadAllText/WriteAllText` con UTF-8 sin BOM. Después de publicar o editar, verificar el cuerpo con `gh release view vX.Y.Z --json body` y confirmar que no contiene secuencias de doble codificación (caracteres `U+00C3`, `U+00E2` o `U+00C2` aislados).
- Changelogs: crear `changelogs/game/vX.Y.Z.md` con fecha, componente, versión, cambios y verificación; actualizar la tabla de `changelogs/README.md`. Un changelog solo menciona lo que cambió en esa versión: nada de "sin cambios en…", "no cambia…" ni recaps de features/cambios de versiones pasadas. Todos los archivos de texto del repo y de las releases se guardan en UTF-8 sin BOM.
- Cuerpos multilínea de issues, PRs y notas de release: escribirlos en un archivo UTF-8 sin BOM y pasarlos con `--body-file` o `--notes-file` (o con Python). No usar `\n` dentro de cadenas de PowerShell para simular saltos de línea: PowerShell no interpreta escapes de barra invertida y deja `\n` literal en el texto; para saltos en PowerShell usar acentos graves o, mejor, un archivo.

## Flujo de trabajo GitHub (issues, ramas, PRs, releases y changelogs)

El usuario autorizó este circuito completo para Los Cuatro Reinos. Cuando reporte un bug, pida un cambio o una publicación, se ejecuta de principio a fin sin pedir confirmación en cada paso. Si solo hace una pregunta o pide un diagnóstico, no se publica nada.

1. **Skills primero**: cargar las skills que apliquen antes de tocar código. Como mínimo: `test-driven-development` y `verification-before-completion` para cualquier cambio; `systematic-debugging` para bugs; `writing-plans` y `brainstorming` para cambios de diseño; `godot-gdscript`, `godot-headless-testing` y `godot-export` para código/exportación; `game-ui-ux` o `create-game-assets` para UI/arte; `security-review` si hay red o datos; `humanizer` para prosa.
2. **Issue por punto**: buscar primero si ya existe uno igual; si no, crear un issue de GitHub con contexto, comportamiento actual, comportamiento esperado, criterios de aceptación y label (`bug`, `enhancement` o `documentation`). Si hay decisiones abiertas, preguntar al usuario antes de implementar y dejar la decisión acordada como comentario en el issue.
3. **Rama**: crear una rama descriptiva desde `main` (`fix/...`, `feat/...`, `docs/...`). No pushear cambios de trabajo directo a `main`.
4. **Implementar y probar**: commits claros que referencien `#N`; incluir o actualizar pruebas unitarias/integración y documentación (`README.md`, `todo.md`) si cambia el comportamiento. Después ejecutar la verificación completa que corresponda.
5. **Pull Request**: abrir un PR a `main` con `Closes #N` por cada issue, resumen de cambios y salida de verificación. Fusionar cuando todo pase, borrar la rama y confirmar que los issues quedaron cerrados.
6. **Versión y changelog**: subir `export_presets.cfg`, crear `changelogs/game/vX.Y.Z.md`, actualizar `changelogs/README.md` y los contadores de `README.md` si cambiaron.
7. **Release**: exportar Windows y Android, verificarlos, comprimir/renombrar los assets, calcular SHA-256, redactar notas y publicar `vX.Y.Z` en GitHub. Confirmar que los assets están subidos y que las descargas responden.
8. **Cierre**: dejar el repositorio limpio (`git status`), el release enlazado en la respuesta, el hash del commit y, si corresponde, el juego abierto de nuevo.

Herramientas: MCP `github` y `gh` CLI (autenticado como `Enddox`). Usar `gh` para releases con assets y cualquier operación que el MCP no cubra. Si falta autenticación, avisar al usuario antes de continuar.
