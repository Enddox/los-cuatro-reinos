# Los Cuatro Reinos — Documento de Diseño (GDD)

**Estado:** demo jugable v0.6.0 · **Motor:** Godot 4.8 (GDScript, renderer GL Compatibility) · **Actualizado:** 2026-12-25

Este documento describe el diseño vigente de la demo. Las decisiones de diseño están en los [ADR](adr/0001-chebyshev-y-ataque-manual.md); el historial de versiones, en los [changelogs](../changelogs/README.md). La guía para ejecutar, exportar y probar el proyecto está en el [README](../README.md).

## Resumen

Los Cuatro Reinos es un juego táctico medieval por turnos pensado para jugar en cooperativo. Dos reinos, el Alba y el Ocaso, se disputan campos de batalla de piedra al anochecer. En la aventura, un grupo de héroes con raza y clase propias se enfrenta a enemigos generados por el juego en un tablero procedural; en la Prueba local PVP, dos jugadores en la misma PC se reparten los bandos para un duelo clásico.

La partida se juega con turnos individuales ordenados por iniciativa. En cada turno la unidad activa gasta puntos de movimiento, ejecuta una acción (atacar o usar su habilidad de clase) y pasa el turno. Para ganar hay que derrotar a todos los enemigos; se pierde si caen todos los héroes.

Sigue siendo una **demo** (v0.6.0). No hay versión 1.0 hasta que el responsable del proyecto lo decida.

## Ficha del proyecto

| Campo | Valor |
|---|---|
| Género | Táctica por turnos cooperativa en tablero |
| Cámara y vista | Diorama isométrico 2:1 fijo, sprites pixel-art de perfil |
| Plataformas | Windows 10/11 x64 y Android arm64 |
| Entrada | Ratón y teclado en escritorio; táctil en Android |
| Sesión | Encuentro local de 1v1 por defecto, ampliable a 4 héroes contra 6 enemigos; en línea hasta 4 héroes |
| Motor | Godot 4.8, GDScript, renderer GL Compatibility |
| Multijugador | ENet por IP y puerto UDP (7777 por defecto), anfitrión autoritativo |
| Alcance | Demo pública con actualización automática; sin versión 1.0 |

## Pilares de diseño

1. **Táctica legible en una pantalla.** Las reglas caben en el tablero: alcance de Chebyshev en ocho direcciones, casillas de colores para mover, atacar e invocar, una acción por turno y ninguna tirada oculta.
2. **Cooperación con autoridad clara.** Cada jugador controla únicamente a su héroe y actúa cuando le toca en la cola de iniciativa. El anfitrión valida todas las acciones y una desconexión pausa la partida en lugar de trabarla.
3. **Libertad de acción en la aventura.** Dentro del alcance se puede atacar a un enemigo, a un aliado o a una casilla vacía. El PvP clásico conserva objetivos solo enemigos.
4. **Identidad medieval Dark Gothic.** Piedra oscura, oro viejo, carmesí y hueso; fuente del sistema legible, sprites y audio propios, sin cian ni estética sci-fi.
5. **Demo viva y acotada.** Se publica con actualización automática y se corrige con versiones nuevas. El Game Master y el reclutamiento fuera de batalla están aplazados, y el proyecto no se declara 1.0.

## Bucle de juego

```text
Menú principal
  → Aventura local / Sala en línea / Prueba local PVP
  → Ronda por iniciativa
  → Seleccionar la unidad activa
  → Mover (gastar MOV) y Atacar / Habilidad / Esperar
  → Siguiente unidad de la cola
  → Nueva ronda (se restauran MOV y acción)
  → Victoria o derrota → Reiniciar / volver al menú
```

- **Segundos:** seleccionar la unidad activa, leer las casillas resaltadas, mover y elegir la acción. Cada golpe muestra daño flotante, partículas y sacudida breve.
- **Minutos:** leer la cola de iniciativa, administrar los puntos de movimiento en tramos, decidir cuándo gastar la acción y coordinar al Mago con su Espíritu y al Arquero a distancia.
- **Sesión:** un encuentro local (1v1 por defecto; opcionalmente con bots aliados y enemigos extra) o en línea. En línea, la partida se pausa si un cliente se desconecta y puede reanudarse al reconectarse.
- **Entre sesiones:** no hay guardado persistente todavía. El menú muestra la versión instalada y ofrece actualizar cuando hay una release nueva.

