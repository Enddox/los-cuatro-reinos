# Los Cuatro Reinos

Táctico PVP por turnos para dos jugadores en el mismo equipo, hecho en Godot 4.8. El Reino del Alba (Azul) y el Reino del Ocaso (Rojo) se disputan el campo con dos clases, **Guerrero** y **Arquero**, y un único ataque básico. No hay IA, armas, habilidades ni objetos.

La vista es un diorama pixel-art isométrico 2:1 con piezas y escenarios propios.

## Cómo se juega

- **Objetivo**: derrotar a todas las unidades del reino enemigo.
- **Turnos**: Azul y Rojo se alternan en el mismo equipo.
- **Acción de unidad**: selecciona una unidad lista y muévela a una casilla azul; después puedes atacar a un enemigo rojo si está en alcance. Si no quieres atacar, haz clic fuera de un objetivo o pulsa `Esc` para esperar. También puedes atacar sin moverte si ya tienes un enemigo en rojo.
- **Fin del turno**: pulsa `FIN TURNO` o `E`; las unidades que no actuaron no se gastan.
- **Terreno**: el agua y las rocas bloquean el movimiento. Los puentes de piedra son transitables. Los ataques no dependen de la línea de visión.
- Cada unidad puede actuar una vez por turno.

### Clases

| Clase | PV | ATQ | DEF | MOV | Alcance |
| --- | ---: | ---: | ---: | ---: | ---: |
| Guerrero | 24 | 9 | 3 | 4 | 1 (cuerpo a cuerpo) |
| Arquero | 18 | 8 | 1 | 4 | 2 (a distancia, no puede atacar adyacente) |

El daño de un ataque básico es `max(1, ATQ - DEF)`. Cada equipo empieza con 2 Guerreros y 1 Arquero.

## Controles

| Acción | Control |
| --- | --- |
| Seleccionar unidad / mover / atacar | Clic izquierdo |
| Esperar o cancelar selección | `Esc` |
| Pausa | `Esc` sin selección o botón `MENÚ` |
| Fin del turno | Botón `FIN TURNO` o `E` |
| Reiniciar partida | Botón `REINICIAR` o `N` |
| Girar tablero | Botón `GIRAR` o `F` |
| Silenciar / activar audio | `M` |
| Pantalla completa | `F11` |
| Ajustes | Botón `AJUSTES` en el menú o la pausa |
| Salir desde el menú principal | `Esc` |

## Cómo ejecutarlo

```powershell
$godot = 'D:\Godot\Godot_v4.8-stable_win64_console.exe'
$proj  = 'D:\Godot\LosCuatroReinos'

# Importar recursos
& $godot --headless --path $proj --editor --quit

# Jugar con ventana
& 'D:\Godot\Godot_v4.8-stable_win64.exe' --path $proj

# Tests headless
& $godot --headless --path $proj --script res://tests/test_tactics.gd
```

## Estructura

- `scripts/tactics_game.gd`: reglas puras PVP, mapa, movimiento BFS, combate, turnos y victoria. Sin nodos ni IA.
- `scripts/tactics_unit.gd`: datos de una unidad.
- `scripts/unit_art.gd`: carga de sprites pixel-art de unidades.
- `scripts/board_view.gd`: mapa isométrico 2:1, terreno, rocas, unidades, barras de vida, animación de movimiento, feedback de golpe y selección.
- `scripts/game_style.gd`: paleta y estilos del HUD.
- `scripts/settings_store.gd`: carga/guardado JSON versionado y seguro de los ajustes.
- `scripts/tactics_main.gd`: flujo de menú, selección, ataques, audio, pausa, resultado, ajustes y HUD.
- `scenes/main.tscn`: escena raíz de 1280×720.
- `assets/units/*.png`: sprites pixel-art originales de Guerrero y Arquero para Azul y Rojo (24×24, escalados ×3).
- `assets/audio/*.wav`: tema original en bucle y efectos de sonido generados localmente.
- `tools/generate_unit_sprites.py`: generador local de sprites con Pillow.
- `tools/generate_audio.py`: generador local del tema y los SFX con Python estándar.
- `tests/test_tactics.gd`: pruebas headless de reglas, combate, turnos, audio, animaciones, picking isométrico y flujo de interfaz.

## Identidad y presentación

- **Reinos**: Azul es el Reino del Alba y Rojo el Reino del Ocaso. El HUD y el banner de turno usan esos nombres.
- **Audio**: tema de 16 compases a 100 BPM con flauta, laúd, bajo y percusión; efectos para seleccionar, mover, disparar, golpear, derrota, cambio de turno y victoria. La música se reproduce en bucle, baja al pausar y se puede silenciar con `M`.
- **Feedback**: las unidades saltan al moverse; los ataques muestran daño flotante, partículas, destello en la casilla, flash en la unidad y sacudida corta del tablero.
- **Arte**: regenerar sprites con `python tools/generate_unit_sprites.py`; regenerar audio con `python tools/generate_audio.py`.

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

- `test_tactics.gd`: 409 comprobaciones, 0 fallos (incluye ajustes, persistencia, rebinding con conflicto, audio, bucle de música, silencio con `M`, picking isométrico, animación de movimiento y feedback de ataque).
- `--check-only` en los 6 scripts, importación headless y escena headless sin errores.
- Revisión visual en ventana real del menú, banner de turno, movimiento y golpe.

## Pendiente de prueba manual

- Partidas PVP completas con ratón y teclado, escuchando música y efectos en tus altavoces.
- Valorar equilibrio de daño, volumen percibido, intensidad de la sacudida y escalado en pantalla completa.
