# Los Cuatro Reinos

Aventura táctica cooperativa en línea por rondas, hecha en Godot 4.8, con identidad
**medieval Dark Gothic**. Un jugador hospeda la partida y los demás se unen por IP y puerto:
cada jugador elige **raza** y **clase** para su héroe, el campo de batalla y los enemigos se
generan proceduralmente y los enemigos usan una IA simple. También conserva una **Prueba
local PVP** de dos jugadores en el mismo equipo (Azul contra Rojo, 3 unidades por bando).

El **Game Master** estilo D&D queda aplazado y anotado en `todo.md`.

La vista es un diorama pixel-art isométrico 2:1 con piezas y escenarios propios: piedra oscura,
hierro forjado, oro viejo, carmesí y ventanas góticas.

## Aventura cooperativa (en línea o local)

- **Objetivo**: el equipo de héroes derrota a todos los enemigos generados. Si caen todos los
  héroes, el equipo pierde.
- **Un héroe por jugador**: cada jugador controla únicamente a su héroe; solo puede
  seleccionar y mover sus propias unidades. Los enemigos son del bando enemigo con IA.
- **Unidades extra**: solo por **invocación** (el Mago invoca Espíritus en casillas violetas
  adyacentes; máximo 2 por dueño) o por **reclutamiento** (un héroe adyacente a un Mercenario
  sin dueño hace clic en él para reclutarlo). Invocar o reclutar gasta la acción del héroe.
  Si el jugador no quiere, no invoca ni recluta a nadie. El Mercenario sin dueño se ve atenuado,
  con marcador gris, no cuenta para las acciones del equipo y no pertenece a nadie hasta que
  se recluta; al hacer clic en él se explica cómo reclutarlo.
- **Turnos por ronda**: en la ronda de héroes cada jugador actúa con su héroe y sus unidades
  (en cualquier orden). Cuando el equipo no tiene ninguna acción posible, el turno pasa solo
  tras una breve pausa (con bloqueo de entrada y banner). Después actúa la IA enemiga y
  empieza la siguiente ronda. `FIN TURNO` / `E` permite pasar antes de tiempo.
- **Acción de unidad**: selecciona una unidad propia lista, muévela a una casilla azul y
  después ataca a un enemigo rojo si está en alcance. El Mago ve casillas violetas para
  invocar; junto a un Mercenario se resalta en verde para reclutar. Clic fuera o `Esc` en
  fase de objetivo hace esperar a la unidad.
- **Terreno procedural**: cada partida usa una semilla; el generador coloca estanque,
  adoquines, rocas, zonas de salida (héroes abajo, enemigos arriba) y un Mercenario, y
  garantiza por BFS que todos los puntos estén conectados. Los enemigos (`héroes + 1`) se
  generan con raza y clase aleatorias (Guerrero o Arquero) y usan IA simple: atacan si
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

| Clase | PV | ATQ | DEF | MOV | Alcance | Especial |
| --- | ---: | ---: | ---: | ---: | ---: | --- |
| Guerrero | 24 | 9 | 3 | 4 | 1 (cuerpo a cuerpo) | — |
| Arquero | 18 | 8 | 1 | 4 | 2 (no adyacente) | — |
| Mago | 14 | 7 | 0 | 4 | 1–2 (magia) | Invocar Espíritu (10 PV, 5 ATQ, 1 DEF, 4 MOV, alcance 1; máx. 2) |

Mercenario reclutable: 16 PV, 7 ATQ, 2 DEF, 4 MOV, alcance 1. Los modificadores de raza se
suman a la clase; el daño de un ataque básico es `max(1, ATQ − DEF)`.

## Prueba local PVP (modo clásico)

- Dos equipos, Azul y Rojo, se alternan en el mismo equipo. Cada uno empieza con 2 Guerreros
  y 1 Arquero (sin IA).
- Cada unidad puede moverse y luego atacar, o atacar sin moverse, una vez por turno.
- El turno pasa solo cuando el equipo activo no tiene ninguna acción posible; `FIN TURNO` o
  `E` permite pasar antes. Si ningún bando puede actuar se pide pulsar `FIN TURNO`.