## Estado de la demo (v0.6.0)

| Funcionalidad | Estado | Notas |
|---|---|---|
| Aventura cooperativa local y en línea | Implementado | Local 1v1 por defecto con bots aliados y enemigos extra; en línea 2v2 y hasta 4 héroes |
| Escaramuza local configurable | Implementado | Bots aliados 0–3 (hasta 4 héroes) y enemigos 1–6 desde la sala local |
| Turnos individuales por iniciativa | Implementado | Orden determinista por `INIC`; invocaciones con turno propio |
| Movimiento con puntos gastables y Chebyshev | Implementado | Ocho direcciones, diagonal a coste 1; [`MOVE_DIRECTIONS`](../scripts/tactics_game.gd) |
| Arquero con alcance 1–3 | Implementado | Sin punto ciego; también en `Disparo certero` |
| Ataque manual a cualquier casilla | Implementado | Solo aventura; enemigo, aliado o vacío |
| Habilidades de clase | Implementado | Segundo aliento, Disparo certero, Invocar Espíritu |
| Espíritu invocado | Implementado | Estadísticas propias; actúa en un turno separado |
| IA con pathfinding BFS | Implementado | Enemigos y aliados IA rodean rocas y agua |
| Campo procedural con semilla | Implementado | Cuadrícula 8×8 con conectividad BFS garantizada |
| Sala en línea y anfitrión autoritativo | Implementado | Raza y clase por jugador; snapshot completo |
| Pausa, reconexión y continuar sin jugador | Implementado | Reconexión dentro de la misma sesión del cliente |
| Prueba local PVP clásica | Implementado | Turnos por equipo, contrato separado de la aventura |
| Actualización automática y versión visible | Implementado | Windows y Android; verificación SHA-256 |
| Changelog y reinicio manual al actualizar | Implementado | El panel espera a `REINICIAR` (Windows) o `INSTALAR` (Android) con las novedades visibles |
| Resaltado de la unidad activa | Implementado | Casilla dorada pulsante y marcador sobre la unidad activa (héroe, bot o enemigo) |
| Salas guardadas y códigos de sala | Implementado | Lista local en `user://saved_rooms.json`; alta por código `REINOS-…` o `IP:puerto`, unirse y eliminar |
| Apertura automática del puerto (UPnP) | Implementado | El anfitrión intenta abrir el UDP y usa la IP externa; si falla, avisa y el código usa la IP local |
| Fuente del sistema en toda la interfaz | Implementado | `SystemFont`; archivos OFL conservados sin uso |
| Game Master estilo D&D | Aplazado | Pendiente de diseño en el [roadmap](../todo.md) |
| Reclutamiento fuera de batalla | Aplazado | El Mercenario sigue reservado en datos |
| Guardado entre sesiones | Pendiente | Ver [roadmap](../todo.md) |

## Modos de juego

### Aventura cooperativa

