# Los Cuatro Reinos

Aventura táctica cooperativa en línea por rondas con orden de **turno por Destreza (d20)**, hecha
en Godot 4.8, con identidad **medieval Dark Gothic**. Un jugador hospeda la partida y los demás se unen por IP y puerto:
cada jugador elige **raza** y **clase** para su héroe, el campo de batalla y los enemigos se
generan proceduralmente y los enemigos usan una IA simple. En local con 1 jugador la aventura
empieza como un **1v1** (un héroe contra un enemigo) y permite añadir bots aliados y enemigos
extra en la sala; con 2 jugadores locales se comparte la PC y el 2v2 es el valor por defecto.
En línea cada jugador humano lleva su héroe (si el anfitrión inicia solo, se añade un
compañero IA para el 2v2). Hay seis clases base de Rango 1: Guerrero, Mago, Pícaro, Arquero,
Lancer y Healer; la evolución y el Rango 2 quedan para más adelante. También conserva una **Prueba local PVP** de dos jugadores en el
mismo equipo (Azul contra Rojo, 3 unidades por bando).

El **Game Master** estilo D&D queda aplazado y anotado en `todo.md`.

La vista es un diorama pixel-art isométrico 2:1 con piezas y escenarios propios: piedra oscura,
hierro forjado, oro viejo, carmesí y ventanas góticas.

