# ADR-0016: Seis clases base de Rango 1

- Fecha: 2026-12-28
- Estado: Aceptada
- Versión: 0.7.0 (issue #44)
- Relacionado: [GDD](../GDD.md#clases-atributos-y-estadísticas)

## Contexto

La demo tenía tres clases jugables: Guerrero, Arquero y Mago. El jugador definió seis
clases base para el Rango 1: Guerrero, Mago, Pícaro, Arquero, Lancer y Healer. La evolución
y las clases especializadas de Rango 2 quedan fuera de esta etapa.

## Decisión

- Las seis clases están en `AdventureData.CLASS_ORDER` y en `TacticsGame.UnitClass`, por lo
  que se pueden elegir al crear héroes locales y en línea.
- Cada clase aporta 5 puntos de atributo repartidos solo entre Fuerza, Destreza e
  Inteligencia (sumados a los 5 de la raza), un atributo principal, stats base, alcance y una
  habilidad propia que gasta la acción. Suerte queda siempre en 0 salvo equipamiento.

| Clase | Fue | Des | Int | Suer | PV | ATQ | DEF | MOV | Alcance | Atributo principal | Habilidad |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|---|
| Guerrero | 2 | 1 | 2 | 0 | 24 | 9 | 3 | 4 | 1 | Fuerza | Segundo aliento: cura 6 PV a sí mismo |
| Arquero | 1 | 2 | 2 | 0 | 18 | 8 | 1 | 4 | 1–3 | Destreza | Disparo certero: +2 de daño e ignora DEF |
| Mago | 2 | 1 | 2 | 0 | 14 | 7 | 0 | 4 | 1–2 | Inteligencia | Invocar Espíritu en casilla adyacente |
| Pícaro | 2 | 2 | 1 | 0 | 16 | 8 | 1 | 4 | 1 | Destreza | Ataque furtivo: +3 de daño e ignora DEF |
| Lancer | 2 | 2 | 1 | 0 | 22 | 9 | 2 | 4 | 1–2 | Fuerza | Estocada: ataque a alcance 2 con +2 de daño |
| Healer | 1 | 2 | 2 | 0 | 16 | 6 | 1 | 4 | 1–2 | Inteligencia | Plegaria: cura 5 PV a la Healer y a aliados a 2 casillas o menos |

- Las fórmulas de stats (que usan Fuerza, Destreza e Inteligencia), crecimiento exponencial,
  XP y orden por `d20 + Destreza` de
  [ADR-0015](0015-dado-d20-atributos-y-orden-de-turno.md) se aplican igual a las seis clases.
- **Plegaria** usa el objetivo propio (`self`) y cura a todas las unidades aliadas vivas
  dentro de un radio Chebyshev de 2, incluida la Healer. Se desactiva si nadie en ese radio
  tiene PV perdidos.
- **Ataque furtivo** reutiliza el ataque de habilidad a enemigo con `bonus: 3` e
  `ignore_def: true`; **Estocada** usa `bonus: 2` y el alcance 2 de la Lancer.
- La Prueba local PVP clásica mantiene sus unidades fijas de Guerrero y Arquero, sin elegir
  clase ni raza.
- Los enemigos generados siguen usando Guerrero y Arquero hasta que la IA use habilidades o
  se decida su roster; las seis clases ya están disponibles para héroes y bots aliados.

## Fuera de alcance

- Sistema de evolución y clases especializadas de Rango 2.
- IA enemiga que use habilidades de Pícaro, Lancer o Healer.
- Equipamiento que modifique atributos.

## Consecuencias

- La sala de espera permite ciclar las seis clases y muestra la descripción de cada una.
- `tests/test_tactics.gd` cubre las tablas de atributos de las seis clases, el rango 1–4 de
  los atributos finales, las stats de ejemplo y las habilidades nuevas (Plegaria, Ataque
  furtivo y Estocada).
- El Rango 2 queda anotado como pendiente en `todo.md`.