- **Objetivo:** el equipo de héroes (azul) gana cuando caen todos los enemigos (rojo). Pierde si no queda ningún héroe vivo; las invocaciones no cuentan como héroes.
- **Local con 1 jugador:** por defecto es un **1v1**: un héroe humano contra un enemigo, sin compañero IA. En la sala se añaden `BOTS ALIADOS` (0–3, hasta 4 héroes en total) y `ENEMIGOS` (1–6). El Bot 1 usa los selectores de raza y clase de la segunda fila (por defecto Elfo Arquero); los demás usan plantillas: Enano Guerrero y Humano Mago.
- **Local con 2 jugadores:** ambos héroes se manejan en la misma PC; por defecto juegan un 2v2 (0 bots y 2 enemigos). También admiten bots aliados (hasta 2, con plantillas Elfo Arquero y Enano Guerrero) y enemigos extra (hasta 6).
- **En línea:** cada jugador humano lleva un héroe y elige raza y clase en la sala. Con dos jugadores es 2v2; si el anfitrión inicia solo, se añade un compañero IA (Elfo Arquero) para el 2v2. Con tres o cuatro héroes se genera un enemigo por héroe (`max(2, héroes)`). Cada héroe recibe su turno según su iniciativa.
- **Enemigos:** usan raza y clase aleatorias (Guerrero o Arquero) y los controla la IA. En local se respeta la cantidad elegida en la sala (1–6); el generador acepta una cantidad explícita de enemigos y su mapa de respaldo llega a 6.
- **Ciclo de la sala local:** al alternar `JUGADORES LOCALES`, los enemigos que seguían en el valor por defecto (1 en solo, 2 con dos jugadores) cambian al nuevo valor; si se personalizaron, se respetan. Reiniciar la aventura conserva los bots aliados y los enemigos configurados; volver a abrir la sala en solo restablece el 1v1.
- **Semilla:** cada partida usa una semilla que aparece en el registro (`Campo procedural · semilla N`). La misma semilla genera el mismo campo y los mismos enemigos.
- La decisión de la escaramuza local está en [ADR-0010](adr/0010-escaramuza-local-1v1-y-extras.md).

### Prueba local PVP (modo clásico)

- **Equipos:** Azul (Reino del Alba) contra Rojo (Reino del Ocaso), dos jugadores en la misma PC. Cada bando empieza con 2 Guerreros y 1 Arquero, sin IA.
- **Turnos por equipo:** mantiene la regla clásica. Cada unidad puede moverse una vez hasta su MOV y luego atacar, o atacar sin moverse, una vez por turno. No hay menú de acciones, puntos de movimiento gastables, habilidades ni iniciativa por unidad.
- **Reglas compartidas:** la distancia y el movimiento son Chebyshev (8 direcciones, diagonal a coste 1) y el Arquero tiene alcance 1–3. El ataque manual a casillas vacías o aliados es exclusivo de la aventura; en PVP solo se ataca a enemigos.
- **Fin de turno:** el turno pasa solo cuando el equipo activo no tiene ninguna acción posible; `FIN TURNO` o `E` permite pasar antes.

## Reglas de combate de la aventura

### Turnos e iniciativa

Cada unidad tiene una estadística `INIC` (héroes, aliados IA, enemigos e invocaciones). Al empezar cada ronda la cola se ordena por `INIC` descendente. Los empates se resuelven a favor del bando azul y después por id de unidad.

Cada unidad viva actúa una vez por ronda en su propio turno. Terminar una unidad avanza exactamente a la siguiente de la cola, nunca a todo el equipo. Al cerrar la ronda empieza la siguiente y se restauran los puntos de movimiento y la acción de cada unidad viva. Pulsar `ESPERAR` o `ESPERAR UNIDAD`/`E` termina solo el turno de la unidad activa. Las unidades de la IA resuelven su turno automáticamente con una pausa.

Las invocaciones se insertan en la cola con su propia `INIC` y actúan en un turno separado, nunca durante el turno de quien las invocó. La [ADR-0002](adr/0002-iniciativa-por-unidad.md) recoge la decisión.

### Distancia y movimiento

Todas las distancias de movimiento y de ataque usan la métrica **Chebyshev**: `max(|Δfila|, |Δcol|)`. El movimiento permite ocho direcciones y cada paso cuesta 1 punto, también en diagonal. La regla está en [ADR-0001](adr/0001-chebyshev-y-ataque-manual.md).

- Cada unidad tiene `MOV` puntos por turno y puede gastarlos en varios tramos: moverse, atacar y seguir moviéndose con los puntos restantes, por ejemplo.
- El camino de movimiento se calcula con BFS en 8 direcciones sobre terreno transitable; no se puede pasar por casillas bloqueadas ni ocupadas.
- El generador procedural conserva sus cuatro direcciones (`DIRECTIONS`) para no alterar los mapas existentes. El movimiento y las invocaciones usan las ocho (`MOVE_DIRECTIONS`).

### Acción y ataque manual

