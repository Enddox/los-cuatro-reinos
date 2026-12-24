# Aventura en línea y cooperativa — diseño (2026-12-23)

## Intención y por qué

El juego pasa de PVP local de 2 jugadores con 3 unidades por bando a una aventura
cooperativa en línea: un anfitrión hospeda, los demás se conectan; cada jugador lleva a su
héroe (raza + clase); el mapa y los enemigos se generan proceduralmente; los enemigos usan
IA simple. El modo PVP local se conserva como «Prueba local».

## Objetivos

- Crear/unirse a partida por IP y puerto (ENet, anfitrión autoritativo).
- Sala de espera con un héroe por jugador y elección de raza y clase.
- Héroe = única unidad principal del jugador; puede ganar más unidades solo invocando
  (Mago) o reclutando un NPC mercenario del mapa.
- Campo de batalla y enemigos procedurales con semilla; conectividad garantizada.
- IA enemiga simple: ataca si puede; si no, se acerca o busca casilla para atacar.
- Turnos por rondas: héroes actúan → enemigos (IA) actúan → siguiente ronda. Auto-pase
  cuando al equipo no le quedan acciones.

## No objetivos (para esta entrega)

- Game Master: aplazado; documentado en `todo.md`.
- Iniciativa con dados, habilidades narrativas, persistencia de partida, servidor dedicado
  o relay NAT.
- Física/animaciones nuevas.

## Restricciones

- Godot 4.8, GDScript, sin plugins. Tests headless existentes siguen en verde.
- `scratch` PVP local intacto (482 checks actuales como base).
- Sin assets nuevos de terceros; se reutiliza el skin gótico y los sprites actuales.

## Diseño

- **Datos**: `AdventureData` (razas: Humano, Elfo, Enano, Orco; clases: Guerrero, Arquero,
  Mago). Mago puede invocar Espíritu (10 PV, 5 ATQ, 1 DEF, 4 MOV, alcance 1; máx. 2 por
  dueño) en casilla adyacente libre, gastando su acción. Mercenario (16/7/2/4/1) empieza sin
  dueño; un héroe adyacente lo recluta (gasta la acción del héroe).
- **Generador**: `BattlefieldGenerator.generate(seed, hero_count)`: estanque, adoquines,
  rocas, spawns abajo (héroes), arriba (enemigos: `hero_count + 1`), un mercenario; BFS
  garantiza que todo esté conectado; determinista por semilla.
- **Reglas**: `AdventureGame extends TacticsGame`; `owner_id`, `race`, `kind`, `label` en
  `TacticsUnit`; invocación, reclutamiento, dueño, ganador (héroes vencen si mueren todos
  los enemigos; pierden si caen todos los héroes); snapshot/apply_snapshot.
- **IA**: `EnemyAI.plan_action(game, unit)`: atacar objetivo de menor PV si está en rango;
  si no, buscar casilla alcanzable desde la que ataque; si no, moverse para acercarse.
- **Red**: `OnlineSession` (ENet, RPC): host crea servidor (puerto configurable), clientes
  se unen por IP:puerto; lobby sincronizado; intenciones cliente→servidor; snapshots
  servidor→clientes (estado completo + evento para feedback + log + busy).
- **UI**: menú con Crear partida, Unirse (IP/puerto), Aventura local (1 héroe), Prueba local
  PVP y Ajustes; sala de espera con lista de jugadores y selector de raza/clase; HUD
  reutilizado; resaltados nuevos para invocar (violeta) y reclutar (verde).
- **GM**: fuera de esta entrega; `todo.md`.

## Flujo aprobado por el jugador

Dirección aprobada con las excepciones: héroe único por jugador con raza/clase elegidas;
unidades extra solo por invocación o reclutamiento; GM al final (a `todo.md`); enemigos con
IA simple; mapas y enemigos procedurales.
