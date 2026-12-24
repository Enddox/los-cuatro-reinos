# Identidad Medieval Dark Gothic — Plan de implementación

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Sustituir la identidad sci-fi del juego por una identidad medieval Dark Gothic coherente en fondo, tablero, casillas, HUD y menús.

**Architecture:** Paleta y tipografía centralizadas en `GameStyle`; skin 9-patch pixel-art generada por `tools/generate_gothic_ui.py` en `assets/ui/`; fuentes OFL en `assets/fonts/`; el tablero redibuja su fondo, laterales, casillas, rocas y barras en `board_view.gd`; `tactics_main.gd` aplica los estilos a HUD y overlays.

**Tech Stack:** Godot 4.8 (GDScript), Python 3.12 + Pillow 13, fuentes OFL de Google Fonts.

**Spec:** `docs/superpowers/specs/2026-12-23-identidad-medieval-dark-gothic-design.md`

## Global Constraints

- No cambiar reglas, datos, textos funcionales, controles ni audio.
- Los tests existentes deben seguir pasando; `main._status_label.get_theme_color("font_color") == GameStyle.TEAM_RED`.
- Todo asset nuevo es propio y regenerable; fuentes solo OFL con su licencia en `assets/fonts/`.
- Resolución base 1280×720.

## Review Focus

- Texto de botones HUD (11–12 px) sigue cabiendo en 360 px de ancho.
- Overlay de ajustes 820 px con contenido de 4 pestañas no se desborda con la nueva tipografía.
- Contraste de texto hueso/gris sobre piedra oscura ≥ 4.5:1 en cuerpo.
- Las casillas resaltadas siguen distinguiéndose entre sí sobre hierba/agua/adoquín oscuros.
- El banner de turno y su ribbon se desvanecen juntos sin bloquear clics.

---

### Task 1: Fuentes OFL, skin de UI gótica, icono y registro de arte

**Files:**
- Create: `assets/fonts/*` (PirataOne-Regular, GrenzeGotisch, CrimsonText ×4, OFL-*.txt)
- Create: `tools/generate_gothic_ui.py`, `assets/ui/*.png`
- Create: `docs/art-direction-brief.md`, `assets/asset-manifest.json`
- Modify: `icon.svg`

- [ ] Descargar fuentes OFL y licencias; verificar tamaño y cabecera TTF.
- [ ] Escribir `tools/generate_gothic_ui.py` (determinista, semilla fija) que genere:
      `panel`, `panel_inset`, `button_{normal,hover,pressed,disabled,focus}`,
      `button_primary_{normal,hover,pressed,disabled}`, `ribbon`, `slider_track`,
      `slider_fill`, `grabber`, `grabber_hl`, `divider`.
- [ ] Ejecutar el generador y revisar hoja de contacto con `asset_report.py`.
- [ ] Reescribir `icon.svg` como ventana gótica con rosetón.
- [ ] Importar con `godot --headless --path . --editor --quit`.

### Task 2: GameStyle gótico

**Files:** Modify `scripts/game_style.gd`; tests en `tests/test_tactics.gd` (`_test_gothic_identity`).

**Interfaces (produces):**
- `GameStyle.title_font() -> Font`, `heading_font(weight: int = 650) -> Font`,
  `body_font(italic: bool = false, bold: bool = false) -> Font`
- `panel_style(pad_h: int = 0, pad_v: int = 0) -> StyleBoxTexture`,
  `inset_style(pad_h: int = 0, pad_v: int = 0) -> StyleBoxTexture`,
  `ribbon_style() -> StyleBoxTexture`
- `make_divider() -> TextureRect`, `apply_slider_style(slider: HSlider) -> void`
- `make_label(text, font_size, color, alignment, font: Font = null) -> Label`
- `make_button(...)` con fuentes y texturas góticas; `make_toggle_button(...)` pressed = primario.
- Constantes nuevas: `ACCENT_GOLD` (sustituye `ACCENT_CYAN`), paleta oscura cálida, `TEAM_BLUE`, `TEAM_RED`.

- [ ] Test primero: fuentes cargan, texturas existen, styleboxes son `StyleBoxTexture`,
      paleta oscura/dorada (falla con el código actual).
- [ ] Implementar paleta, fuentes y helpers de estilo.
- [ ] Test en verde.

### Task 3: HUD y overlays en tactics_main.gd

**Files:** Modify `scripts/tactics_main.gd`.

- [ ] `_make_hud_panel` usa `panel_style()`; `log_panel` y `content_panel` usan `inset_style()`.
- [ ] Títulos/encabezados con `title_font()`/`heading_font()`; cuerpo con `body_font()` vía `make_label`.
- [ ] Menú, pausa, resultado y ajustes: título Pirata One, divisor, botones góticos, sliders estilizados.
- [ ] Banner de turno: ribbon como hijo `show_behind_parent` del label; se desvanece con él.
- [ ] Test de escena: fuente del banner es Pirata One y el ribbon existe.

### Task 4: Tablero Dark Gothic

**Files:** Modify `scripts/board_view.gd`.

- [ ] Fondo: gradiente negro-violáceo, ventanas lancetadas tenues a los lados, arco gótico/motivos,
      ascuas flotantes; sin rejilla ni halo azul.
- [ ] Laterales de sillería oscura con arcos ciegos; casillas de hierba de cementerio, adoquines
      con juntas, foso oscuro, tierra; rocas/monolitos oscuros con musgo y cruz tallada.
- [ ] Resaltados azul estandarte/carmesí/oro/hueso; barras de vida con marco de hierro y escudete.
- [ ] Partículas y popups en oro/carmesí.

### Task 5: README, verificación completa y capturas

**Files:** Modify `README.md`.

- [ ] Actualizar identidad visual, fuentes y herramientas en README.
- [ ] `godot --headless --path . --script res://tests/test_tactics.gd` → 0 fallos.
- [ ] `--check-only` en los 6 scripts, importación y escena headless sin errores.
- [ ] Capturas reales de menú, partida, selección, ajustes, pausa y resultado; iterar contraste/tamaños.
- [ ] Commit.