Atacar o usar una habilidad gasta la acción de la unidad, una sola vez por turno. La acción no consume puntos de movimiento. La unidad termina su turno cuando gasta todos sus puntos y su acción, o al pulsar `ESPERAR`. Si aún le quedan puntos o acción disponibles, el menú de acciones se reabre.

En la aventura, `ATACAR` es de objetivo manual:

- Se resaltan en rojo todas las casillas dentro del alcance de la unidad, estén ocupadas o vacías. El alcance se cumple cuando `min_range ≤ Chebyshev ≤ max_range`.
- Enemigo: se aplica el ataque normal con daño `max(1, ATQ − DEF)`.
- Aliado: fuego amistoso con el mismo daño y registro explícito. Puede causar la derrota del bando héroe si elimina al último héroe.
- Casilla vacía: gasta la acción, muestra «FALLO» y registra «ataca una casilla vacía»; no daña a nadie.
- Mientras la unidad conserve su acción y tenga alguna casilla en rango, `ATACAR` sigue disponible aunque no haya enemigos cerca; por eso no se termina sola antes de gastar la acción.

Las habilidades que requieren objetivo enemigo (como `Disparo certero`) siguen apuntando solo a enemigos.

### Habilidades de clase

Cada clase tiene una habilidad que gasta la acción del turno. Se eligen desde `HABILIDADES` en el menú de la unidad.

| Clase | Habilidad | Efecto | Objetivo |
|---|---|---|---|
| Guerrero | Segundo aliento | Recupera 6 PV (hasta el máximo; no disponible a PV completo) | Propia unidad |
| Arquero | Disparo certero | Ataque a alcance 3 con +2 de daño e ignora DEF: `max(1, ATQ + 2)` | Enemigo |
| Mago | Invocar Espíritu | Invoca un Espíritu en una casilla adyacente libre; máximo 2 por dueño | Casilla (violeta) |

Las casillas de invocación válidas son las 8 adyacentes transitables y libres dentro del tablero.

### Razas

Los modificadores de raza se suman a las estadísticas base de la clase.

| Raza | Efecto |
|---|---|
| Humano | +2 PV, +1 ATQ, +1 INIC |
| Elfo | +2 ATQ, −2 PV, +2 INIC |
| Enano | +4 PV, +1 DEF, −1 MOV |
| Orco | +2 PV, +2 ATQ, −1 DEF, −1 INIC |

### Clases y estadísticas

| Clase | PV | ATQ | DEF | MOV | INIC | Alcance | Habilidad |
|---|---:|---:|---:|---:|---:|---|---|
| Guerrero | 24 | 9 | 3 | 4 | 10 | 1 | Segundo aliento |
| Arquero | 18 | 8 | 1 | 4 | 14 | 1–3 | Disparo certero |
| Mago | 14 | 7 | 0 | 4 | 12 | 1–2 | Invocar Espíritu |

Fórmulas y límites:

- `PV`, `ATQ`, `DEF` y `MOV` salen de sumar clase y raza; los mínimos son 1 para PV y ATQ, 0 para DEF y 2 para MOV. La iniciativa es `max(1, INIC base + modificador de raza)`.
- El daño de un ataque básico es `max(1, ATQ − DEF)`.
- Las estadísticas y habilidades están en [`scripts/adventure_data.gd`](../scripts/adventure_data.gd).

Unidades especiales:

| Unidad | PV | ATQ | DEF | MOV | INIC | Alcance | Notas |
|---|---:|---:|---:|---:|---:|---|---|
| Espíritu | 10 | 5 | 1 | 4 | 13 | 1 | Invocación del Mago; máximo 2 por dueño; turno propio |
| Mercenario | 16 | 7 | 2 | 4 | 11 | 1 | Reservado para reclutamiento fuera de batalla; no aparece en el campo |

## IA y campo procedural

### IA aliada y enemiga

La IA de [`scripts/enemy_ai.gd`](../scripts/enemy_ai.gd) sirve para los enemigos y para los aliados IA. Usa Chebyshev y decide en este orden:

