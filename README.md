# Los Cuatro Reinos

Aventura táctica cooperativa en línea por rondas, hecha en Godot 4.8, con identidad
**medieval Dark Gothic**. Un jugador hospeda la partida y los demás se unen por IP y puerto:
cada jugador elige **raza** y **clase** para su héroe, el campo de batalla y los enemigos se
generan proceduralmente y los enemigos usan una IA simple. La demo es un duelo **2v2**: tu
héroe y un compañero contra dos enemigos; con 1 jugador local el compañero lo controla la IA,
con 2 jugadores locales se maneja en la misma PC, y en línea cada jugador humano lleva su
héroe (si el anfitrión inicia solo, se añade un compañero IA). También conserva una **Prueba
local PVP** de dos jugadores en el mismo equipo (Azul contra Rojo, 3 unidades por bando).

El **Game Master** estilo D&D queda aplazado y anotado en `todo.md`.

La vista es un diorama pixel-art isométrico 2:1 con piezas y escenarios propios: piedra oscura,
hierro forjado, oro viejo, carmesí y ventanas góticas.

## Aventura cooperativa (en línea o local)

- **Objetivo (2v2)**: el equipo de héroes (tu héroe + tu compañero) derrota a los 2 enemigos
  generados. Si caen todos los héroes (incluido el compañero IA), el equipo pierde.
- **Compañero**: en `AVENTURA LOCAL` con `JUGADORES LOCALES: 1` el segundo héroe es un
  **compañero IA** (por defecto Elfo Arquero, configurable en la sala); actúa solo tras el
  turno del jugador humano con la misma IA simple. Con `JUGADORES LOCALES: 2` ambos héroes se
  manejan en la misma PC (jugador 1 y jugador 2 comparten turno de héroes). En línea con un
  solo anfitrión se añade un compañero IA (Elfo Arquero) para mantener el 2v2.
- **Un héroe por jugador**: cada jugador controla únicamente a su héroe; solo puede
  seleccionar y mover sus propias unidades. Los enemigos son del bando enemigo con IA.
- **Habilidades de clase**: cada clase tiene una habilidad propia que gasta la acción del
  turno (igual que atacar; una acción por turno): **Guerrero — Segundo aliento** (recupera
  6 PV; no disponible a PV completo), **Arquero — Disparo certero** (ataque a alcance 2 con
  +2 de daño que ignora DEF) y **Mago — Invocar Espíritu** (invoca un Espíritu en casilla
  adyacente libre; máx. 2 por dueño; 10 PV, 5 ATQ, 1 DEF, 4 MOV, alcance 1, unidad propia del
  jugador). Las habilidades se eligen en `HABILIDADES` dentro del menú de la unidad; las que
  necesitan objetivo resaltan enemigos (rojo) o casillas (violeta). No hay reclutamiento en
  batalla: queda para fuera de combate (ver `todo.md`).
- **Turnos por ronda**: en la ronda de héroes cada jugador actúa con su héroe y sus
  invocaciones (en cualquier orden). Cuando la parte humana no tiene ninguna acción posible,
  actúa el compañero IA (si existe) y después la IA enemiga, con una breve pausa y bloqueo de
  entrada; luego empieza la siguiente ronda. `FIN TURNO` / `E` permite pasar antes de tiempo.
- **Puntos de movimiento gastables**: cada unidad tiene `MOV` puntos de movimiento por ronda
  (cada casilla recorrida cuesta 1). Puedes moverte en varios tramos: por ejemplo, con 4
  puntos puedes moverte 2 casillas, atacar y luego usar los 2 puntos restantes para seguir
  moviéndote; también puedes moverte, atacar y volver a moverte en el mismo turno. La unidad
  solo se agota cuando gasta todos sus puntos y no le queda acción, o al pulsar `ESPERAR`.
  Atacar o usar una habilidad es una acción aparte que se puede usar una vez por turno; no
  consume puntos de movimiento, solo marca la acción como usada.
- **Menú de acciones**: al hacer clic en una unidad propia se abre un menú pequeño junto a
  ella con `MOVER (n)` (muestra los puntos restantes), `ATACAR` (si hay enemigos al alcance),
  `HABILIDADES` (abre la lista de habilidades de la clase con su descripción; se desactiva si
  ya usaste la acción), `ESPERAR` y `CANCELAR`. Al elegir una acción se resaltan las casillas
  válidas (azul mover, rojo atacar, violeta invocar); `Esc` vuelve al menú y `Esc` de nuevo o
  `CANCELAR` cierra la selección. Tras moverte, atacar o usar una habilidad, si a la unidad le
  quedan puntos o acción, el menú se reabre para seguir.
