# ADR-0006: La Prueba local PVP clásica mantiene un contrato separado

- Fecha: 2026-12-24
- Estado: Aceptada
- Reafirmada en: 0.4.0
- Relacionado: [GDD](../GDD.md#prueba-local-pvp-modo-clásico)

## Contexto

La demo nació con una Prueba local PVP por equipos, Azul contra Rojo, con dos Guerreros y un Arquero por bando. Después se añadió la aventura cooperativa con razas, clases, habilidades, puntos de movimiento gastables, menú de acciones e iniciativa por unidad. Algunos cambios de reglas de la aventura podían filtrarse al PVP y alterar su comportamiento clásico.

## Decisión

La Prueba local PVP conserva su propio contrato:

- Turnos por equipo, no por unidad; sin `INIC`.
- Cada unidad puede moverse una vez hasta su `MOV` y luego atacar, o atacar sin moverse, una vez por turno.
- Sin menú de acciones, sin puntos de movimiento gastables, sin habilidades y sin invocaciones.
- El turno pasa solo cuando el equipo activo no tiene ninguna acción posible; `FIN TURNO` o `E` permite pasar antes.
- Los objetivos de ataque son solo enemigos; el ataque manual a casillas vacías o aliados es exclusivo de la aventura.
- Sí comparte las reglas generales de distancia Chebyshev (8 direcciones, diagonal a coste 1) y el alcance 1–3 del Arquero, porque afectan a todas las distancias del juego.

Cualquier cambio de aventura no debe alterar este contrato sin una decisión explícita.

## Alternativas consideradas

- **Unificar PVP y aventura en un solo modo:** habría eliminado el PVP clásico que ya se probaba y cambiado su ritmo por equipos.
- **Aplicar también el ataque manual al PVP:** se descartó para no complicar el modo clásico.

## Consecuencias

- Las pruebas de PVP clásico y de aventura se mantienen por separado en `tests/test_tactics.gd`.
- Las mejoras de aventura (habilidades, iniciativa, ataque manual) no pasan al PVP sin pedido explícito.
