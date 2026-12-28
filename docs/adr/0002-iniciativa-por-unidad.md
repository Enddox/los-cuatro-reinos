# ADR-0002: Turnos individuales por iniciativa

- Fecha: 2026-12-24
- Estado: Sustituida en el orden de turno por [ADR-0015](0015-dado-d20-atributos-y-orden-de-turno.md)
- Versión: 0.1.1
- Relacionado: [GDD](../GDD.md#turnos-y-orden-por-destreza)

## Contexto

La primera demo alternaba turnos por equipo. Eso hacía que un bando entero actuara seguido y que las unidades lentas o rápidas no se distinguieran en el orden de juego. Se quería que héroes, enemigos, compañero IA e invocaciones actuaran según su propia iniciativa, también en partidas en línea de tres o cuatro jugadores.

## Decisión

- Cada unidad tiene una estadística `INIC` y actúa en un turno individual.
- Al empezar cada ronda la cola se ordena por `INIC` descendente. Los empates favorecen al bando azul (héroes) y después al id de unidad.
- Terminar una unidad avanza exactamente a la siguiente unidad viva de la cola; nunca a todo el equipo.
- Las unidades de la IA resuelven su turno automáticamente con una pausa.
- Las invocaciones se insertan en la cola con su propia `INIC` y actúan en un turno separado, nunca dentro del turno de quien las invoca.
- El snapshot en línea incluye ronda, unidad activa, cola de turnos y `INIC`.
- La Prueba local PVP clásica queda fuera: mantiene turnos por equipo.

## Alternativas consideradas

- **Turnos por equipo en toda la aventura:** más simple, pero impedía que cada héroe en línea tuviera su propio turno y eliminaba el valor de `INIC`.
- **Iniciativa aleatoria con dados en cada ronda:** se dejó como idea futura en `todo.md`; la demo usa valores fijos y deterministas para facilitar pruebas y sincronización.
- **Que las invocaciones actúen en el mismo turno del invocador:** habría permitido doble acción inmediata; se prefirió un turno propio.

## Consecuencias

- La aventura y el PvP tienen flujos de turno distintos y documentados por separado.
- Cada héroe en línea recibe su propio turno según su `INIC`.
- Cualquier campo nuevo del estado de turno debe viajar en `to_snapshot()` y `apply_snapshot()`.
- La iniciativa con tiradas, desempates configurables o retrasar turno queda pendiente en el roadmap.
