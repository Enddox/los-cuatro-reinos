# Aventura en línea — Plan de implementación

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Pasar el juego a aventura cooperativa en línea (host/cliente), un héroe por jugador con raza y clase, invocaciones/reclutamiento, mapa y enemigos procedurales, IA simple, y GM aplazado en `todo.md`.

**Architecture:** `AdventureData` (razas/clases), `BattlefieldGenerator` (seed determinista), `AdventureGame extends TacticsGame` (reglas de aventura + snapshot), `EnemyAI`, `OnlineSession` (ENet + RPC). `tactics_main.gd` añade lobby, modo aventura local/en línea y reutiliza board/HUD; `board_view.gd` pinta resaltados de invocar/reclutar. El PVP local queda igual.

**Tech Stack:** Godot 4.8, GDScript, ENetMultiplayerPeer, tests headless, integración host+cliente en dos procesos.

**Spec:** `docs/superpowers/specs/2026-12-23-aventura-en-linea-design.md`

## Global Constraints

- Los 482 checks PVP actuales siguen pasando sin cambios de comportamiento.
- Sin GM en esta entrega; documentado en `todo.md`.
- Sin dependencias externas ni assets de terceros nuevos.

## Review Focus

- Un cliente no puede seleccionar ni mover unidades de otro jugador.
- La IA no cuelga el turno enemigo ni el paso de ronda.
- Un mapa procedural siempre conecta todos los spawns y el mercenario.
- Desconexión del anfitrión devuelve a los clientes al menú con mensaje.
- Auto-pase de héroes no entra en bucle si ambos bandos están bloqueados.

---

### Task 1: Datos de aventura, generador procedural y documento `todo.md`

**Files:** Create `scripts/adventure_data.gd`, `scripts/battlefield_generator.gd`, `todo.md`; modify `scripts/tactics_unit.gd` (+owner_id, race, kind, label), `scripts/tactics_game.gd` (owner_id en reset, add_unit, MAGE en enum/clases).

- [ ] Tests primero: `_test_adventure_data`, `_test_procedural_generation` (determinismo, conectividad BFS, spawns, variación, mercenario).
- [ ] Implementar datos, generador y `todo.md` (GM y pendientes).

### Task 2: Reglas de aventura, invocación, reclutamiento, victoria y snapshot

**Files:** Create `scripts/adventure_game.gd`; tests en `tests/test_tactics.gd`.

- [ ] Tests: heroes con stats raza+clase, `owner_id`, Spirit cap 2, invocar gasta acción, reclutar adyacente, derrota si caen todos los héroes, snapshot round-trip.
- [ ] Implementar `AdventureGame`.

### Task 3: IA enemiga simple

**Files:** Create `scripts/enemy_ai.gd`; métodos `execute_enemy_plan` en `AdventureGame`.

- [ ] Tests: ataca en rango al de menos PV; se mueve y ataca; se acerca; bloqueado espera.
- [ ] Implementar `EnemyAI`.

### Task 4: Red (OnlineSession)

**Files:** Create `scripts/online_session.gd`.

- [ ] Host/join ENet, señales de lobby/match/snapshot/intents/desconexión, RPCs.
- [ ] Integración host+cliente headless en dos procesos (`tests/test_multiplayer.gd` + `tests/net_client.gd`).

### Task 5: UI de menú, lobby, aventura local y HUD; board highlights

**Files:** Modify `scripts/game_style.gd` (line edit), `scripts/board_view.gd` (summon/recruit highlights), `scripts/tactics_main.gd` (menú, lobby, modo aventura local/en línea, IA turnos, feedback, resultado), `tests/test_tactics.gd` (flujo aventura local).

- [ ] Menú: Crear partida, IP/puerto + Unirse, Aventura local, Prueba local PVP, Ajustes.
- [ ] Lobby: lista, selector raza/clase, iniciar (host/local), salir.
- [ ] Flujo aventura: selección solo unidades propias, mover/atacar/invocar/reclamar, esperar, auto-pase+IA, banners, resultado, reinicio.
- [ ] Tests de escena: lobby local, Mago invoca, turno enemigo IA, vuelta a ronda 2, overlays.

### Task 6: README, verificación y limpieza

- [ ] README: nueva aventura en línea, controles, razas/clases, tests, comandos.
- [ ] Verificación: suite completa, check-only, integración multijugador, revisión visual en ventana.
- [ ] Commit.
