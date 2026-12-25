# ADR-0010: Escaramuza local 1v1 por defecto con bots aliados y enemigos extra

- Fecha: 2026-12-25
- Estado: Aceptada
- Versión: 0.5.0 (issue #23)
- Relacionado: [GDD](../GDD.md#modos-de-juego)

## Contexto

En la aventura local con un solo jugador, la demo obligaba a jugar un 2v2 con un compañero controlado por la IA. El jugador pidió que el modo solo empiece como un **1v1** (un héroe contra un enemigo) y que, si lo desea, pueda añadir bots aliados y enemigos extra antes de iniciar. El tamaño de la escaramuza dependía del número de héroes (`max(2, héroes)`), así que el generador y las reglas no permitían elegir enemigos de forma independiente.

## Decisión

- **Solo local (1 jugador):** por defecto 1 héroe humano contra 1 enemigo, sin compañero IA.
- **Dos jugadores locales:** mantienen 2v2 por defecto (2 héroes humanos contra 2 enemigos).
- **Lobby local:** añade dos contadores:
  - `BOTS ALIADOS`: de 0 a `MAX_PLAYERS − jugadores locales` (máximo 4 héroes en total). El Bot 1 en solo usa los selectores de raza/clase de la segunda fila (por defecto Elfo Arquero); los bots adicionales usan plantillas por defecto (Enano Guerrero, Humano Mago). Con 2 jugadores locales, el Bot 1 usa la plantilla Elfo Arquero y el Bot 2 Enano Guerrero.
  - `ENEMIGOS`: de 1 a 6 (`BattlefieldGenerator.MAX_ENEMIES`), independiente del número de héroes.
- Al alternar `JUGADORES LOCALES`, si los enemigos seguían en el valor por defecto (1 en solo, 2 con dos jugadores), se actualizan al nuevo valor por defecto; si el jugador los personalizó, se respetan. Los bots se recortan si superan el máximo permitido.
- Reiniciar la aventura local conserva los héroes aliados y la cantidad de enemigos configurados. Volver a abrir la sala local reinicia los valores a 1v1.
- `BattlefieldGenerator.generate(map_seed, hero_count, enemy_count)` y `AdventureGame.reset_adventure(seed, heroes_spec, enemy_count)` aceptan una cantidad explícita de enemigos. Las llamadas sin ese argumento conservan el comportamiento anterior de mínimo 2 enemigos (usado por el modo en línea y pruebas existentes).
- El mapa de respaldo del generador amplía sus casillas de salida para soportar hasta 6 enemigos.
- El modo en línea conserva su contrato 2v2 y añade un compañero IA cuando el anfitrión inicia solo.

## Alternativas consideradas

- **Mantener el 2v2 obligatorio en solo:** contradecía la petición de un 1v1 por defecto.
- **Enemigos siempre iguales a héroes:** impedía añadir enemigos extra sin añadir bots aliados.
- **Contadores sin límite:** el tablero 8×8 tiene zonas de salida acotadas (hasta 4 héroes por `MAX_PLAYERS` y 6 enemigos por `MAX_ENEMIES`); se eligieron límites comprobados por el generador.
- **Quitar los selectores del segundo héroe:** habría eliminado la configuración de raza/clase del Bot 1 en solo; se reutiliza esa fila con la etiqueta `BOT 1`.

## Consecuencias

- La aventura local en solo empieza en 1v1 y puede escalar hasta 4 héroes contra 6 enemigos desde la sala.
- La lista de la sala muestra cada héroe y bot con su raza y clase, y el subtítulo y el estado resumen el enfrentamiento (`1v1`, `2v1`, `3v3`, etc.).
- El registro y el panel de información listan a todos los aliados controlados por la IA.
- `tests/test_tactics.gd` cubre el generador con 1–6 enemigos, el lobby local 1v1 por defecto, los contadores de bots y enemigos, el reinicio que conserva la configuración y el 2v2 por defecto con dos jugadores locales.