## En línea (LAN o Internet)

1. El anfitrión pulsa `CREAR PARTIDA (ANFITRIÓN)`; se abre la sala y se muestra su IP local y
   el puerto (por defecto UDP `7777`).
2. Los demás escriben la IP y el puerto del anfitrión y pulsan `UNIRSE`.
3. En la sala cada jugador cicla `RAZA` y `CLASE` con los botones; los cambios se comparten
   al instante. El anfitrión pulsa `INICIAR AVENTURA` (hasta 4 héroes).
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
| Seleccionar unidad propia / mover / atacar / invocar / reclutar | Clic izquierdo |
| Esperar (en fase de objetivo) o cancelar selección | `Esc` |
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
```

## Estructura

- `scripts/tactics_game.gd`: reglas puras tácticas: mapa, movimiento BFS, combate, turnos,
  victoria y consultas de acciones (`team_has_actions`, `unit_has_action`).
- `scripts/tactics_unit.gd`: datos de una unidad (clase, raza, dueño, tipo, etiqueta).
- `scripts/adventure_data.gd`: razas, clases, Espíritu y Mercenario con sus estadísticas.
- `scripts/battlefield_generator.gd`: generador procedural determinista con conectividad BFS.
- `scripts/adventure_game.gd`: reglas de aventura (`AdventureGame extends TacticsGame`):
  héroes, enemigos, invocación, reclutamiento, victoria/derrota y snapshot/apply_snapshot.
- `scripts/enemy_ai.gd`: IA enemiga simple.
- `scripts/online_session.gd`: sesión ENet host/cliente con RPC de lobby, intenciones y snapshots.
- `scripts/unit_art.gd`: carga de sprites pixel-art de unidades.
- `scripts/board_view.gd`: diorama isométrico 2:1 Dark Gothic (ventanas lancetadas de fondo,
  sillería con arcos ciegos, cementerio, adoquines, foso, monolitos), resaltados de movimiento,
  ataque, selección, invocación (violeta) y reclutamiento (verde), barras de vida y feedback.
- `scripts/game_style.gd`: paleta Dark Gothic, fuentes OFL, skin 9-patch y estilos del HUD,
  menús y campos de texto.
- `scripts/settings_store.gd`: carga/guardado JSON versionado y seguro de los ajustes.
- `scripts/tactics_main.gd`: menú, sala de espera, flujo PVP local, flujo de aventura local y
  en línea, turno de IA, audio, pausa, resultado, ajustes y HUD.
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

- `test_tactics.gd`: 618 comprobaciones, 0 fallos (reglas PVP y auto-pase, razas/clases, generador procedural con conectividad, invocación y reclutamiento, IA simple, snapshot, PVP local, aventura local con Mago y ronda enemiga, economía de acciones con Mercenario sin dueño, fin de turno automático y manual en rondas avanzadas, lobby local y hosting, ajustes, audio, picking, identidad gótica).
- `test_multiplayer.gd` + `net_client.gd`: integración en línea host + cliente headless (25 + 28 comprobaciones, 0 fallos): lobby, elección de raza/clase por RPC, inicio, propiedad de unidades, intentos de invocar/mover, IA enemiga y ronda 2 sincronizada, cierre del anfitrión y vuelta al menú.
- `--check-only` en todos los scripts, importación headless y escena headless sin errores.
- `asset_report.py` (skill create-game-assets): 17/17 texturas de UI con alfa real y paleta ≤ 96 colores.
- Revisión visual en ventana real del menú, sala de espera, aventura local y PVP local.

## Pendiente de prueba manual

- Partidas en línea entre dos equipos físicos en LAN/Internet (incluido reenvío de puerto UDP).
- Partidas completas PVP y de aventura con ratón y teclado, escuchando música y efectos.
- Valorar equilibrio de razas/clases, dificultad de la IA y escalado en pantalla completa.
