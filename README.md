# Chess

Juego de ajedrez completo en Godot 4.7.2, local y sin dependencias externas. Las piezas, el tablero y la interfaz se dibujan en tiempo de ejecución con GDScript y recursos vectoriales propios.

## Qué incluye

- **Reglas completas**: movimientos legales de todas las piezas, enroque corto y largo, captura al paso, promoción con elección entre dama, torre, alfil y caballo, jaque, jaque mate y ahogado.
- **Tablas**: regla de 50 movimientos, triple repetición, material insuficiente y ahogado.
- **Modos**: 2 jugadores en el mismo equipo y 1 jugador contra la CPU como blancas o como negras.
- **CPU con tres niveles**: Easy (profundidad 1), Normal (profundidad 2) y Hard (profundidad 3, búsqueda alfa-beta con quiescencia en un hilo aparte para no congelar la interfaz).
- **Interfaz**: selección por clic con resaltado de casillas legales, último movimiento y rey en jaque; historial en notación algebraica (SAN); deshacer; girar el tablero; pausa; menú; pantalla completa.
- **Deshacer**: retrocede una jugada en 2 jugadores y la jugada humana más la respuesta de la CPU en modo CPU.
- **Notación**: el motor genera SAN (incluye desambiguación, enroque, promoción, `+` y `#`) y exporta/importa FEN.

## Controles

| Acción | Control |
| --- | --- |
| Seleccionar pieza y mover | Clic en la pieza y clic en una casilla resaltada |
| Deshacer | `U` o botón `UNDO` |
| Nueva partida | `N` o botón `NEW` |
| Girar tablero | `F` o botón `FLIP` |
| Pausa / menú | `Esc` o botón `MENU` |
| Pantalla completa | `F11` |
| Salir desde el menú principal | `Esc` |

## Cómo ejecutarlo

```powershell
$godot = 'D:\Godot\Godot_v4.7.2-stable_win64_console.exe'
$proj  = 'D:\Godot\Chess'

# Importar recursos
& $godot --headless --path $proj --editor --quit

# Jugar con ventana
& 'D:\Godot\Godot_v4.7.2-stable_win64.exe' --path $proj

# Reglas, IA, interfaz y flujo de escena
& $godot --headless --path $proj --script res://tests/test_chess.gd

# Perft profundo de posiciones de referencia
& $godot --headless --path $proj --script res://tests/test_perft.gd
```

## Estructura

- `scripts/chess_engine.gd`: motor puro de reglas, generación de movimientos legales, FEN, SAN, historial, repeticiones y perft. Sin nodos.
- `scripts/chess_move.gd`: datos de una jugada y sus banderas.
- `scripts/chess_ai.gd`: evaluación material + tablas de posición y búsqueda alfa-beta con quiescencia.
- `scripts/chess_style.gd`: paleta y estilos de controles.
- `scripts/piece_art.gd`: dibujo vectorial procedural de las seis piezas.
- `scripts/board_view.gd`: dibujo del tablero, coordenadas, resaltados y detección de clic.
- `scripts/chess_main.gd`: flujo de menú, partida, IA en hilo, promoción, pausa y resultado.
- `scenes/main.tscn`: escena raíz.
- `tests/test_chess.gd`: pruebas headless de reglas, SAN, tablas, IA y flujo de interfaz.
- `tests/test_perft.gd`: perft de posiciones estándar (inicio, Kiwipete y posiciones 3 a 6).

## Validación

- `test_chess.gd`: 232 comprobaciones, 0 fallos.
- `test_perft.gd`:
  - Inicio profundidad 4: 197281.
  - Kiwipete profundidad 3: 97862.
  - Posición 3 profundidad 4: 43238.
  - Posición 4 profundidad 3: 9467.
  - Posición 5 profundidad 3: 62379.
  - Posición 6 profundidad 3: 89890.

## Pendiente de prueba manual

- Partidas completas en la ventana real con ratón y teclado, en especial la CPU en nivel Hard.
- Revisión visual del escalado y de la pantalla completa en el monitor del usuario.

## Fuera de alcance por ahora

- Reloj de ajedrez, guardado de partidas, exportación PGN a la interfaz, análisis de posiciones y juego online.
