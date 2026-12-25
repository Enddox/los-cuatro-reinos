# ADR-0014: Menú principal independiente del gameplay

- Fecha: 2026-12-25
- Estado: Aceptada
- Versión: 0.5.3 (issue #39)
- Relacionado: [GDD](../GDD.md#experiencia-interfaz-y-arte)

## Contexto

El menú principal y la sala de espera se dibujaban encima del tablero y del HUD de combate. Detrás de los botones se veía el campo procedural, los paneles laterales, el banner de turno y el registro, como si la partida ya estuviera en marcha. El menú debe ser una pantalla propia, como en la mayoría de los juegos, y el gameplay solo debe verse durante la partida.

## Decisión

- `MenuBackdrop` (`scripts/menu_backdrop.gd`) dibuja un fondo gótico estático con degradado oscuro, ventanas lancetadas, halos cálidos, ascuas y ceniza. No incluye tablero ni HUD.
- `TacticsMain._apply_screen_visibility()` oculta `BoardView`, los cinco paneles del HUD, el banner de turno y los menús de acciones cuando la pantalla no es `Screen.GAME`. Solo los muestra durante la partida.
- El menú principal y la sala de espera usan fondos semitransparentes sobre `MenuBackdrop`, de modo que se leen como pantallas propias.
- El pie del menú muestra solo controles del menú (`F11: pantalla completa · Esc en el menú cierra el juego`). Los controles de combate siguen en el HUD de la partida.
- La pausa, el resultado y el panel de actualización se mantienen como superposiciones del combate.

## Alternativas consideradas

- **Tapar el tablero con un rectángulo opaco:** el HUD seguía existiendo por debajo y sus botones podían recibir foco o clics. Se oculta todo el árbol de gameplay.
- **Reutilizar el fondo de `BoardView` sin dibujar el tablero:** arrastraba la geometría del diorama. `MenuBackdrop` conserva la identidad Dark Gothic sin elementos de juego.

## Consecuencias

- El menú principal y la sala muestran solo su contenido y un fondo decorativo.
- `tests/test_tactics.gd` comprueba la visibilidad en el menú, el paso por la sala, el inicio de partida y la vuelta al menú.
- La revisión visual en ventana real confirma el menú, la sala y el combate.