1. Si puede atacar desde su casilla, ataca al mejor objetivo enemigo a su alcance.
2. Si no, busca una casilla a la que pueda llegar con su movimiento y desde la que pueda atacar; elige la de menor coste real de movimiento.
3. Si no puede atacar en este turno, se acerca al enemigo más cercano con un mapa de distancia BFS de múltiples orígenes sobre terreno transitable, rodeando rocas y agua en lugar de moverse en línea recta.

La IA no usa habilidades de clase actualmente. Cada turno de IA se resuelve con una pausa visible. La v0.4.0 corrigió el bloqueo detrás de obstáculos y el punto ciego del Arquero; ver [ADR-0001](adr/0001-chebyshev-y-ataque-manual.md).

### Campo procedural

[`scripts/battlefield_generator.gd`](../scripts/battlefield_generator.gd) genera un tablero de 8×8 a partir de una semilla determinista. Coloca estanque, adoquines, rocas, salidas de héroes abajo y de enemigos arriba, y comprueba con BFS que todas las casillas de salida estén conectadas. Si un intento no es válido, prueba otro hasta un máximo de 60 intentos y recurre a un mapa de respaldo.

## En línea y desconexiones

- **Transporte:** ENet sobre UDP (puerto 7777 por defecto). El anfitrión crea la partida y comparte un código de sala; los clientes lo añaden en `SALAS GUARDADAS` o escriben la IP y el puerto. Para Internet hace falta abrir o reenviar el puerto UDP (UPnP lo intenta automáticamente) o usar una VPN tipo Radmin, ZeroTier o Tailscale.
- **Salas guardadas:** el botón `SALAS GUARDADAS` del menú abre la libreta local (`user://saved_rooms.json`, escritura atómica con `.bak`, máximo 30 salas ordenadas por uso reciente). Cada sala guarda nombre, IP, puerto, código y último uso; permite `UNIRSE` y `ELIMINAR`. Se añade pegando un código o `IP:puerto` (puerto 7777 por defecto); las IP/puerto duplicados actualizan la entrada existente. La conexión directa por IP sigue disponible.
- **Código de sala:** `REINOS-XXXX-XXXX-XXXX` (12 caracteres en Crockford Base32 sin caracteres ambiguos) con IPv4 (4 bytes), puerto (2 bytes) y CRC-8. Se acepta en minúsculas, sin prefijo o con espacios y guiones; un checksum o puerto inválido muestra un error. Solo admite IPv4 y no es secreto: quien tiene el código puede leer la IP y el puerto.
- **Apertura automática del puerto:** al crear partida, el anfitrión intenta abrir el puerto UDP con la clase `UPNP` de Godot (mapeo con caducidad de 1 hora). Si funciona, usa la IP externa en el código y la sala muestra `UPnP activo`; si falla, muestra `UPnP no disponible`, el código usa la IP local y avisa de abrir el puerto UDP en el router para jugar por Internet. El mapeo se cierra al salir de la sala, volver al menú o cerrar el juego. Decisión en [ADR-0013](adr/0013-salas-guardadas-codigo-y-upnp.md).
- **Compartir:** la sala de espera del anfitrión muestra el código y el botón `COPIAR CÓDIGO`; los invitados lo añaden en `SALAS GUARDADAS` y pulsan `UNIRSE`.
- **Sala:** cada jugador elige raza y clase y los cambios se ven al instante; el anfitrión inicia la aventura.
- **Autoridad:** el anfitrión es el servidor autoritativo. Valida las intenciones, rechaza acciones de unidades ajenas o fuera de turno y envía un snapshot tras cada acción con ronda, unidad activa, cola de iniciativa, `INIC`, puntos de movimiento y estado de la acción. Cualquier campo nuevo debe viajar en `to_snapshot()` y `apply_snapshot()`.
- **Desconexiones:** si un cliente pierde la conexión durante el combate, la partida se pausa: se detienen turnos, temporizadores e IA y nadie puede actuar. El anfitrión elige `SEGUIR ESPERANDO` o `CONTINUAR SIN EL JUGADOR` (retira al instante los héroes e invocaciones del jugador del tablero y de la cola). Mientras la pausa sigue, el cliente puede volver a `UNIRSE`: recupera su lugar y la partida se reanuda sola. Solo funciona dentro de la misma sesión del cliente; reconectar tras cerrar la app sigue pendiente. Decisión en [ADR-0003](adr/0003-gestion-de-desconexiones.md).
- **Salida del anfitrión:** si el anfitrión sale o cierra la partida, los clientes vuelven al menú con un aviso.

