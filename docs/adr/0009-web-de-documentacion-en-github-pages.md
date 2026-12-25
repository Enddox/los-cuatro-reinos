# ADR-0009: Web de documentación estática en GitHub Pages

- Fecha: 2026-12-24
- Estado: Aceptada
- Contexto: issue #19
- Relacionado: [GDD](../GDD.md) · [QA y playtest](../qa-playtest.md)

## Contexto

El equipo consultaba el diseño en `README.md`, `todo.md`, changelogs y notas de release dispersos. No existía un GDD actualizado ni un lugar único con decisiones (ADR), roadmap, QA y versiones. El equipo quería una web navegable, alojada en GitHub y revisable mediante issues, ramas y pull requests, con acceso a releases y changelogs.

## Decisión

- La documentación vive como **Markdown dentro del repositorio** (`docs/GDD.md`, `docs/adr/*.md`, `docs/qa-playtest.md`, `todo.md`, `changelogs/game/*.md`) para revisarla y editarla con el mismo flujo de issues, ramas y PRs que el código.
- Un script sin dependencias externas, `tools/build_docs.py`, genera el HTML estático en `docs/` (páginas, índice de ADR, changelogs, roadmap, portada, buscador e índice JSON) con un tema Dark Gothic coherente con el juego.
- El HTML generado se versiona en `main` y GitHub Pages publica la carpeta `docs/` como sitio estático con `.nojekyll`.
- Un workflow de GitHub Actions (`.github/workflows/docs-pages.yml`) ejecuta `python tools/build_docs.py --check` en PRs y pushes para verificar que las fuentes, el HTML generado y los enlaces internos estén sincronizados.
- La página de versiones y releases combina un listado estático generado desde los changelogs con un listado en vivo desde la API pública de GitHub Releases; si la API falla, queda el listado estático.
- El buscador funciona en el navegador sobre un índice JSON generado. La web no carga CDN, fuentes externas ni dependencias de terceros.

## Alternativas consideradas

- **Jekyll nativo de GitHub Pages:** limitaba el control del tema y del buscador; además, el diseño debía parecerse al juego.
- **Sitio externo (Notion, wiki, CMS):** separaba la documentación del repositorio y complicaba el flujo de PRs.
- **Solo Markdown en GitHub:** no daba una vista unificada de GDD, ADR, roadmap, changelogs y releases.

## Consecuencias

- Toda edición de documentación pasa por PR; el CI ejecuta `python tools/build_docs.py --check` y bloquea el PR si falta regenerar el HTML o hay un enlace roto.
- La URL pública es `https://enddox.github.io/los-cuatro-reinos/` y se actualiza al fusionar en `main`.
- `README.md` y `AGENTS.md` documentan la URL y los comandos de edición y compilación.
