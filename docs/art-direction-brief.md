# Art direction brief — Los Cuatro Reinos (Medieval Dark Gothic)

## Game frame

- Player fantasy: dos reinos medievales, el Alba y el Ocaso, disputándose un campo de
  batalla de piedra al anochecer.
- Core verbs: seleccionar unidad, mover por casillas, atacar, terminar turno.
- Engine and renderer: Godot 4.8, GL Compatibility, 2D.
- Target platforms: escritorio (ventana 1280×720, escalable).
- Camera/view/facing: diorama isométrico 2:1 fijo, unidades pixel-art de perfil.
- Native viewport and common display scale: 1280×720 base, `canvas_items`, `keep`.
- Typical asset size on screen: sprites 24×24 escalados ×3 (72 px); casillas 116×66 px;
  texturas de UI 9-patch de 32–160 px de origen.

## Visual system

- Shape language: arcos ojivales, rosetones, remates y escudos; placas de UI con esquinas
  achaflanadas y remaches en diamante.
- Silhouette priorities: unidad > casilla resaltada > objetivo marcado > decoración de fondo.
- Value structure: fondo casi negro (L≈4–8 %), tablero en valores medios oscuros (L≈15–35 %),
  unidades y resaltados como focos claros; texto hueso sobre piedra oscura.
- Palette roles and exact swatches:
  - Fondo: `#07060a`, `#150d12`; ventanas/arquitectura `#1a2036`, `#3a1218`.
  - Piedra/hierro: `#17131b`, `#1f1a24`, `#2d2632`, `#584c46`, `#68524a`.
  - Oro viejo: `#4a361b`, `#8f6b34`, `#c9a24a`, `#e7c268`.
  - Carmesí: `#2c0b0f`, `#501417`, `#70201f`, `#963c2e`.
  - Hueso/texto: `#e8d9be`, `#b3a596`, `#7d7169`.
  - Equipos: Alba `#7fa9de`, Ocaso `#d85a48`.
  - Terreno: hierba `#38452f`/`#46543a`, adoquín `#453f4b`/`#57505c`,
    foso `#142c36`/`#1d3b45`, musgo `#27352a`/`#6f835e`.
- Materials and surface cues: piedra pizarra con grano fino, hierro forjado con remaches,
  oro viejo con brillo superior izquierdo, terciopelo carmesí en botón primario y ribbon.
- Edge/line treatment: contorno negro de 1 px, biseles de 1 px, sin degradados suaves
  (bandas de píxel).
- Lighting direction and contrast: luz cálida tenue desde arriba-izquierda; sombras frías
  violáceas; fondo sin rejilla ni halo tecnológico.
- Detail density and focal hierarchy: pocas decoraciones de fondo, texturas de UI densas en
  esquinas y limpias en el centro.
- Motion character: sobria; el banner aparece sobre un ribbon con fundido.
- Explicit exclusions: cian neón, azul eléctrico, rejilla, halo radial, plataforma metálica,
  tipografía sans en títulos, emojis.

## Technical contract

- Asset dimensions/aspect: 9-patch UI en PNG con márgenes fijos (panel 20, panel_inset 10,
  botones 16, ribbon 28/16, slider 5); `divider` 320×9.
- Alpha/background: PNG RGBA con transparencia real (esquinas achaflanadas y ribbon).
- Grid/tile/frame size: píxel nativo 1:1; sin escalado fraccionario en el asset.
- Anchor/pivot/baseline: N/A para 9-patch; sprites de unidad anclados abajo-centro.
- Filtering/mipmaps/compression: filtro nearest, sin mipmaps, PNG sin compresión con pérdida.
- Color space: sRGB.
- Texture/poly/material budgets: 17 texturas de UI < 2 KB cada una; 3 familias tipográficas OFL.
- Naming and folders: `assets/ui/<name>.png`, `assets/fonts/<Family>-<Style>.ttf`,
  `assets/units/<team>_<class>.png`.

## Visual target

- Approved seed/reference paths: `assets/ui/panel.png`, `assets/ui/button_primary_normal.png`,
  `tools/generate_gothic_ui.py` (fuente de verdad regenerable).
- Required do/don't examples: sí piedra + oro + carmesí + hueso; no cian ni paneles planos.
- Native-scale gameplay capture: capturas de menú, partida y ajustes revisadas en ventana real.
- Approval owner/date: pendiente de revisión del jugador (2026-12-23).