- **Terreno procedural**: cada partida usa una semilla; el generador coloca estanque,
  adoquines, rocas y zonas de salida (héroes abajo, enemigos arriba), y garantiza por BFS que
  todos los puntos estén conectados. Los enemigos (2 en el 2v2; uno por héroe si hay más de
  2) se generan con raza y clase aleatorias (Guerrero o Arquero) y usan IA simple: atacan si
  pueden; si no, se mueven a una casilla desde la que atacar; si no, se acercan.
- **Fin del turno automático**: también se aplica en la Prueba local PVP (para Azul y Rojo).

### Razas

| Raza | Efecto |
| --- | --- |
| Humano | +2 PV, +1 ATQ |
| Elfo | +2 ATQ, −2 PV |
| Enano | +4 PV, +1 DEF, −1 MOV |
| Orco | +2 PV, +2 ATQ, −1 DEF |

### Clases

| Clase | PV | ATQ | DEF | MOV | Alcance | Habilidad (gasta la acción) |
| --- | ---: | ---: | ---: | ---: | ---: | --- |
| Guerrero | 24 | 9 | 3 | 4 | 1 (cuerpo a cuerpo) | Segundo aliento: recupera 6 PV |
| Arquero | 18 | 8 | 1 | 4 | 2 (no adyacente) | Disparo certero: ataque a alcance 2 con +2 de daño e ignora DEF |
| Mago | 14 | 7 | 0 | 4 | 1–2 (magia) | Invocar Espíritu (10 PV, 5 ATQ, 1 DEF, 4 MOV, alcance 1; máx. 2) |

Los modificadores de raza se suman a la clase; el daño de un ataque básico es
`max(1, ATQ − DEF)`. El Mercenario (16 PV, 7 ATQ, 2 DEF, 4 MOV, alcance 1) queda reservado
para reclutamiento fuera de batalla (ver `todo.md`), no aparece en el campo.

## Prueba local PVP (modo clásico)

- Dos equipos, Azul y Rojo, se alternan en el mismo equipo. Cada uno empieza con 2 Guerreros
  y 1 Arquero (sin IA).
- Mantiene la regla clásica: cada unidad puede moverse una vez (hasta su MOV) y luego atacar,
  o atacar sin moverse, una vez por turno. No usa menú de acciones ni puntos gastables.
- El turno pasa solo cuando el equipo activo no tiene ninguna acción posible; `FIN TURNO` o
  `E` permite pasar antes. Si ningún bando puede actuar se pide pulsar `FIN TURNO`.

## En línea (LAN o Internet)

1. El anfitrión pulsa `CREAR PARTIDA (ANFITRIÓN)`; se abre la sala y se muestra su IP local y
   el puerto (por defecto UDP `7777`).
2. Los demás escriben la IP y el puerto del anfitrión y pulsan `UNIRSE`.
3. En la sala cada jugador cicla `RAZA` y `CLASE` con los botones; los cambios se comparten
   al instante. El anfitrión pulsa `INICIAR AVENTURA` (hasta 4 héroes; con 2 humanos es 2v2,
   con 1 humano se añade un compañero IA para el 2v2).
   En `AVENTURA LOCAL` la sala muestra `JUGADORES LOCALES: 1` (el segundo héroe lo controla
   la IA) o `2` (dos jugadores en la misma PC) y selectores de raza y clase para ambos héroes.
4. Para jugar por Internet hay que permitir el puerto UDP elegido en el router/firewall del
   anfitrión (reenvío de puerto); en la misma red local basta la IP local que muestra la sala.
5. Si el anfitrión sale o cierra la partida, los clientes vuelven al menú con un aviso. Si un
   jugador se desconecta a mitad de partida, sus unidades quedan inactivas.

El anfitrión es el servidor autoritativo: valida las intenciones de los clientes y les envía
el estado completo (snapshot) tras cada acción, con evento para animaciones y sonido, registro
y bloqueo durante el turno enemigo. `AVENTURA LOCAL · 1 JUGADOR` permite probar la aventura sin
red con un solo héroe.

## Controles

| Acción | Control |
| --- | --- |
| Seleccionar unidad propia (abre el menú de acciones) | Clic izquierdo |
| Elegir acción en el menú (Mover / Atacar / Habilidades / Esperar / Cancelar) | Clic en el botón |
| Elegir habilidad de la clase (lista de Habilidades) | Clic en el botón |
| Elegir casilla azul (mover), roja (atacar) o violeta (invocar) | Clic izquierdo |
| Volver al menú / cancelar selección | `Esc` |
| Pausa | `Esc` sin selección o botón `MENÚ` |
| Fin del turno | Automático si no quedan acciones; botón `FIN TURNO` o `E` para pasar antes |
| Reiniciar / nueva aventura | Botón `REINICIAR` o `N` (solo anfitrión en línea) |
| Girar tablero | Botón `GIRAR` o `F` |
| Silenciar / activar audio | `M` |
| Pantalla completa | `F11` |
| Ajustes | Botón `AJUSTES` en el menú o la pausa |
| Salir de la sala / del menú principal | `Esc` |

