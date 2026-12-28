# Dado d20, atributos y orden Implementation Plan

> **For agentic workers:** Steps use checkbox (`- [ ]`) syntax for tracking. Native execution in this session.

**Goal:** Sustituir `INIC` por atributos, stats derivadas con nivel y orden de turno con d20 + Destreza, con dado visual y snapshot online.

**Architecture:** `AdventureData` concentra atributos, fórmulas, XP y dados; `AdventureGame` calcula la cola una vez al inicio y al invocar; `DiceRollOverlay` presenta las tiradas; `TacticsMain` coordina UI local/online. Las decisiones pendientes del equipo quedan documentadas en ADR-0015 y la web, sin implementarlas.

**Tech Stack:** Godot 4.8, GDScript, tests headless existentes, generador de docs Python estándar.

**Spec:** `docs/superpowers/specs/2026-12-28-dado-d20-atributos-y-orden-design.md`

## Global Constraints

- Godot 4.8, GDScript, sin plugins ni dependencias nuevas.
- PvP clásico mantiene reglas de acción clásicas; solo cambia el orden a unidades individuales intercaladas.
- En línea el anfitrión es autoridad; todo campo nuevo viaja en `to_snapshot()`/`apply_snapshot()`.
- Texto publicado revisado con `@humanizer`; textos en UTF-8 sin BOM.
- Las decisiones pendientes con el equipo no se implementan; se documentan.

## Review Focus

- Tiradas con empate: repetir solo empatados sin perder el orden de los demás y sin bucles infinitos.
- Invocación en cola: no roba el turno actual y actúa una sola vez.
- Snapshots antiguos/sin tiradas: no romper; recalcular o conservar orden.
- Headless: la animación del dado no bloquea tests ni el arranque de la IA.
- Reducción de destellos: tirada visible sin animación.

### Task 1: Reglas de atributos, stats, XP y d20

**Files:** `scripts/adventure_data.gd`, `scripts/dice_roll.gd`, `tests/test_tactics.gd`

- [ ] Escribir tests de atributos por raza+clase, stats nivel 1, crecimiento nivel 20, XP y d20 con tope 20, pasiva `10+atributo` y empates.
- [ ] Verificar que fallan.
- [ ] Implementar `AdventureData` (tablas aprobadas, `hero_attributes`, `hero_stats`, `xp_for_next_level`) y `DiceRoll`.
- [ ] Verificar verde.

### Task 2: Cola de turno en AdventureGame y snapshots

**Files:** `scripts/tactics_unit.gd`, `scripts/adventure_game.gd`, `tests/test_tactics.gd`

- [ ] Tests: cola única al inicio, empate con repetición, nueva ronda conserva cola, invocación tira e inserta, snapshot transporta atributos/nivel/tiradas/orden.
- [ ] Verificar rojo.
- [ ] Implementar campos de atributos/nivel/xp/tirada, sorteo con empates, preservar orden entre rondas, retirar `initiative`.
- [ ] Verificar verde.

### Task 3: UI, dado visual, IA, online y PvP

**Files:** `scripts/dice_roll_overlay.gd`, `scripts/tactics_main.gd`, `scenes/main.tscn`, `scripts/online_session.gd` (si hace falta), tests

- [ ] Crear overlay gótico d20 con secuencia, empate, 20/1, saltar, reducir destellos y modo headless.
- [ ] Integrar al inicio de aventura local/online, reinicio y invocaciones; bloquear input mientras dura.
- [ ] Mostrar atributos y nivel en paneles; quitar INIC; registrar tiradas.
- [ ] PvP clásico: orden individual intercalado por Destreza sin cambiar acciones clásicas.
- [ ] Verificar flujos locales, online y desconexión.

### Task 4: Documentación, web y release

**Files:** GDD, QA, README, AGENTS, ADR-0015, changelog, versión, docs generados

- [ ] Documentar aprobado y pendientes con el equipo en ADR-0015/GDD/QA visibles en la web.
- [ ] Subir versión a 0.6.0 (código Android 12), regenerar web y validar.
- [ ] Exportar Windows y Android, verificar, publicar release y comprobar Pages/juego abierto.
