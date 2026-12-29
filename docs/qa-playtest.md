# QA y playtest de la demo

Estado de las pruebas manuales, los reportes del equipo y la verificación automatizada de la demo vigente (**v0.7.2**). Los bugs concretos se registran como issues en GitHub; este documento resume el estado y la checklist de prueba.

## Cómo reportar un bug

1. Busca primero en [issues](https://github.com/Enddox/los-cuatro-reinos/issues) si ya existe uno igual.
2. Abre un issue con etiqueta `bug` (o `enhancement` para mejoras, `documentation` para documentación).
3. Incluye:
   - versión instalada (aparece en el menú: `VERSIÓN ACTUAL · vX.Y.Z`) y plataforma (Windows o Android);
   - modo de juego (aventura local, online, PVP clásico) y número de jugadores;
   - pasos para reproducir y qué esperabas frente a qué ocurrió;
   - si es un mapa procedural, la semilla que sale en el registro (`Campo procedural · semilla N`);
   - captura o video si ayuda a ver el problema.
4. No pegues IPs públicas, tokens ni datos personales en issues o capturas.

## Estado de reportes del equipo

| Reporte | Versión donde se observó | Síntoma | Estado | Seguimiento |
|---|---|---|---|---|
| Aliado/IA atascado | Anterior a v0.4.0 | La IA y el compañero podían quedarse esperando detrás de rocas, agua o unidades; el Arquero tenía un punto ciego en casillas adyacentes | Corregido en v0.4.0 (issue #15, PR #16) | Pendiente de confirmar con la partida o semilla concreta de Danilo; si reaparece, abrir issue con esa semilla |
| Notas de release con texto redundante | v0.1.0–v0.4.0 | Las notas repetían funcionalidades de versiones anteriores y frases de «sin cambios» | Corregido en las notas publicadas (issue #17, PR #18) | Regla escrita en `AGENTS.md` y ADR-0008 |
| Actualizador se reiniciaba solo | v0.5.0 | Al terminar la descarga, el juego se cerraba para instalar sin dejar leer el changelog | Corregido en v0.5.1 (issue #29) | El panel espera a `REINICIAR`/`INSTALAR` con el changelog desplazable |
| Unidad activa difícil de localizar | v0.5.1 | En turnos de jugador, bots o enemigos, el tablero no destacaba la pieza activa sin seleccionarla | Corregido en v0.5.2 (issue #33) | Casilla dorada pulsante y marcador sobre la barra de vida de la unidad activa |
| Menú y sala con gameplay de fondo | v0.5.2 | El menú principal y la sala de espera se dibujaban sobre el tablero y el HUD de combate | Corregido en v0.5.3 (issue #39) | Pantalla de menú propia con `MenuBackdrop`; el tablero y el HUD solo se ven en partida |

| Pícaro, Lancer y Healer invisibles | v0.7.0 | Las tres clases nuevas no tenían textura y no se dibujaban en el tablero | Corregido en v0.7.1 (issue #46) | Sprites propios en Azul y Rojo; `UnitArt` carga las seis clases |

| Suerte sumaba en raza y clase | v0.7.1 | Suerte recibía puntos de raza/clase y no debía | Corregido en v0.7.2 (issue #48) | Suerte siempre 0 desde raza/clase; los 5 puntos van a Fuerza, Destreza e Inteligencia |

Los reportes nuevos se añaden a esta tabla cuando se confirmen y se enlazan con su issue.

## Checklist de prueba manual (v0.7.2)

Las casillas se marcan cuando se prueban en la versión publicada; hasta entonces quedan sin marcar. Las pruebas automatizadas cubren la lógica y esta lista cubre lo que pide ojos, ratón o un dispositivo real.

### Reglas y combate

- [ ] Movimiento en 8 direcciones: una diagonal cuesta 1 punto igual que un paso recto.
- [ ] Con 4 MOV se puede mover 2, atacar y seguir moviendo con los 2 puntos restantes.
- [ ] El Arquero puede disparar a un enemigo adyacente y a uno a distancia 3; `Disparo certero` llega a 3 casillas.
- [ ] `ATACAR` en aventura resalta todas las casillas rojas dentro del alcance, estén ocupadas o vacías.
- [ ] Atacar una casilla vacía gasta la acción, muestra «FALLO» y no daña a nadie.
- [ ] Atacar a un aliado aplica daño normal, sale en el registro y puede provocar la derrota si cae el último héroe.
- [ ] `Segundo aliento` cura 6 PV y no está disponible a PV completo; `Invocar Espíritu` coloca el Espíritu en una casilla adyacente libre (máx. 2) y actúa en un turno posterior.
- [ ] La IA enemiga y los aliados IA rodean rocas o agua en lugar de quedarse esperando; el Arquero no se traba con enemigos pegados.
- [ ] En aventura, la unidad activa (héroe, bot aliado o enemigo) se distingue con casilla dorada pulsante y marcador sobre la barra de vida, aunque no esté seleccionada; con «reducir destellos» queda fijo.
- [ ] Victoria al caer todos los enemigos y derrota al caer todos los héroes (las invocaciones no cuentan como héroes).
- [ ] PVP clásico: turnos individuales intercalados por Destreza (azul, rojo, azul…), sin menú de acciones ni puntos gastables; cada unidad se mueve una vez y ataca una vez; al terminar pasa sola a la siguiente y `FIN TURNO`/`E` pasa antes.

### Escaramuza local

- [ ] `AVENTURA LOCAL` con 1 jugador abre la sala con `JUGADORES LOCALES: 1`, `BOTS ALIADOS: 0`, `ENEMIGOS: 1` y subtítulo `1v1`; al iniciar hay 1 héroe y 1 enemigo, sin compañero IA.
- [ ] Añadir bots aliados (0–3) actualiza las filas de la sala; el Bot 1 usa los selectores de raza y clase y los bots extra usan plantillas (Enano Guerrero, Humano Mago).
- [ ] Cambiar `ENEMIGOS` entre 1 y 6 y comprobar que la partida respeta la cantidad y el subtítulo (por ejemplo, `3v3`).
- [ ] Con 2 jugadores locales, la sala parte de 2v2; añadir un bot y un enemigo extra da 3v3.
- [ ] `REINICIAR` conserva los bots y enemigos configurados; volver al menú y reabrir la sala en solo restablece 1v1.
- [ ] `BOTS ALIADOS` en el máximo permitido vuelve a 0; `ENEMIGOS` en 6 vuelve a 1.

### En línea y desconexiones

- [ ] Dos jugadores en LAN: crear partida, unirse por IP local, elegir raza y clase, iniciar y jugar hasta el final.
- [ ] Partida con 3 o 4 jugadores: cada héroe recibe su turno según el orden por Destreza y no puede ordenar unidades ajenas.
- [ ] Anfitrión solo: se añade un compañero IA (Elfo Arquero) y la partida es 2v2.
- [ ] Desconexión de un cliente en combate: se pausa la partida; `SEGUIR ESPERANDO` mantiene la pausa y `CONTINUAR SIN EL JUGADOR` retira sus unidades.
- [ ] Reconexión del cliente con la misma IP y puerto durante la pausa: recupera su lugar y la partida sigue.
- [ ] Por Internet con reenvío del puerto UDP 7777 o VPN: la conexión funciona y el anfitrión recibe el aviso del firewall.
- [ ] Cierre o salida del anfitrión: los clientes vuelven al menú con aviso.

### Clases de Rango 1

- [ ] La sala local y en línea permite ciclar seis clases: Guerrero, Mago, Pícaro, Arquero, Lancer y Healer.
- [ ] Pícaro: Ataque furtivo golpea a un enemigo adyacente con +3 de daño e ignora DEF; no alcanza a distancia 2.
- [ ] Lancer: Estocada alcanza a distancia 2 con +2 de daño y falla al intentar distancia 3.
- [ ] Healer: Plegaria cura 5 PV a la Healer y a los aliados a 2 casillas o menos; no cura enemigos ni aliados a distancia 3; se desactiva si nadie en radio tiene PV perdidos.
- [ ] Guerrero, Arquero y Mago conservan sus habilidades y stats.
- [ ] Las seis clases tienen sprite visible en Azul y Rojo tanto en el tablero como en el panel de héroe.
- [ ] La Prueba local PVP mantiene sus unidades fijas de Guerrero y Arquero.
- [ ] El Rango 2 y la evolución de clases no aparecen en esta versión.

### Dado, atributos y orden de turno

- [ ] La sala y el panel de héroe muestran Fuerza, Destreza, Inteligencia y Suerte; raza + clase suman 10 puntos fijos solo entre Fuerza, Destreza e Inteligencia, y Suerte siempre vale 0.
- [ ] El panel de unidad muestra nivel, atributos y PV/ATQ/DEF/MOV derivados (por ejemplo, Elfo Arquero: 22/12/5/5).
- [ ] Al iniciar cualquier combate aparece la tirada de Destreza con dado d20, desglose `dado + DES = total` y tope 20.
- [ ] Si dos unidades empatan, solo ellas repiten la tirada hasta romper el empate y el orden final queda visible.
- [ ] El orden se conserva en las rondas siguientes y puede intercalar azul y rojo.
- [ ] Al invocar un Espíritu, tira Destreza al aparecer, entra en la cola sin robar el turno del Mago y actúa después.
- [ ] El dado se puede acelerar o saltar con clic o `Espacio`; con «reducir destellos» se muestra fijo.
- [ ] En línea, anfitrión y clientes ven las mismas tiradas y el mismo orden; el anfitrión es la autoridad.
- [ ] Las decisiones pendientes del equipo no alteran aún el combate: daño determinista, sin efecto mecánico de 1/20 y sin XP de enemigos.

### Plataformas, UI y actualización

- [ ] Windows x64: descomprimir el ZIP de la release, abrir `LosCuatroReinos.exe` y jugar una aventura local completa.
- [ ] Android arm64: instalar el APK, jugar en horizontal con controles táctiles y confirmar que se ve legible.
- [ ] Menú principal y sala de espera: solo su contenido y el fondo gótico; no se ve el tablero ni el HUD de combate. Al iniciar una partida aparecen tablero y HUD, y al volver al menú desaparecen otra vez.
- [ ] Menú: `VERSIÓN ACTUAL · v0.7.2` visible; `ACTUALIZAR` se resalta y muestra aviso si hay una versión nueva; sin novedad o sin red queda normal.
- [ ] Al terminar la descarga, el panel sigue abierto con el changelog desplazable y el botón `REINICIAR` (Windows) o `INSTALAR` (Android); el juego no se cierra ni instala hasta pulsarlo.
- [ ] Actualización desde v0.7.1 a v0.7.2: leer el changelog y pulsar `REINICIAR` (Windows) o `INSTALAR` (Android); tras reiniciar, el menú muestra la versión nueva.
- [ ] Ajustes: cambios de audio, vídeo, sacudida/destellos y reasignación de teclas; se guardan al reabrir el juego y `RESTABLECER` los devuelve a fábrica.
- [ ] Fuente del sistema legible en títulos, HUD, registro y ajustes; identidad Dark Gothic sin cian ni rejilla.
- [ ] `GIRAR`/`F`, `M`, `F11`, `N`/`REINICIAR`, pausa con `Esc`.

## Verificación automatizada vigente

Ejecutada el 2026-12-28 sobre la v0.7.2:

| Suite | Resultado |
|---|---|
| `tests/test_tactics.gd` | 971 comprobaciones, 0 fallos |
| `tests/test_update.gd` + `tests/update_fixture_server.py` | 83 comprobaciones, 0 fallos |
| `tests/test_multiplayer.gd` + `tests/net_client.gd` | 36 + 52 comprobaciones, 0 fallos |
| `tests/test_disconnect.gd` + `tests/net_reconnect_client.gd` | 42 + 14 comprobaciones, 0 fallos |
| `--check-only` en scripts | Correcto en todos los scripts |

En cada publicación se comprueba la release contra la API real de GitHub: `UpdateService` detecta la versión nueva con SHA-256 válido y las descargas responden `HTTP 200`.

## Decisiones pendientes con el equipo

Estas decisiones están documentadas y no se implementan hasta hablarlas con el equipo:

- Momentos y efectos de tiradas activas y pasivas: trampas, investigación, escape, botín,
  condiciones y qué atributo usa cada una. Solo están implementadas la tirada de orden y la
  de invocación.
- Efecto mecánico del 1 natural y del 20 natural (el dado ya los destaca).
- Si los ataques y habilidades tiran d20 contra DEF o si el combate sigue determinista.
- Fórmula y valores de la XP que dan los enemigos (no será exponencial).

## Pendiente de prueba manual

- Partidas en línea entre dos equipos físicos en LAN e Internet (con reenvío de puerto UDP).
- Partida en línea de 3 o 4 personas reales y decisiones de pausa con varios desconectados.
- Partidas completas de PVP y aventura con ratón y teclado, escuchando música y efectos.
- Valorar equilibrio de atributos, razas/clases, nivel, orden por Destreza, dificultad de la IA y escalado en pantalla completa.
- Confirmar el arreglo de la IA con la semilla o partida reportada por Danilo.
- Probar la escaramuza local con bots aliados y enemigos extra en Windows y Android.
- Revisar la animación del dado d20 en Windows y Android y confirmar que «reducir destellos» muestra la tarjeta fija.
- Confirmar tiradas de Destreza, empates y orden intercalado en una partida en línea entre dos equipos.
- Jugar una aventura completa con Pícaro, Lancer y Healer en Windows y Android.
