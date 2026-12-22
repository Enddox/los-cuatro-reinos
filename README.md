# Los Cuatro Reinos

Táctico PVP por turnos hecho en Godot 4.7.2, local y para dos jugadores en el mismo equipo. Solo hay dos clases, **Guerrero** y **Arquero**, y cada unidad únicamente puede moverse y usar su ataque básico. No hay IA, armas, habilidades ni objetos.

La vista es un diorama pixel-art isométrico 2:1 con piezas y escenarios propios, inspirado en el estilo visual de los tácticos retro.

## Cómo se juega

- **Objetivo**: derrotar a todas las unidades del reino enemigo.
- **Equipos**: Azul y Rojo se alternan los turnos en el mismo equipo.
- **Turno**: selecciona una unidad lista y muévela a una casilla azul; después puedes atacar a un enemigo rojo si está en alcance. Si no quieres atacar, haz clic fuera de un objetivo o pulsa `Esc` para esperar. También puedes atacar sin moverte si ya tienes un enemigo en rojo.
- **Fin del turno**: pulsa `FIN TURNO` o la tecla `E` cuando quieras; las unidades que no actuaron no se gastan.
- **Terreno**: el agua y las rocas bloquean el movimiento. Los puentes de piedra son transitables. Los ataques no dependen de la línea de visión.
- Cada unidad puede actuar una vez por turno (mover y atacar cuentan como una sola acción).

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
| Pantalla completa | `F11` |
| Salir desde el menú principal | `Esc` |

## Cómo ejecutarlo

```powershell
$godot = 'D:\Godot\Godot_v4.7.2-stable_win64_console.exe'
$proj  = 'D:\Godot\LosCuatroReinos'

# Importar recursos
& $godot --headless --path $proj --editor --quit

# Jugar con ventana
& 'D:\Godot\Godot_v4.7.2-stable_win64.exe' --path $proj

# Tests headless
& $godot --headless --path $proj --script res://tests/test_tactics.gd
```

## Estructura

- `scripts/tactics_game.gd`: reglas puras PVP, mapa, movimiento BFS, combate, turnos y victoria. Sin nodos ni IA.
- `scripts/tactics_unit.gd`: datos de una unidad.
- `scripts/unit_art.gd`: carga de sprites pixel-art de unidades.
- `scripts/board_view.gd`: mapa isométrico 2:1, terreno, rocas, unidades, barras de vida y selección.
- `scripts/game_style.gd`: paleta y estilos del HUD.
- `scripts/tactics_main.gd`: flujo de menú, selección, ataques, pausa, resultado y HUD.
- `scenes/main.tscn`: escena raíz de 1280×720.
- `assets/units/*.png`: sprites pixel-art originales de Guerrero y Arquero para Azul y Rojo (24×24, escalados ×3).
- `tools/generate_unit_sprites.py`: generador local de los sprites con Pillow.
- `tests/test_tactics.gd`: pruebas headless de reglas, combate, turnos, picking isométrico y flujo de interfaz.

## Arte

Los sprites de unidades se generan con `tools/generate_unit_sprites.py` (Pillow) y se dibujan con filtro nearest. Para regenerarlos:

```powershell
python tools/generate_unit_sprites.py
```

## Validación

- `test_tactics.gd`: 348 comprobaciones, 0 fallos (incluye picking isométrico en 64 casillas, con 7 puntos interiores por casilla, tablero normal y girado, hover y clic).
- `--check-only` en los 6 scripts, importación headless y escena headless sin errores.

## Pendiente de prueba manual

- Partidas PVP completas con ratón y teclado en la ventana real.
- Valorar el equilibrio de daño, la claridad de los resaltados azul/rojo y el escalado en pantalla completa.
