# ADR-0001: Distancia Chebyshev, Arquero 1–3, ataque manual e IA con pathfinding

- Fecha: 2026-12-24
- Estado: Aceptada
- Versión: 0.4.0 (issue #15)
- Relacionado: [GDD](../GDD.md#reglas-de-combate-de-la-aventura)

## Contexto

En las pruebas de la demo aparecieron tres problemas de reglas y de IA:

- Moverse en diagonal costaba más que hacerlo en línea recta, aunque el tablero se percibía como una cuadrícula de ocho direcciones.
- El Arquero tenía un punto ciego adyacente por su distancia mínima, y su alcance máximo era menor que el esperado.
- La IA usaba distancia Manhattan codiciosa: cuando una roca, agua o unidad bloqueaba la línea directa, no encontraba una casilla que redujera la distancia y se quedaba esperando. El Arquero aliado también se bloqueaba cuando un enemigo se le pegaba.
- En la aventura se pidió poder atacar a cualquier casilla dentro del alcance, como en una mesa de rol, en lugar de limitar el ataque a enemigos.

## Decisión

1. **Chebyshev en todo:** todas las distancias de movimiento, ataque e IA usan `max(|Δfila|, |Δcol|)`. El movimiento BFS y las invocaciones usan ocho direcciones (`MOVE_DIRECTIONS`); cada paso, también en diagonal, cuesta 1 punto. El generador procedural conserva cuatro direcciones (`DIRECTIONS`) para no alterar los mapas.
2. **Arquero:** `min_range = 1` (sin punto ciego) y `max_range = 3`, en aventura y PVP. `Disparo certero` también usa alcance 3.
3. **Ataque manual en aventura:** `ATACAR` resalta todas las casillas dentro del alcance, ocupadas o vacías. Permite atacar a un enemigo (daño normal), a un aliado (fuego amistoso con daño normal y registro explícito) o a una casilla vacía (gasta la acción, muestra «FALLO» y no daña). Las habilidades siguen apuntando solo a enemigos. El PvP clásico conserva objetivos solo enemigos.
4. **Settle de unidad:** una unidad no se termina sola por no tener enemigos al alcance; sigue teniendo la acción manual disponible mientras no la haya gastado y exista alguna casilla en su rango.
5. **IA:** `EnemyAI` usa Chebyshev, elige la casilla de ataque por coste real de movimiento y, si no puede atacar, usa un mapa de distancia BFS de múltiples orígenes sobre terreno transitable para rodear obstáculos.

## Alternativas consideradas

- **Solo cambiar la IA sin tocar las reglas de distancia:** dejaba el problema de percepción diagonal y el punto ciego del Arquero.
- **Permitir atacar solo a enemigos y aliados, no a casillas vacías:** menos libertad de la pedida para la aventura.
- **Aplicar el ataque manual también al PvP clásico:** habría roto el contrato clásico por equipos; se descartó.
- **Usar A* con coste por terreno:** innecesario; todo el terreno transitable cuesta 1, así que BFS da la ruta mínima.

## Consecuencias

- Todas las distancias y rangos se vuelven consistentes en movimiento, ataque, habilidades e IA.
- El ataque manual gasta la acción igual que el ataque normal; atacar al vacío o a un aliado tiene consecuencias reales en el turno.
- Las invocaciones pueden colocarse en las 8 casillas adyacentes libres (`summon_tiles` usa `MOVE_DIRECTIONS`).
- La IA deja de quedarse atascada detrás de muros o agua en los casos cubiertos por las pruebas (`tests/test_tactics.gd`, 870 comprobaciones).
- Queda pendiente confirmar con la semilla o partida concreta de Danilo si aparece algún otro caso de bloqueo.
- El paso diagonal solo exige que la casilla de destino sea transitable; no se aplica recorte de esquinas.
