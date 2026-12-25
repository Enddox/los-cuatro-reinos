# ADR-0012: Resaltado de la unidad activa en el tablero

- Fecha: 2026-12-25
- Estado: Aceptada
- Versión: 0.5.2 (issue #33)
- Relacionado: [GDD](../GDD.md#experiencia-interfaz-y-arte)

## Contexto

En la aventura cada unidad actúa en su propio turno según su iniciativa. El banner y el panel lateral decían qué unidad tenía el turno, pero en el tablero no había ninguna marca si la unidad no estaba seleccionada. En turnos de bots aliados o enemigos, o al empezar el turno de un héroe, costaba encontrar la pieza activa entre varias unidades parecidas.

## Decisión

- `TacticsBoardView` tiene una casilla activa (`active_square`) independiente de la selección.
- `TacticsMain._sync_board` la actualiza con `AdventureGame.active_unit()` mientras la partida sigue en curso, para cualquier bando: héroe humano, bot aliado o enemigo.
- En el tablero, la casilla activa se dibuja con relleno dorado suave, contorno dorado y un segundo contorno que pulsa; sobre la unidad activa aparece un marcador dorado con forma de rombo y puntero, por encima de su barra de vida.
- El resaltado no depende de tener la unidad seleccionada ni de abrir el menú de acciones; si se selecciona, el resaltado de selección se suma al activo.
- Con la opción de accesibilidad «reducir destellos», el pulso y el balanceo del marcador quedan fijos.
- Al terminar la partida (victoria o derrota) o fuera de la pantalla de juego, `active_square` vuelve a `-1` y se detiene el proceso de pulso del tablero.
- La Prueba local PVP clásica mantiene su turno por equipo sin unidad activa individual.

## Alternativas consideradas

- **Seleccionar automáticamente la unidad activa:** abría el menú de acciones antes de que el jugador mirara el tablero y cambiaba el flujo actual.
- **Solo cambiar el color de la barra de vida:** poco visible entre varias unidades y sin señalar la casilla.
- **Resaltar la casilla con el mismo estilo que la selección:** se confundía con la unidad ya seleccionada; se usó un contorno pulsante y un marcador sobre la pieza.

## Consecuencias

- En cualquier turno de aventura se ve de un vistazo qué casilla y qué unidad actúan.
- El tablero mantiene el pulso solo mientras hay una unidad activa; el consumo es un redibujado por fotograma durante el combate.
- `tests/test_tactics.gd` cubre el resaltado en turno de héroe humano (sin seleccionar y seleccionado), bot aliado, enemigo, victoria y apagado del pulso.
- La revisión visual en ventana real confirma el resaltado en turno de jugador y de enemigo.