La documentación del equipo (GDD, ADR, QA, roadmap, changelogs y releases) está publicada en
**https://enddox.github.io/los-cuatro-reinos/**. Las fuentes son Markdown del repositorio y se
revisan por issue, rama y pull request; ver [Documentación y web del proyecto](#documentación-y-web-del-proyecto).

## Aventura cooperativa (en línea o local)

- **Objetivo**: el equipo de héroes (azul) derrota a todos los enemigos generados. La partida
  se pierde si no queda ningún héroe vivo (incluidos los bots aliados); las invocaciones no
  cuentan como héroes.
- **Local con 1 jugador (1v1 por defecto)**: `AVENTURA LOCAL` con `JUGADORES LOCALES: 1`
  empieza con tu héroe contra 1 enemigo y sin compañero IA. En la sala puedes subir
  `BOTS ALIADOS` de 0 a 3 (hasta 4 héroes en total) y `ENEMIGOS` de 1 a 6. El **Bot 1** usa
  los selectores de raza y clase de la segunda fila (por defecto Elfo Arquero); los bots
  adicionales usan plantillas: Enano Guerrero y Humano Mago. Los bots aliados actúan solos en
  su turno según la tirada de Destreza con la misma IA simple.
- **Local con 2 jugadores**: ambos héroes se manejan en la misma PC y cada uno actúa solo
  cuando su unidad es la activa por el orden de Destreza. Por defecto es 2v2 (0 bots y 2 enemigos);
  también admite bots aliados (hasta 2, plantillas Elfo Arquero y Enano Guerrero) y enemigos
  extra (hasta 6). Al alternar `JUGADORES LOCALES`, si los enemigos seguían en el valor por
  defecto se actualizan al nuevo valor (1 en solo, 2 con dos jugadores).
- **Reinicio y sala local**: `REINICIAR` conserva los bots aliados y la cantidad de enemigos
  configurados; volver al menú y reabrir la sala en solo restablece el 1v1. En línea con un
  solo anfitrión se añade un compañero IA (Elfo Arquero) para mantener el 2v2.
- **Un héroe por jugador**: cada jugador controla únicamente a su héroe (y a sus propias
  invocaciones cuando les toca) y solo cuando su unidad es la activa; no puede seleccionar ni
  mover unidades de otro jugador ni enemigas. Los enemigos son del bando enemigo con IA.
- **Habilidades de clase**: cada clase tiene una habilidad propia que gasta la acción del
  turno (igual que atacar; una acción por turno): **Guerrero — Segundo aliento** (recupera
  6 PV; no disponible a PV completo), **Arquero — Disparo certero** (ataque a alcance 3 con
  +2 de daño que ignora DEF) y **Mago — Invocar Espíritu** (invoca un Espíritu en casilla
  adyacente libre; máx. 2 por dueño; 10 PV, 5 ATQ, 1 DEF, 4 MOV, alcance 1, unidad propia del
  jugador). Las habilidades se eligen en `HABILIDADES` dentro del menú de la unidad; las que
  necesitan objetivo resaltan enemigos (rojo) o casillas (violeta). No hay reclutamiento en
  batalla: queda para fuera de combate (ver `todo.md`).
- **Orden de turno por Destreza (d20)**: se eliminó `INIC`. Al iniciar el combate cada
  unidad (héroes, bots aliados, enemigos e invocaciones presentes) tira `d20 + Destreza` con
  tope 20; el orden va de mayor a menor y se conserva para todas las rondas. Si hay empate,
  solo las unidades empatadas repiten la tirada hasta romperlo. Todos los modos usan unidades
  individuales intercaladas (puede actuar azul, rojo, azul…), nunca bloques por equipo. Las
  unidades de la IA resuelven su turno automáticamente con pausa. Las invocaciones tiran
  `d20 + Destreza` al aparecer y se colocan en la cola sin robar el turno actual.
- **Puntos de movimiento gastables**: cada unidad tiene `MOV` puntos de movimiento por turno
  (cada casilla recorrida cuesta 1, también en diagonal: el movimiento y todas las distancias
  usan **Chebyshev**). Puedes moverte en varios tramos: por ejemplo, con 4 puntos puedes
  moverte 2 casillas, atacar y luego usar los 2 puntos restantes para seguir moviéndote;
  también puedes moverte, atacar y volver a moverte en el mismo turno. La unidad solo se agota
  cuando gasta todos sus puntos y no le queda acción, o al pulsar `ESPERAR`.
  Atacar o usar una habilidad es una acción aparte que se puede usar una vez por turno; no
  consume puntos de movimiento, solo marca la acción como usada.
- **Unidad activa destacada**: en aventura, la casilla de la unidad a la que le toca el turno
  (héroe del jugador, bot aliado o enemigo) tiene un contorno dorado pulsante y un marcador
  dorado sobre su barra de vida, aunque no esté seleccionada. Con «reducir destellos» queda
  fijo y al terminar la partida se apaga. La Prueba local PVP también usa turnos individuales
  intercalados por Destreza, con sus reglas clásicas de acción.
- **Menú de acciones**: solo la unidad activa (cuando pertenece a un jugador humano) es
  seleccionable; al hacer clic en ella se abre un menú pequeño junto a la unidad con
  `MOVER (n)` (muestra los puntos restantes), `ATACAR` (objetivo manual: resalta todas las
  casillas dentro del alcance, con o sin enemigos), `HABILIDADES` (abre la lista de
  habilidades de la clase con su descripción; se desactiva si ya usaste la acción), `ESPERAR`
  y `CANCELAR`. `ATACAR` permite golpear a un enemigo, a un aliado (fuego amistoso) o a una
  casilla vacía; atacar una casilla vacía o a un aliado gasta la acción igual que un ataque
  normal. Al elegir una acción se resaltan las casillas válidas (azul mover, rojo atacar,
  violeta invocar); `Esc` vuelve al menú y `Esc` de nuevo o `CANCELAR` cierra la selección.
  Tras moverte, atacar o usar una habilidad, si a la unidad le quedan puntos o acción, el menú
  se reabre para seguir en su mismo turno.
- **Terreno procedural**: cada partida usa una semilla; el generador coloca estanque,
  adoquines, rocas y zonas de salida (héroes abajo, enemigos arriba), y garantiza por BFS que
  todos los puntos estén conectados. En local se generan los enemigos configurados en la sala
  (1–6; por defecto 1 en solo y 2 con dos jugadores locales); en línea se mantiene
  `max(2, héroes)`. Se generan con raza y clase aleatorias (Guerrero o Arquero) y usan IA
  simple con pathfinding BFS alrededor de rocas/agua: atacan si pueden; si no, se mueven a una
  casilla desde la que atacar; si no, se acercan por la ruta más corta en vez de quedarse
  bloqueados.
- **Fin del turno automático**: una unidad se termina sola cuando gasta todos sus puntos y su
  acción, o al pulsar `ESPERAR`; la cola de turno por Destreza avanza sola hasta la siguiente unidad.
  La Prueba local PVP mantiene su auto-pase clásico por equipo.

### Razas y atributos

Cada raza reparte 5 puntos y cada clase otros 5 solo entre Fuerza, Destreza e Inteligencia; cada héroe tiene 10 puntos fijos que no suben con el nivel. Suerte no recibe puntos de raza ni de clase: siempre empieza en 0 y solo el equipamiento podrá modificarla en una fase posterior.

| Raza | Fuerza | Destreza | Inteligencia | Suerte |
| --- | ---: | ---: | ---: | ---: |
| Humano | 2 | 1 | 2 | 0 |
| Elfo | 1 | 2 | 2 | 0 |
| Enano | 2 | 1 | 2 | 0 |
| Orco | 2 | 2 | 1 | 0 |

### Clases y estadísticas derivadas

| Clase | Fuerza | Destreza | Inteligencia | Suerte | PV base | ATQ base | DEF base | Alcance | Habilidad (gasta la acción) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| Guerrero | 2 | 1 | 2 | 0 | 24 | 9 | 3 | 1 (cuerpo a cuerpo) | Segundo aliento: recupera 6 PV |
| Arquero | 1 | 2 | 2 | 0 | 18 | 8 | 1 | 1–3 (sin punto ciego) | Disparo certero: ataque a alcance 3 con +2 de daño e ignora DEF |
| Mago | 2 | 1 | 2 | 0 | 14 | 7 | 0 | 1–2 (magia) | Invocar Espíritu (10 PV, 5 ATQ, 1 DEF, 4 MOV, alcance 1; máx. 2) |
| Pícaro | 2 | 2 | 1 | 0 | 16 | 8 | 1 | 1 (cuerpo a cuerpo) | Ataque furtivo: +3 de daño e ignora DEF |
| Lancer | 2 | 2 | 1 | 0 | 22 | 9 | 2 | 1–2 (lanza) | Estocada: ataque a alcance 2 con +2 de daño |
| Healer | 1 | 2 | 2 | 0 | 16 | 6 | 1 | 1–2 (apoyo) | Plegaria: cura 5 PV a la Healer y a aliados a 2 casillas o menos |

Las seis son las clases base de Rango 1; la evolución y las clases de Rango 2 quedan fuera de esta etapa. La Prueba local PVP mantiene sus unidades fijas de Guerrero y Arquero y los enemigos generados siguen usando Guerrero y Arquero por ahora.

Suerte siempre empieza en 0 desde la creación (solo equipamiento podrá cambiarla más adelante).

Fórmulas de nivel 1:

- `PV = PV base + Fuerza × 2`.
- `ATQ = ATQ base + atributo principal` (Guerrero Fuerza, Arquero Destreza, Mago Inteligencia).
- `DEF = máx(1, DEF base + Destreza)`.
- `MOV = 4 + 1 si Destreza ≥ 4`.
- Al subir de nivel: `stat(nivel) = stat(1) × (1 + 0,04 + atributo × 0,01)^(nivel − 1)`; PV usa
  Fuerza, ATQ el atributo principal y DEF Destreza. MOV no crece con la fórmula.
- `xp_para_subir(nivel) = round(100 × 1,5^(nivel − 1))`; los niveles no tienen tope.
- El daño de un ataque básico es `max(1, ATQ − DEF)`. Los atributos también sirven para
  tiradas activas (`d20 + atributo`, tope 20) y pasivas (`10 + atributo`).
- El Espíritu invocado tira Destreza al aparecer y entra en la cola; el Mercenario queda
  reservado para reclutamiento fuera de batalla (ver `todo.md`).

## Prueba local PVP (modo clásico)

- Dos equipos, Azul y Rojo, en la misma PC. Cada uno empieza con 2 Guerreros y 1 Arquero
  (sin IA).
- Cada unidad tira `d20 + Destreza` al inicio y actúa en su propio turno intercalado
  (azul, rojo, azul…). El equipo sigue ganando o perdiendo junto.
- Mantiene sus reglas clásicas de acción: cada unidad puede moverse una vez (hasta su MOV) y
  luego atacar, o atacar sin moverse, una vez por turno. No usa menú de acciones, puntos
  gastables ni habilidades. La distancia es Chebyshev y el Arquero tiene alcance 1–3; el
  ataque manual a casillas vacías o aliados es solo de la aventura.
- Al terminar las acciones de la unidad activa se pasa sola a la siguiente del orden;
  `FIN TURNO` o `E` permite pasar antes. Si ninguna unidad puede actuar se pide pulsar
  `FIN TURNO`.

## En línea (LAN o Internet)

1. El anfitrión pulsa `CREAR PARTIDA (ANFITRIÓN)`; se abre la sala y se muestra su IP local y
   el puerto (por defecto UDP `7777`).
2. Los demás escriben la IP y el puerto del anfitrión y pulsan `UNIRSE`.
3. En la sala cada jugador cicla `RAZA` y `CLASE` con los botones; los cambios se ven al
   instante. El anfitrión pulsa `INICIAR AVENTURA` (hasta 4 héroes; con 2 humanos es 2v2,
   con 1 humano se añade un compañero IA para el 2v2).
   En `AVENTURA LOCAL` la sala muestra `JUGADORES LOCALES: 1` o `2`, `BOTS ALIADOS`,
   `ENEMIGOS` y los selectores de raza y clase. La segunda fila configura al Jugador 2 o al
   Bot 1; en solo, con 0 bots, esa fila queda oculta.
4. Para jugar por Internet hay que permitir el puerto UDP elegido en el router o firewall del
   anfitrión (reenvío de puerto); en la misma red local basta la IP local que muestra la sala.
5. Si el anfitrión sale o cierra la partida, los clientes vuelven al menú con un aviso.
6. **Desconexiones durante el combate**: si un cliente se desconecta, la partida se pausa
   automáticamente y se detienen los turnos, los temporizadores y la IA. El anfitrión elige `SEGUIR ESPERANDO`
   (la partida sigue en pausa y puede volver a decidir más tarde) o `CONTINUAR SIN EL JUGADOR`
   (sus héroes e invocaciones se retiran del campo y de la cola de turnos al instante).
   El cliente puede volver a pulsar `UNIRSE` mientras el anfitrión espera: recupera su lugar y
   la partida se reanuda automáticamente. Mientras está en pausa nadie puede actuar.

El anfitrión es el servidor autoritativo: valida las intenciones de los clientes y les envía
el estado completo (snapshot) tras cada acción, con evento para animaciones y sonido, registro
y bloqueo durante los turnos de la IA. El snapshot incluye la ronda, la unidad activa, la cola
de turno, las tiradas de Destreza, atributos, nivel, XP, puntos de movimiento y estado de la
acción; cada cliente solo puede
seleccionar y ordenar su propia unidad cuando es la activa, y el anfitrión rechaza cualquier
intento de otro jugador o fuera de turno. Cada jugador recibe su propio turno según la
Destreza de su héroe (también con 3 o 4 jugadores) y las invocaciones tienen turnos aparte.
`AVENTURA LOCAL · 1 JUGADOR` permite probar la aventura sin red con un solo héroe (1v1 por
defecto, con bots aliados y enemigos extra opcionales en la sala).

## Actualización automática

El menú principal muestra la versión instalada (`VERSIÓN ACTUAL · vX.Y.Z`) e incluye el botón
`ACTUALIZAR`. Al entrar al menú (al abrir el juego o volver desde una partida) se consulta la
última release de GitHub en segundo plano, sin esperar a que el jugador pulse el botón:

- Si hay una versión nueva, `ACTUALIZAR` pasa a estilo primario, brilla con un pulso dorado,
  muestra `ACTUALIZAR · vX.Y.Z` y aparece el aviso `ACTUALIZACIÓN DISPONIBLE · vX.Y.Z`. Al
  pulsarlo se abre el panel y comienza la actualización.
- Si ya está al día, o si la comprobación silenciosa falla por red, el botón queda en su
  estado normal `ACTUALIZAR` y no muestra errores molestos.
- Si hay una versión nueva, descarga el archivo de la plataforma con barra de progreso y
  verifica su SHA-256 antes de instalar. El hash sale del `digest` del archivo en la API de
  GitHub o, como respaldo, de las líneas `SHA-256  archivo` de las notas de la release.
- Al terminar la descarga (y la extracción en Windows), el panel sigue abierto con el
  changelog en un área desplazable (hasta 30 líneas) y un botón primario: `REINICIAR` en
  Windows o `INSTALAR` en Android. No se cierra el juego ni se instala nada hasta pulsarlo;
  `CERRAR` vuelve al menú.
- **Windows**: descarga el ZIP de la release, lo extrae en `user://updates/staged` y espera.
  Al pulsar `REINICIAR`, lanza un actualizador de PowerShell que espera el cierre del juego,
  reemplaza `LosCuatroReinos.exe`, `.pck` y `LEEME.txt` (con copia de seguridad y
  restauración si algo falla) y vuelve a abrir la nueva versión. Los ajustes en `user://` se
  conservan.
- **Android**: descarga el APK arm64, verifica el SHA-256 y espera. Al pulsar `INSTALAR`,
  abre el instalador del sistema (FileProvider de Godot + permiso `REQUEST_INSTALL_PACKAGES`);
  el usuario confirma la instalación en el diálogo de Android.
- Si el actualizador o el instalador fallan al pulsar el botón, el panel muestra el error y
  vuelve a habilitar el botón para reintentar.
- Si falla la red, el hash o la descarga, el panel muestra el error sin romper el juego.
- La versión instalada se lee de `application/config/version` en `project.godot` y debe
  coincidir con `export_presets.cfg` (`version/name` y `version/code`).

## Controles

| Acción | Control |
| --- | --- |
| Seleccionar la unidad activa propia (abre el menú de acciones) | Clic izquierdo |
| Elegir acción en el menú (Mover / Atacar / Habilidades / Esperar / Cancelar) | Clic en el botón |
| Elegir habilidad de la clase (lista de Habilidades) | Clic en el botón |
| Elegir casilla azul (mover), roja (atacar) o violeta (invocar) | Clic izquierdo |
| Volver al menú / cancelar selección | `Esc` |
| Pausa | `Esc` sin selección o botón `MENÚ` |
| Pasar el turno de la unidad activa | Automático al gastar MOV y acción; botón `ESPERAR UNIDAD`, `ESPERAR` o `E` para pasar antes |
| Fin del turno del equipo (solo Prueba local PVP) | Automático si no quedan acciones; botón `FIN TURNO` o `E` para pasar antes |
| Reiniciar / nueva aventura | Botón `REINICIAR` o `N` (solo anfitrión en línea) |
| Girar tablero | Botón `GIRAR` o `F` |
| Silenciar / activar audio | `M` |
| Pantalla completa | `F11` |
| Ajustes | Botón `AJUSTES` en el menú o la pausa |
| Buscar e instalar actualización | Botón `ACTUALIZAR` en el menú principal |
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

# Test de integración de desconexión, pausa, reconexión y continuar sin jugador
& $godot --headless --path $proj --script res://tests/test_disconnect.gd

# Test del actualizador (servidor local, SHA-256, ZIP, script Windows y UI)
& $godot --headless --path $proj --script res://tests/test_update.gd

# Exportar para Windows (requiere plantillas de exportación 4.8)
& $godot --headless --path $proj --export-release "Windows Desktop" build/windows/LosCuatroReinos.exe

# Exportar APK de Android (requiere Android SDK + plantillas 4.8; build debug)
& $godot --headless --path $proj --export-debug "Android" build/android/LosCuatroReinos-debug.apk
```

Los presets de exportación están en `export_presets.cfg`. Las compilaciones publicadas
(Windows x64 y Android arm64) están en las
[releases del repositorio](https://github.com/Enddox/los-cuatro-reinos/releases).

## Documentación y web del proyecto

La web del equipo está en **https://enddox.github.io/los-cuatro-reinos/** (GitHub Pages sobre
`main` / `docs`). Ahí están el GDD vigente, los ADR, QA y playtest, el roadmap, los changelogs
y las releases con descargas y datos en vivo de la API de GitHub.

| Fuente Markdown | Página generada | Contenido |
| --- | --- | --- |
| `docs/GDD.md` | `gdd.html` | Visión, pilares, modos, reglas, clases, IA, online, actualización y ajustes |
| `docs/adr/*.md` | `adr/` | Decisiones de diseño numeradas (ADR) |
| `docs/qa-playtest.md` | `qa.html` | Checklist manual, reportes del equipo y verificación automatizada |
| `todo.md` | `roadmap.html` | Roadmap y pendientes |
| `changelogs/game/v*.md` | `changelogs/` | Historial de versiones publicadas |

El HTML estático se versiona en `docs/` y se regenera con Python estándar, sin dependencias
externas:

```powershell
# Regenerar la web en docs/
python tools/build_docs.py

# Validar que el HTML está al día y que no hay enlaces internos rotos (lo ejecuta el CI)
python tools/build_docs.py --check
```

Para cambiar la documentación se abre un issue, se edita el Markdown en una rama, se ejecuta
`python tools/build_docs.py` y se envía un pull request; no se edita el HTML generado a mano.
`.github/workflows/docs-pages.yml` ejecuta `--check` en PRs y pushes, y GitHub Pages publica
`docs/` (con `.nojekyll` y `.gdignore`) al fusionar en `main`. La página de versiones combina
un listado estático de los changelogs con un listado en vivo de GitHub Releases y muestra el
listado estático si la API no responde. El buscador funciona en el navegador con
`docs/assets/search-index.json`.

## Estructura

- `scripts/tactics_game.gd`: reglas puras tácticas: mapa, movimiento BFS en 8 direcciones,
  distancia Chebyshev, combate, turnos, victoria y consultas de acciones (`team_has_actions`,
  `unit_has_action`).
- `scripts/tactics_unit.gd`: datos de una unidad (clase, raza, dueño, tipo, etiqueta, `initiative`).
- `scripts/adventure_data.gd`: razas, clases, atributos (5 + 5 puntos), stats derivadas,
  crecimiento exponencial, XP, habilidades de clase (Segundo aliento, Disparo certero,
  Invocar Espíritu), Espíritu y Mercenario.
- `scripts/dice_roll.gd`: d20 + atributo con tope 20, pasivas `10 + atributo`, dificultades y
  sorteo de orden con repetición de empates.
- `scripts/dice_roll_overlay.gd`: presentación gótica del dado d20, empate, 20/1, salto y
  tarjeta fija con «reducir destellos».
- `scripts/battlefield_generator.gd`: generador procedural determinista con conectividad BFS y cantidad explícita de enemigos (1–6).
- `scripts/adventure_game.gd`: reglas de aventura (`AdventureGame extends TacticsGame`):
  héroes (jugadores y bots aliados IA), enemigos, orden de turnos por `d20 + Destreza`
  conservado entre rondas, inserción de invocaciones con tirada, puntos de movimiento
  gastables, ataque manual a cualquier casilla dentro del alcance (enemigo, aliado o vacía),
  habilidades de clase, victoria/derrota y snapshot/apply_snapshot con atributos, nivel, XP,
  tiradas, unidad activa y cola.
- `scripts/enemy_ai.gd`: IA enemiga/aliada simple con distancia Chebyshev y pathfinding BFS
  alrededor de obstáculos.
- `scripts/online_session.gd`: sesión ENet anfitrión/cliente con RPC de sala, intenciones y snapshots.
- `scripts/unit_art.gd`: carga de sprites pixel-art de unidades.
- `scripts/board_view.gd`: diorama isométrico 2:1 Dark Gothic (ventanas lancetadas de fondo,
  sillería con arcos ciegos, cementerio, adoquines, foso, monolitos), resaltados de movimiento,
  ataque, selección, invocación (violeta), reclutamiento (verde) y unidad activa (oro pulsante
  con marcador), barras de vida y feedback.
- `scripts/menu_backdrop.gd`: fondo gótico estático del menú principal y la sala de espera
  (ventanas lancetadas, halos cálidos y ascuas), sin tablero ni HUD.
- `scripts/game_style.gd`: paleta Dark Gothic, fuente del sistema por defecto, skin 9-patch y estilos del HUD,
  menús y campos de texto.
- `scripts/settings_store.gd`: carga/guardado JSON versionado y seguro de los ajustes.
- `scripts/update_service.gd`: actualizador contra GitHub Releases: comparación de versiones,
  parseo de assets/SHA-256, descarga con progreso, extracción ZIP, script de reemplazo para
  Windows y apertura del instalador en Android.
- `scripts/tactics_main.gd`: menú como pantalla propia con `MenuBackdrop` (botón `ACTUALIZAR` y panel de progreso), sala de espera que también oculta tablero y HUD, tirada de dado al iniciar combate e invocaciones
  (1 o 2 jugadores locales, bots aliados y enemigos configurables), menú contextual de acciones junto a la unidad y
  submenú de habilidades de clase, flujo PVP clásico con turnos individuales intercalados,
  flujo de aventura por turnos individuales ordenados por Destreza (local y en línea),
  resolución automática de turnos de IA
  aliada/enemiga, pausa por desconexión, audio, pausa, resultado, ajustes y HUD con unidad
  activa y ronda.
- `scenes/main.tscn`: escena raíz de 1280×720.
- `assets/units/*.png`: sprites pixel-art originales de las seis clases (Guerrero, Arquero, Mago, Pícaro, Lancer y Healer) para Azul y Rojo (24×24, escalados ×3).
- `assets/ui/*.png`: skin 9-patch original (paneles, botones, ribbon, sliders, divisor) generada por `tools/generate_gothic_ui.py`.
- `assets/fonts/*`: Pirata One, Grenze Gotisch y Crimson Text bajo SIL Open Font License 1.1 (licencias `OFL-*.txt` incluidas); se conservan como referencia histórica y la interfaz ya no las carga.
- `assets/audio/*.wav`: tema original en bucle y efectos de sonido generados localmente.
- `tools/generate_unit_sprites.py`: generador local de sprites con Pillow.
- `tools/generate_gothic_ui.py`: generador determinista de la skin de UI gótica con Pillow.
- `tools/generate_audio.py`: generador local del tema y los SFX con Python estándar.
- `docs/art-direction-brief.md` y `assets/asset-manifest.json`: dirección de arte y procedencia de assets.
- `docs/GDD.md`: Game Design Document vigente de la demo.
- `docs/adr/*.md`: registro de decisiones de diseño (ADR-0001 a ADR-0016).
- `docs/qa-playtest.md`: checklist de prueba manual, reportes del equipo y verificación vigente.
- `docs/index.html`, `docs/gdd.html`, `docs/adr/`, `docs/changelogs/`, `docs/releases.html`, `docs/search.html`, `docs/assets/`: web estática generada para GitHub Pages.
- `tools/build_docs.py`: generador y validador de la web de documentación (solo biblioteca estándar).
- `.github/workflows/docs-pages.yml`: CI que ejecuta `python tools/build_docs.py --check`.
- `todo.md`: pendientes acordados, incluido el diseño del Game Master.
- `tests/test_tactics.gd`: pruebas headless de reglas, aventura, IA, procedural, red básica, audio, animaciones, picking isométrico, identidad visual y flujos de interfaz.
- `tests/test_multiplayer.gd` y `tests/net_client.gd`: integración en línea real con dos procesos (host + cliente headless).
- `tests/test_disconnect.gd` y `tests/net_reconnect_client.gd`: integración real de desconexión, pausa, espera, reconexión y retirada de unidades al continuar sin el jugador.
- `tests/test_update.gd`, `tests/update_fixture_server.py`: pruebas del actualizador con servidor HTTP local (versiones, release, SHA-256, ZIP, script PowerShell en carpetas temporales y flujo del botón `ACTUALIZAR`).

## Identidad y presentación

- **Estilo**: medieval Dark Gothic. Fondo negro violáceo con ventanas góticas tenues, ascuas y suelo vino; tablero de sillería con arcos ciegos, hierba de cementerio, adoquines, foso oscuro y monolitos con cruz tallada. Sin rejilla, cian ni halo tecnológico.
- **Paleta**: piedra `#17131b`–`#57505c`, hierro `#584c46`, oro viejo `#8f6b34`–`#e7c268`, carmesí `#2c0b0f`–`#963c2e`, hueso `#e8d9be`. Alba en azul heráldico `#7fa9de`; Ocaso en carmesí `#d85a48`; invocación en violeta arcano y reclutamiento en verde.
- **Tipografía**: toda la interfaz (títulos, banner de turno, botones, HUD, registro, pausa, actualización y ajustes) usa la fuente del sistema por defecto mediante `SystemFont` (Segoe UI en Windows, Roboto/sans-serif en Android) en lugar de las antiguas fuentes góticas. Los archivos OFL de `assets/fonts/` se conservan sin uso activo por si se recuperan más adelante.
- **UI**: paneles y botones con skin 9-patch de piedra, oro y remaches; botón primario carmesí; resaltados de movimiento azul estandarte, ataque carmesí y selección dorada; banner de turno sobre ribbon oscuro con puntas de golondrina. El menú principal y la sala usan un fondo gótico estático propio (`MenuBackdrop`) sin tablero ni HUD detrás.
- **Reinos**: Azul es el Reino del Alba y Rojo el Reino del Ocaso en la Prueba local PVP; en aventura los bandos son Héroes (azul) y Enemigos (rojo).
- **Audio**: tema de 16 compases a 100 BPM con flauta, laúd, bajo y percusión; efectos para seleccionar, mover, disparar, golpear, derrota, cambio de turno y victoria. La música se reproduce en bucle, baja al pausar y se puede silenciar con `M`.
- **Feedback**: las unidades saltan al moverse; los ataques muestran daño flotante sobre la barra de vida, partículas doradas o carmesí, destello en la casilla y en la unidad, y sacudida corta del tablero.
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

- `test_tactics.gd`: 971 comprobaciones, 0 fallos (reglas PVP y auto-pase, razas/clases con atributos, stats derivadas, crecimiento exponencial y XP, d20 con tope y empates, distancia Chebyshev y movimiento diagonal, arquero alcance 1-3, ataque manual a casillas vacías y aliados, generador procedural con conectividad y 1–6 enemigos explícitos, IA con pathfinding BFS alrededor de muros y arquero sin punto ciego, turnos por unidad con orden por Destreza y cola estable, partida de 3 jugadores donde terminar una unidad no termina las demás, invocaciones con turno separado insertadas en la cola, retirada de héroe e invocaciones del combate y cola, snapshot con atributos, tiradas, unidad activa y cola y sin unidades retiradas, puntos de movimiento gastables en varios tramos con ataque intermedio, PVP local, aventura local 1v1 por defecto con sala de bots aliados y enemigos extra, reinicio que conserva la configuración, clases base de Rango 1 con sus habilidades (Plegaria, Ataque furtivo y Estocada), Suerte 0 desde raza/clase y sprites propios en ambos equipos, orden de turno por Destreza intercalado en PvP y aventura, dado visual y reducción de destellos, resaltado de la unidad activa en turnos de héroe, bot y enemigo, menú principal y sala propios con tablero y HUD ocultos fuera de partida, aventura local con Mago y ronda, modo local de 2 jugadores en la misma PC con 2v2 por defecto y selección solo en el turno activo, menú contextual de acciones y submenú Habilidades con Segundo aliento, Disparo certero e Invocar Espíritu, sala local y hosting, ajustes, audio, picking, identidad gótica con fuente del sistema por defecto, versión visible en el menú, metadatos de actualización y botón ACTUALIZAR).
- `test_multiplayer.gd` + `net_client.gd`: integración en línea anfitrión + cliente headless (36 + 52 comprobaciones, 0 fallos): sala, elección de raza/clase por RPC, inicio con tiradas de Destreza y cola sincronizadas, propiedad de unidades y selección solo en turno activo, menú de acciones y submenú Habilidades en cliente, Invocar Espíritu en el turno del Mago, espíritu en su turno separado posterior (mover/esperar), esperar al Mago, resolución de turnos IA, héroe del anfitrión en su propio turno, ronda 2 sincronizada con unidad activa, puntos y acción restaurados, cierre del anfitrión y vuelta al menú.
- `test_disconnect.gd` + `net_reconnect_client.gd`: integración en línea real (42 + 14 comprobaciones, 0 fallos): desconexión en combate, pausa automática, estado congelado, botones `SEGUIR ESPERANDO` y `CONTINUAR SIN EL JUGADOR`, reconexión con el mismo cliente y reanudación automática, segunda desconexión y retirada inmediata de todas las unidades del jugador de `units` y `turn_order`.
- `test_update.gd` + `update_fixture_server.py`: 83 comprobaciones, 0 fallos: versiones, parseo de release y digest/notas SHA-256, descarga HTTP local con progreso y rechazo de hash incorrecto, extracción ZIP, script actualizador de Windows ejecutado sobre carpetas temporales, comprobación automática al entrar al menú (resaltado del botón, aviso, estilo primario y estados al día/error) y flujo manual de `ACTUALIZAR` en Windows y Android (espera al botón `REINICIAR`/`INSTALAR`, changelog visible y aplicación una sola vez).
- `--check-only` en todos los scripts, importación headless y escena headless sin errores.
- `python tools/build_docs.py --check`: 38 páginas HTML, 15 ADR y 15 changelogs generados, versión 0.7.2 y 0 enlaces internos rotos.
- `asset_report.py` (skill create-game-assets): 17/17 texturas de UI con alfa real y paleta ≤ 96 colores.
- Revisión visual en ventana real de la Healer visible en el tablero y la sala con las seis clases de Rango 1, la tirada de dado d20 en PvP y aventura, el menú principal y la sala sin tablero ni HUD, partida con tablero y HUD, panel de actualización con changelog y botón `REINICIAR`, sala de espera, resaltado de la unidad activa, menú de acciones/submenú Habilidades, pausa por desconexión y PVP local con turnos intercalados.

## Pendiente de prueba manual

- Partidas en línea entre dos equipos físicos en LAN/Internet (incluido reenvío de puerto UDP).
- Partida en línea con 3 o 4 jugadores reales para confirmar la rotación de turnos por Destreza con personas distintas y las decisiones de pausa con varios desconectados.
- Partidas completas PVP y de aventura con ratón y teclado, escuchando música y efectos.
- Valorar equilibrio de atributos, razas/clases, nivel, dificultad de la IA y escalado en pantalla completa.
- Probar la escaramuza local con bots aliados y enemigos extra en Windows y Android.
