# ADR-0015: Dado d20, atributos y orden de turno por Destreza

- Fecha: 2026-12-28
- Estado: Aceptada (con decisiones pendientes de hablar con el equipo)
- Versión: 0.6.0 (issue #41)
- Relacionado: [GDD](../GDD.md#experiencia-interfaz-y-arte)

## Contexto

La aventura ordenaba los turnos con la estadística fija `INIC`, calculada por raza y clase. El
jugador quiere sustituirla por atributos al estilo D&D y por una tirada de d20 al inicio del
combate. Los atributos también deben servir para tareas difíciles y defensas pasivas, y las
stats actuales deben derivarse de ellos y crecer con el nivel.

## Decisión

### Atributos

- Fuerza, Destreza, Inteligencia y Suerte. Cada raza reparte 5 puntos y cada clase otros 5;
  cada héroe tiene 10 puntos fijos que no suben con el nivel. El equipamiento podrá
  modificarlos en una fase posterior.
- Reparto aprobado:

| Raza | Fuerza | Destreza | Inteligencia | Suerte |
|---|---:|---:|---:|---:|
| Humano | 1 | 1 | 1 | 2 |
| Elfo | 1 | 2 | 1 | 1 |
| Enano | 2 | 1 | 2 | 0 |
| Orco | 2 | 2 | 0 | 1 |

| Clase | Fuerza | Destreza | Inteligencia | Suerte |
|---|---:|---:|---:|---:|
| Guerrero | 2 | 1 | 1 | 1 |
| Arquero | 1 | 2 | 1 | 1 |
| Mago | 1 | 1 | 2 | 1 |

### Stats y nivel

- Stats actuales: PV, ATQ, DEF y MOV. A nivel 1:
  - PV = PV base de clase + Fuerza × 2.
  - ATQ = ATQ base de clase + atributo principal (Guerrero Fuerza, Arquero Destreza, Mago
    Inteligencia).
  - DEF = máximo 1, DEF base de clase + Destreza.
  - MOV = MOV base de clase + 1 si Destreza ≥ 4.
- Crecimiento exponencial por nivel:
  `stat(nivel) = stat(1) × (1 + 0,04 + atributo × 0,01)^(nivel − 1)`.
  PV escala con Fuerza, ATQ con el atributo principal y DEF con Destreza. MOV no crece con la
  fórmula. El cálculo interno usa decimales y se redondea al mostrar.
- XP para subir de nivel: `round(100 × 1,5^(nivel − 1))`. Los niveles no tienen tope.
- El equilibrio verificado a nivel 20 deja entre 1,8 y 5,1 golpes para derrotar a otro héroe
  del mismo nivel con daño determinista. Se revisará cuando el equipo defina ataques,
  habilidades y botín.

### Orden de turno y dado

- Se elimina `INIC` de datos, UI, cola, snapshots, tests y documentación.
- Al iniciar el combate cada unidad tira `d20 + Destreza` con tope 20. El orden va de mayor a
  menor y se conserva para todas las rondas.
- Si hay empate, repiten la tirada solo las unidades empatadas hasta que el orden quede
  definido.
- El orden es individual e intercalado en todos los modos (PvE, PvP, FFA): puede actuar azul,
  después rojo y después azul. La Prueba local PVP conserva sus reglas clásicas de acción
  (mover una vez y atacar una vez, sin menú de acciones ni puntos gastables), pero cada
  unidad tiene su propio turno por tirada de Destreza.
- Las invocaciones tiran `d20 + Destreza` al aparecer y entran en la cola sin robar el turno
  actual. Repiten si empatan con otra unidad.
- En línea, el anfitrión hace todas las tiradas y envía atributos, nivel, XP, resultado de
  cada dado, cola y orden en el snapshot. Los clientes reproducen la misma tirada.
- La presentación del dado es una capa gótica a pantalla completa con d20 2D, rebotes,
  suspenso, aviso de empate, destello dorado en 20 y carmesí en 1, salto con clic o Espacio,
  tarjeta fija con «reducir destellos» y salto automático en modo headless.

## Decisiones pendientes de hablar con el equipo

Estas decisiones están documentadas en la web, pero **no** se implementan todavía:

- **Momentos y efectos de tiradas activas y pasivas:** trampas, investigación, escape,
  botín, condiciones y qué atributo usa cada una. Solo están implementadas la tirada de
  orden al inicio del combate y la de invocación.
- **1 natural y 20 natural:** efecto especial pendiente de definir. El dado ya los destaca
  visualmente, pero no cambian reglas de juego.
- **Ataques y habilidades:** si tiran d20 contra DEF o si el combate sigue siendo
  determinista. Por ahora el daño sigue siendo `max(1, ATQ − DEF)`.
- **XP que dan los enemigos:** no será exponencial. Fórmula y valores pendientes; los
  enemigos todavía no otorgan XP en la partida.

## Alternativas consideradas

- **Mantener `INIC` y añadir atributos encima:** duplicaba fuentes de orden y no eliminaba
  la estadística que el jugador pidió retirar.
- **Desempate fijo por Destreza o id:** el jugador eligió repetir la tirada solo entre
  empatados, como en D&D.
- **Crecimiento lineal por nivel:** el jugador pidió crecimiento exponencial visible y
  niveles infinitos; se verificó que `k = 0,02` con atributos 0–7 desequilibraba, y se
  aprobó `4 % + atributo × 1 %` con atributos finales entre 0 y 4.

## Consecuencias

- `AdventureData` concentra atributos, stats derivadas, XP y dificultades; `DiceRoll` resuelve
  d20, tope 20, pasivas y orden con empates.
- `AdventureGame` y `TacticsGame` rollan la cola una vez al inicio, conservan el orden entre
  rondas y transportan las tiradas en el snapshot.
- `DiceRollOverlay` presenta la tirada; los tests headless la completan sin animación.
- `tests/test_tactics.gd` cubre atributos, tablas, stats de nivel 1 y 20, XP, d20 con tope,
  empate con repetición, orden intercalado, invocaciones y snapshot.