## Actualización automática y versiones

El juego se actualiza desde GitHub Releases, sin servidor propio. La versión publicada coincide en tres lugares: `application/config/version` de `project.godot`, `version/name` y `version/code` de `export_presets.cfg`, y el tag `vX.Y.Z`. Un arreglo publicado avanza la versión de parche; una funcionalidad nueva puede avanzar la menor. Una release publicada nunca se reemplaza: se corrige con una versión nueva. Decisión en [ADR-0004](adr/0004-actualizacion-automatica.md).

- El menú muestra `VERSIÓN ACTUAL · vX.Y.Z` y el botón `ACTUALIZAR`. Al entrar al menú se consulta la última release en segundo plano; si hay novedad, el botón pulsa, cambia de estilo y muestra el aviso `ACTUALIZACIÓN DISPONIBLE · vX.Y.Z`.
- La descarga tiene barra de progreso y se verifica con SHA-256. El hash sale del `digest` del archivo en la API de GitHub o, como respaldo, de las líneas `SHA-256  archivo` de las notas de la release.
- **Espera tras la descarga:** al terminar la descarga (y la extracción en Windows), el panel permanece abierto con las novedades en un área desplazable de hasta 30 líneas y un botón primario: `REINICIAR` en Windows o `INSTALAR` en Android. No se instala nada ni se cierra el juego hasta pulsar ese botón; `CERRAR` vuelve al menú. Decisión en [ADR-0011](adr/0011-actualizacion-con-changelog-y-reinicio-manual.md).
- **Windows:** descarga el ZIP, lo extrae en `user://updates/staged` y espera. Al pulsar `REINICIAR`, lanza un script de PowerShell que espera el cierre del juego, reemplaza `LosCuatroReinos.exe`, `.pck` y `LEEME.txt` con copia de seguridad y restauración, y reabre la nueva versión.
- **Android:** descarga el APK arm64, verifica el hash y espera. Al pulsar `INSTALAR`, abre el instalador del sistema mediante el permiso `REQUEST_INSTALL_PACKAGES`. El usuario confirma el diálogo de Android.
- Si el actualizador o el instalador fallan al pulsar el botón, el panel muestra el error y vuelve a habilitar el botón para reintentar.
- **Archivos por release:** `LosCuatroReinos-X.Y.Z-windows-x64.zip` y `LosCuatroReinos-X.Y.Z-android-arm64-debug.apk`.
- **Notas y changelogs:** cada release y cada changelog mencionan solo los cambios de esa versión; ver [ADR-0008](adr/0008-notas-de-release-solo-cambios-de-la-version.md).

## Experiencia, interfaz y arte

### Flujo de pantallas

```text
Menú principal → Sala de espera (local u online) → Combate → Resultado → Menú / nueva aventura
               → Prueba local PVP → Combate PVP → Resultado
               → Ajustes (desde menú o pausa) / Panel de actualización
```

- **Menú:** versión instalada, `AVENTURA LOCAL · 1 JUGADOR`, `CREAR PARTIDA`, `UNIRSE`, `PRUEBA LOCAL · PVP 2 JUGADORES`, `ACTUALIZAR` y `AJUSTES`.
- **HUD de combate:** banner de ronda y turno, unidad activa, puntos de movimiento, registro, botones `GIRAR`, `MENÚ`, `ESPERAR UNIDAD` (aventura) o `FIN TURNO` (PVP).
- **Menú contextual:** junto a la unidad activa: `MOVER (n)`, `ATACAR`, `HABILIDADES`, `ESPERAR` y `CANCELAR`. Resaltados: azul para mover, rojo para atacar, violeta para invocar y dorado para la selección.
- **Unidad activa:** en la aventura, la casilla de la unidad a la que le toca el turno tiene un contorno dorado pulsante y un marcador dorado sobre su barra de vida, sea héroe, bot aliado o enemigo. Se ve aunque la unidad no esté seleccionada; con «reducir destellos» queda fijo y al terminar la partida se apaga. Decisión en [ADR-0012](adr/0012-resaltado-de-unidad-activa-en-tablero.md).

