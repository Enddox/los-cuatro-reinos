# ADR-0007: El proyecto sigue siendo demo; no hay versión 1.0

- Fecha: 2026-12-24
- Estado: Aceptada
- Relacionado: [GDD](../GDD.md#resumen) · [Roadmap](../GDD.md#roadmap-y-decisiones-abiertas)

## Contexto

Los Cuatro Reinos se publica como demo pública desde v0.1.0 y recibe cambios por versiones de parche o menores. El responsable del proyecto indicó que no debe declararse versión 1.0 ni asumirse que el juego está terminado. Además, el rol de Game Master estilo D&D y el reclutamiento fuera de batalla están aplazados.

## Decisión

- El proyecto se identifica como **demo** en el README, el menú, las releases y la documentación.
- La versión avanza con parches para arreglos y cambios publicados, y puede avanzar la menor para funcionalidades nuevas.
- No se anuncia ni se etiqueta una versión 1.0 hasta que el responsable lo decida de forma explícita.
- El Game Master y el reclutamiento en batalla no se implementan sin pedido explícito; el Mercenario queda reservado en datos para un futuro reclutamiento fuera de combate.

## Alternativas consideradas

- **Etiquetar 1.0 al completar la demo 2v2:** se descartó; faltan guardado, más contenido, firma y diseño del Game Master.
- **Quitar las etiquetas de demo de las releases:** daría una expectativa de producto terminado que no corresponde.

## Consecuencias

- Las notas de release, la web de documentación y el menú muestran la etiqueta de demo y la versión vigente.
- Las ideas futuras viven en `todo.md` sin convertirse en compromisos de entrega.
