# ADR-0003: Pausa, espera y continuar sin jugador ante desconexiones

- Fecha: 2026-12-24
- Estado: Aceptada
- Versión: 0.2.0 (issue #3)
- Relacionado: [GDD](../GDD.md#en-línea-y-desconexiones)

## Contexto

Si un cliente se desconectaba durante un combate en línea, la partida podía quedar trabada en su turno o seguir con unidades que ya no tenían jugador. El anfitrión necesitaba decidir qué hacer sin perder el estado de la partida.

## Decisión

- Al detectar la desconexión de un cliente durante el combate, la partida se pausa: se detienen turnos, temporizadores de la IA y la entrada, y el estado queda congelado y visible.
- El anfitrión elige entre `SEGUIR ESPERANDO` (la pausa continúa y puede decidir más tarde) y `CONTINUAR SIN EL JUGADOR`.
- `CONTINUAR SIN EL JUGADOR` retira inmediatamente todos los héroes e invocaciones del jugador del tablero, de la lista de unidades y de la cola de turnos.
- El cliente puede volver a `UNIRSE` mientras el anfitrión espera: al reconectarse con la misma IP y puerto recupera su lugar y la partida se reanuda automáticamente.
- Mientras la partida está en pausa nadie puede actuar.
- La reconexión cubre la misma sesión del cliente; reconectar tras cerrar y reabrir la app queda pendiente.

## Alternativas consideradas

- **Expulsar al jugador automáticamente:** rápida, pero impedía esperar una reconexión breve y sorprendía al anfitrión.
- **Dejar la partida corriendo sin el cliente:** podía consumir turnos de unidades sin jugador o romper la cola.
- **Retirar solo el héroe y dejar sus invocaciones:** se descartó; las invocaciones son unidades propias del jugador y quedaban inactivas.

## Consecuencias

- Existe una pantalla de pausa específica y dos botones de decisión para el anfitrión.
- La retirada de unidades está cubierta por `tests/test_disconnect.gd` + `net_reconnect_client.gd` (42 + 14 comprobaciones).
- El guardado de partida y la reconexión tras reiniciar la app siguen en el roadmap.