### Controles

| Acción | Control |
|---|---|
| Seleccionar unidad activa propia / abrir menú | Clic izquierdo |
| Elegir casilla de movimiento, ataque o invocación | Clic izquierdo |
| Volver al menú o cancelar selección | `Esc` |
| Pausa | `Esc` sin selección o botón `MENÚ` |
| Pasar turno de la unidad activa | Automático al gastar MOV y acción; botón `ESPERAR UNIDAD` o `E` |
| Pasar turno de equipo (solo PVP clásico) | Automático sin acciones; botón `FIN TURNO` o `E` |
| Nueva aventura | Botón `REINICIAR` o `N` (solo anfitrión en línea) |
| Girar tablero | Botón `GIRAR` o `F` |
| Silenciar audio | `M` |
| Pantalla completa | `F11` |
| Salir de la sala o del menú | `Esc` |

Las teclas de fin de turno, girar, nueva partida, silenciar y pantalla completa se pueden reasignar en Ajustes.

### Dirección de arte y audio

La dirección visual está detallada en [`docs/art-direction-brief.md`](https://github.com/Enddox/los-cuatro-reinos/blob/main/docs/art-direction-brief.md).

- **Paleta:** piedra `#17131b`–`#57505c`, hierro `#584c46`, oro viejo `#8f6b34`–`#e7c268`, carmesí `#2c0b0f`–`#963c2e` y hueso `#e8d9be`. El Alba usa azul heráldico `#7fa9de`; el Ocaso, carmesí `#d85a48`.
- **Tipografía:** toda la interfaz usa la fuente del sistema mediante `SystemFont` (Segoe UI en Windows, Roboto o sans-serif en Android). Los archivos OFL de `assets/fonts/` se conservan como referencia y no se exportan; ver [ADR-0005](adr/0005-fuente-del-sistema.md).
- **Escenario:** diorama isométrico 2:1 con ventanas góticas, sillería con arcos ciegos, cementerio, adoquines, foso y monolitos. Sin rejilla, cian ni halo tecnológico.
- **Audio:** tema original de 16 compases a 100 BPM con flauta, laúd, bajo y percusión; efectos para seleccionar, mover, disparar, golpear, derrota, cambio de turno y victoria. La música baja al pausar.
- **Feedback:** salto al mover, daño flotante, partículas doradas o carmesí, destello en casilla y unidad, y sacudida corta del tablero.

Los briefs históricos de `docs/superpowers/` se conservan como referencia de las primeras versiones y no describen el estado actual.

## Ajustes y accesibilidad

El panel `AJUSTES` tiene cuatro pestañas y guarda los cambios al instante en `user://settings.json` (escritura segura con copia `.bak`).

| Pestaña | Opciones |
|---|---|
| Audio | Volumen general, música, efectos y silenciar todo (`M`) |
| Vídeo | Pantalla completa (`F11`) y V-Sync |
| Juego | Sacudida de pantalla (0–100 %) y reducir destellos |
| Controles | Reasignar fin de turno, girar tablero, nueva partida, silenciar y pantalla completa; si una tecla ya está en uso, se intercambian |

`RESTABLECER` devuelve los ajustes y teclas a los valores de fábrica. Clic, `Esc` y `Enter`/`Espacio` quedan fijos para mover, atacar, pausar y confirmar.

## Validación y QA

Las pruebas automatizadas vigentes y la checklist de prueba manual están en [QA y playtest](qa-playtest.md). Antes de publicar una versión se ejecutan las suites headless (`test_tactics`, `test_update`, `test_multiplayer`, `test_disconnect`), `--check-only` sobre los scripts tocados, la compilación de Windows y Android, la verificación del APK y una revisión visual en ventana real.

## Roadmap y decisiones abiertas

Pendientes acordados en [`todo.md`](../todo.md):

- **Aplazado:** Game Master estilo D&D (control de enemigos y NPCs, narración, tiradas, encuentros ajustables) y reclutamiento fuera de batalla (el Mercenario queda reservado).
- **Pendiente:** guardado y reconexión tras reiniciar la app, firma de código en Windows y Play Store, invitación sin abrir puertos, nombres personalizados, más habilidades y clases, IA con magos y habilidades, iniciativa con dados, mapas más grandes y objetivos alternativos.

## Decisiones registradas

| ADR | Decisión |
|---|---|
| [ADR-0001](adr/0001-chebyshev-y-ataque-manual.md) | Distancia Chebyshev universal, Arquero 1–3, ataque manual en aventura e IA con pathfinding BFS |
| [ADR-0002](adr/0002-iniciativa-por-unidad.md) | Turnos individuales por iniciativa determinista, con turno propio para invocaciones |
| [ADR-0003](adr/0003-gestion-de-desconexiones.md) | Pausa automática al desconectarse un cliente, espera o continuar sin jugador, y reconexión en la misma sesión |
| [ADR-0004](adr/0004-actualizacion-automatica.md) | Actualización automática desde GitHub Releases con SHA-256 y política de versiones |
| [ADR-0005](adr/0005-fuente-del-sistema.md) | Fuente del sistema por defecto en toda la interfaz; fuentes OFL conservadas sin uso activo |
| [ADR-0006](adr/0006-pvp-clasico-contrato-separado.md) | PvP clásico con contrato separado de la aventura |
| [ADR-0007](adr/0007-demo-sin-version-1-0.md) | El proyecto sigue siendo demo; no hay versión 1.0 sin decisión explícita |
| [ADR-0008](adr/0008-notas-de-release-solo-cambios-de-la-version.md) | Notas de release y changelogs solo con los cambios de cada versión |
| [ADR-0009](adr/0009-web-de-documentacion-en-github-pages.md) | Documentación publicada como web estática en GitHub Pages desde `docs/` |
| [ADR-0010](adr/0010-escaramuza-local-1v1-y-extras.md) | Escaramuza local 1v1 por defecto con bots aliados y enemigos extra configurables |
| [ADR-0011](adr/0011-actualizacion-con-changelog-y-reinicio-manual.md) | El panel de actualización espera a `REINICIAR`/`INSTALAR` con el changelog visible |
| [ADR-0012](adr/0012-resaltado-de-unidad-activa-en-tablero.md) | Casilla dorada pulsante y marcador sobre la unidad activa en el tablero |
| [ADR-0013](adr/0013-salas-guardadas-codigo-y-upnp.md) | Salas guardadas locales con código `REINOS-…` (IPv4+puerto+CRC-8) y apertura de puerto por UPnP con respaldo |

## Documentos relacionados

- [QA y playtest](qa-playtest.md): checklist manual, reportes del equipo y verificación automatizada.
- [Roadmap](../todo.md): pendientes y decisiones aplazadas.
- [Changelogs](../changelogs/README.md): cambios de cada versión publicada.
- [Versiones y releases](https://enddox.github.io/los-cuatro-reinos/releases.html): descargas y notas publicadas en GitHub.
- [README](../README.md): cómo ejecutar, exportar y probar el proyecto.
- [Dirección de arte](https://github.com/Enddox/los-cuatro-reinos/blob/main/docs/art-direction-brief.md): paleta, formas y contrato técnico de los recursos visuales.

## Historial de este documento

- **2026-12-24:** primera versión alineada con la demo v0.4.0.
- **2026-12-25:** v0.5.0: escaramuza local 1v1 por defecto con bots aliados y enemigos extra configurables.
- **2026-12-25:** v0.5.1: el panel de actualización muestra el changelog y espera a `REINICIAR` o `INSTALAR`.
- **2026-12-25:** v0.5.2: resaltado de la unidad activa en el tablero para cualquier bando.
- **2026-12-25:** v0.6.0: salas guardadas con códigos `REINOS-…` y apertura automática de puerto por UPnP.