## Cómo ejecutarlo

```powershell
$godot = 'D:\Godot\Godot_v4.8-stable_win64_console.exe'
$proj  = 'D:\Godot\LosCuatroReinos'

# Importar recursos
& $godot --headless --path $proj --editor --quit

# Jugar con ventana
& 'D:\Godot\Godot_v4.8-stable_win64.exe' --path $proj

# Regenerar la skin de UI gótica (opcional)
python tools/generate_gothic_ui.py

# Tests headless (reglas, identidad y flujos)
& $godot --headless --path $proj --script res://tests/test_tactics.gd

# Test de integración en línea (lanza un cliente headless hijo)
& $godot --headless --path $proj --script res://tests/test_multiplayer.gd

# Exportar para Windows (requiere plantillas de exportación 4.8)
& $godot --headless --path $proj --export-release "Windows Desktop" build/windows/LosCuatroReinos.exe

# Exportar APK de Android (requiere Android SDK + plantillas 4.8; build debug)
& $godot --headless --path $proj --export-debug "Android" build/android/LosCuatroReinos-debug.apk
```

Los presets de exportación están en `export_presets.cfg`. Las compilaciones publicadas
(Windows x64 y Android arm64) están en las
[releases del repositorio](https://github.com/Enddox/los-cuatro-reinos/releases).

## Estructura

- `scripts/tactics_game.gd`: reglas puras tácticas: mapa, movimiento BFS, combate, turnos,
  victoria y consultas de acciones (`team_has_actions`, `unit_has_action`).
- `scripts/tactics_unit.gd`: datos de una unidad (clase, raza, dueño, tipo, etiqueta).
- `scripts/adventure_data.gd`: razas, clases, habilidades de clase (Segundo aliento, Disparo
  certero, Invocar Espíritu), Espíritu y Mercenario con sus estadísticas.
- `scripts/battlefield_generator.gd`: generador procedural determinista con conectividad BFS.
- `scripts/adventure_game.gd`: reglas de aventura (`AdventureGame extends TacticsGame`):
  héroes (jugadores y compañero IA), enemigos, puntos de movimiento gastables, habilidades de
  clase e invocación, acciones por lado humano/IA, victoria/derrota y snapshot/apply_snapshot.
- `scripts/enemy_ai.gd`: IA enemiga simple.
- `scripts/online_session.gd`: sesión ENet host/cliente con RPC de lobby, intenciones y snapshots.
- `scripts/unit_art.gd`: carga de sprites pixel-art de unidades.
- `scripts/board_view.gd`: diorama isométrico 2:1 Dark Gothic (ventanas lancetadas de fondo,
  sillería con arcos ciegos, cementerio, adoquines, foso, monolitos), resaltados de movimiento,
  ataque, selección, invocación (violeta) y reclutamiento (verde), barras de vida y feedback.
- `scripts/game_style.gd`: paleta Dark Gothic, fuentes OFL, skin 9-patch y estilos del HUD,
  menús y campos de texto.
- `scripts/settings_store.gd`: carga/guardado JSON versionado y seguro de los ajustes.
- `scripts/tactics_main.gd`: menú, sala de espera (1 o 2 jugadores locales, compañero IA),
  menú contextual de acciones junto a la unidad y submenú de habilidades de clase, flujo PVP
  local, flujo de aventura local y en línea, fases de IA aliada/enemiga, audio, pausa,
  resultado, ajustes y HUD.
- `scenes/main.tscn`: escena raíz de 1280×720.
- `assets/units/*.png`: sprites pixel-art originales de Guerrero, Arquero y Mago para Azul y Rojo (24×24, escalados ×3).
- `assets/ui/*.png`: skin 9-patch original (paneles, botones, ribbon, sliders, divisor) generada por `tools/generate_gothic_ui.py`.
- `assets/fonts/*`: Pirata One, Grenze Gotisch y Crimson Text bajo SIL Open Font License 1.1 (licencias `OFL-*.txt` incluidas).
- `assets/audio/*.wav`: tema original en bucle y efectos de sonido generados localmente.
- `tools/generate_unit_sprites.py`: generador local de sprites con Pillow.
- `tools/generate_gothic_ui.py`: generador determinista de la skin de UI gótica con Pillow.
- `tools/generate_audio.py`: generador local del tema y los SFX con Python estándar.
- `docs/art-direction-brief.md` y `assets/asset-manifest.json`: dirección de arte y procedencia de assets.
- `todo.md`: pendientes acordados, incluido el diseño del Game Master.
- `tests/test_tactics.gd`: pruebas headless de reglas, aventura, IA, procedural, red básica, audio, animaciones, picking isométrico, identidad visual y flujos de interfaz.
- `tests/test_multiplayer.gd` y `tests/net_client.gd`: integración en línea real con dos procesos (host + cliente headless).

## Identidad y presentación

- **Estilo**: medieval Dark Gothic. Fondo negro violáceo con ventanas góticas tenues, ascuas y suelo vino; tablero de sillería con arcos ciegos, hierba de cementerio, adoquines, foso oscuro y monolitos con cruz tallada. Sin rejilla, cian ni halo tecnológico.
- **Paleta**: piedra `#17131b`–`#57505c`, hierro `#584c46`, oro viejo `#8f6b34`–`#e7c268`, carmesí `#2c0b0f`–`#963c2e`, hueso `#e8d9be`. Alba en azul heráldico `#7fa9de`; Ocaso en carmesí `#d85a48`; invocación en violeta arcano y reclutamiento en verde.
- **Tipografía**: *Pirata One* (blackletter) para títulos y banner de turno; *Grenze Gotisch* para encabezados y botones; *Crimson Text* para reglas, pistas, registro y ajustes. Las tres son OFL 1.1 y viven en `assets/fonts/` con sus licencias.
- **UI**: paneles y botones con skin 9-patch de piedra, oro y remaches; botón primario carmesí; resaltados de movimiento azul estandarte, ataque carmesí y selección dorada; banner de turno sobre ribbon oscuro con puntas de golondrina.
- **Reinos**: Azul es el Reino del Alba y Rojo el Reino del Ocaso en la Prueba local PVP; en aventura los bandos son Héroes (azul) y Enemigos (rojo).
- **Audio**: tema de 16 compases a 100 BPM con flauta, laúd, bajo y percusión; efectos para seleccionar, mover, disparar, golpear, derrota, cambio de turno y victoria. La música se reproduce en bucle, baja al pausar y se puede silenciar con `M`.
- **Feedback**: las unidades saltan al moverse; los ataques muestran daño flotante sobre la barra de vida, partículas doradas/carmesí, destello en la casilla, flash en la unidad y sacudida corta del tablero.
- **Arte**: regenerar sprites con `python tools/generate_unit_sprites.py`; regenerar la skin gótica con `python tools/generate_gothic_ui.py`; regenerar audio con `python tools/generate_audio.py`.

## Ajustes

El botón `AJUSTES` del menú principal o de la pausa abre un panel con cuatro pestañas. Los cambios se guardan en `user://settings.json` con escritura segura y copia `.bak`, y se aplican al instante.

| Pestaña | Opciones |
| --- | --- |
| Audio | Volumen general, música, efectos y silenciar todo (`M`) |
| Vídeo | Pantalla completa (`F11`) y V-Sync |
| Juego | Sacudida de pantalla (0–100 %) y reducir destellos |
| Controles | Reasignar `Fin del turno`, `Girar tablero`, `Nueva partida`, `Silenciar audio` y `Pantalla completa`; si una tecla ya está usada, se intercambian |

`RESTABLECER` devuelve todos los ajustes y teclas a los valores de fábrica. Clic, `Esc` y `Enter`/`Espacio` quedan fijos para mover, atacar, pausar y confirmar.

## Validación

- `test_tactics.gd`: 746 comprobaciones, 0 fallos (reglas PVP y auto-pase, razas/clases, generador procedural 2v2 con conectividad, IA simple, snapshot con puntos de movimiento y estado de habilidad, PVP local, aventura local con Mago, compañero IA y ronda enemiga, modo local de 2 jugadores en la misma PC, 2v2 sin reclutamiento en batalla, puntos de movimiento gastables en varios tramos con ataque intermedio, menú contextual de acciones y submenú Habilidades con Segundo aliento, Disparo certero e Invocar Espíritu, lobby local y hosting, ajustes, audio, picking, identidad gótica).
- `test_multiplayer.gd` + `net_client.gd`: integración en línea host + cliente headless (27 + 39 comprobaciones, 0 fallos): lobby, elección de raza/clase por RPC, inicio, propiedad de unidades, menú de acciones y submenú Habilidades en cliente, Invocar Espíritu con puntos restantes, mover gastando puntos, esperar, IA enemiga y ronda 2 sincronizada con puntos restaurados, cierre del anfitrión y vuelta al menú.
- `--check-only` en todos los scripts, importación headless y escena headless sin errores.
- `asset_report.py` (skill create-game-assets): 17/17 texturas de UI con alfa real y paleta ≤ 96 colores.
- Revisión visual en ventana real del menú, sala de espera, aventura local y PVP local.

## Pendiente de prueba manual

- Partidas en línea entre dos equipos físicos en LAN/Internet (incluido reenvío de puerto UDP).
- Partidas completas PVP y de aventura con ratón y teclado, escuchando música y efectos.
- Valorar equilibrio de razas/clases, dificultad de la IA y escalado en pantalla completa.
