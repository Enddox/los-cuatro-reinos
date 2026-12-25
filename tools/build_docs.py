#!/usr/bin/env python3
"""Genera la web estática de documentación de Los Cuatro Reinos en docs/.

Fuentes (Markdown, revisables por PR):
  - docs/GDD.md
  - docs/adr/*.md
  - docs/qa-playtest.md
  - todo.md
  - changelogs/game/v*.md

Salidas (HTML generado, versionado en docs/):
  - index.html, gdd.html, qa.html, roadmap.html, releases.html, search.html
  - adr/index.html, adr/<slug>.html
  - changelogs/index.html, changelogs/<tag>.html
  - assets/search-index.json y .nojekyll

Uso:
  python tools/build_docs.py          # regenera docs/
  python tools/build_docs.py --check  # valida que el HTML esté al día y los enlaces
"""

from __future__ import annotations

import argparse
import html
import itertools
import json
import posixpath
import re
import sys
from pathlib import Path
from typing import Dict, List, Optional, Tuple

REPO_ROOT = Path(__file__).resolve().parent.parent
DOCS_DIR = REPO_ROOT / "docs"
REPO_URL = "https://github.com/Enddox/los-cuatro-reinos"
REPO_BRANCH = "main"
SITE_URL = "https://enddox.github.io/los-cuatro-reinos/"
SITE_NAME = "Los Cuatro Reinos"

NAV_ITEMS = [
    ("home", "Inicio", "index.html", "Portada y accesos"),
    ("gdd", "GDD", "gdd.html", "Documento de diseño"),
    ("adr", "ADRs", "adr/index.html", "Decisiones de diseño"),
    ("qa", "QA y playtest", "qa.html", "Checklist y reportes"),
    ("roadmap", "Roadmap", "roadmap.html", "Pendientes"),
    ("changelogs", "Changelogs", "changelogs/index.html", "Historial de versiones"),
    ("releases", "Versiones y releases", "releases.html", "Descargas y API de GitHub"),
    ("search", "Buscar", "search.html", "Buscar en la documentación"),
]

ITEM_RE = re.compile(r"^(\s*)([-*+]|\d+\.)\s+(.*)$")
INLINE_COUNTER = itertools.count(1)


# ---------------------------------------------------------------------------
# Utilidades de texto y Markdown
# ---------------------------------------------------------------------------


def read_text(path: Path) -> str:
    text = path.read_text(encoding="utf-8")
    return text.replace("\r\n", "\n").replace("\r", "\n")


def write_text(path: Path, content: str) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(content.encode("utf-8"))


def esc(value: str) -> str:
    return html.escape(str(value), quote=False)


def attr(value: str) -> str:
    return html.escape(str(value), quote=True)


def plain_text(text: str) -> str:
    text = re.sub(r"```.*?```", " ", text, flags=re.S)
    text = re.sub(r"`([^`]*)`", r"\1", text)
    text = re.sub(r"!\[([^\]]*)\]\([^)]*\)", r"\1", text)
    text = re.sub(r"\[([^\]]+)\]\([^)]*\)", r"\1", text)
    text = re.sub(r"<(https?://[^>]+)>", " ", text)
    text = re.sub(r"(?m)^\s*#{1,6}\s*", " ", text)
    text = re.sub(r"(?m)^\s*>\s?", " ", text)
    text = re.sub(r"[*_`|]+", "", text)
    text = re.sub(r"\s+", " ", text)
    return text.strip()


def slugify(text: str) -> str:
    """Genera ids de encabezado compatibles con GitHub (conserva letras acentuadas)."""
    clean = plain_text(text).lower().strip()
    chars = [ch for ch in clean if ch.isalnum() or ch in (" ", "-", "_")]
    slug = "".join(chars).replace(" ", "-")
    return slug or "seccion"


def rel_from(out_rel: str, target_rel: str) -> str:
    return posixpath.relpath(target_rel, posixpath.dirname(out_rel) or ".")


def indent_width(text: str) -> int:
    return len(text.expandtabs(4))


class LinkContext:
    def __init__(self, src_repo: str, out_rel: str, repo_to_page: Dict[str, str]):
        self.src_repo = src_repo
        self.out_rel = out_rel
        self.repo_to_page = repo_to_page
        self.used_ids: set[str] = set()


def resolve_url(raw_url: str, ctx: LinkContext) -> str:
    raw_url = raw_url.strip()
    if not raw_url:
        return raw_url
    lowered = raw_url.lower()
    if (
        lowered.startswith(("http://", "https://", "mailto:", "tel:", "data:", "javascript:"))
        or raw_url.startswith("#")
        or raw_url.startswith("//")
    ):
        return raw_url

    path_part, sep, fragment = raw_url.partition("#")
    path_part = path_part.split("?", 1)[0]
    if not path_part:
        return raw_url

    src_dir = posixpath.dirname(ctx.src_repo)
    if path_part.startswith("/"):
        target_repo = posixpath.normpath(path_part.lstrip("/"))
    else:
        target_repo = posixpath.normpath(posixpath.join(src_dir, path_part))

    suffix = ("#" + fragment) if sep and fragment else ""

    if target_repo in ctx.repo_to_page:
        target_out = ctx.repo_to_page[target_repo]
        return rel_from(ctx.out_rel, target_out) + suffix

    abs_target = REPO_ROOT / target_repo
    if target_repo.startswith("docs/") and abs_target.is_file():
        target_out = target_repo[len("docs/") :]
        return rel_from(ctx.out_rel, target_out) + suffix

    if abs_target.is_file():
        return f"{REPO_URL}/blob/{REPO_BRANCH}/{target_repo}{suffix}"
    if abs_target.is_dir():
        return f"{REPO_URL}/tree/{REPO_BRANCH}/{target_repo}{suffix}"
    return raw_url


def render_inline(text: str, ctx: LinkContext, allow_links: bool = True) -> str:
    stash: List[str] = []
    prefix = f"T{next(INLINE_COUNTER)}X"

    def put(value: str) -> str:
        idx = len(stash)
        stash.append(value)
        return f"\x00{prefix}{idx}\x00"

    def repl_code(match: re.Match) -> str:
        return put("<code>" + html.escape(match.group(1), quote=False) + "</code>")

    text = re.sub(r"`([^`\n]+)`", repl_code, text)

    if allow_links:
        def repl_image(match: re.Match) -> str:
            alt_text = match.group(1)
            url = resolve_url(match.group(2), ctx)
            return put(
                f'<img src="{attr(url)}" alt="{attr(alt_text)}" loading="lazy">'
            )

        text = re.sub(r"!\[([^\]]*)\]\(([^)\s]+)\)", repl_image, text)

        def repl_link(match: re.Match) -> str:
            label = render_inline(match.group(1), ctx, allow_links=False)
            url = resolve_url(match.group(2), ctx)
            return put(f'<a href="{attr(url)}">{label}</a>')

        text = re.sub(r"\[([^\]]+)\]\(([^)\s]+)\)", repl_link, text)

    def repl_autolink(match: re.Match) -> str:
        url = match.group(1)
        return put(f'<a href="{attr(url)}">{esc(url)}</a>')

    text = re.sub(r"<(https?://[^>\s]+)>", repl_autolink, text)
    text = html.escape(text, quote=False)
    text = re.sub(r"\*\*(.+?)\*\*", r"<strong>\1</strong>", text)
    text = re.sub(r"(?<!\*)\*(?!\s)([^*\n]+?)(?<!\s)\*(?!\*)", r"<em>\1</em>", text)

    token_re = re.compile(r"\x00" + re.escape(prefix) + r"(\d+)\x00")
    for _ in range(3):
        text = token_re.sub(lambda m: stash[int(m.group(1))], text)
    return text


def split_table_row(line: str) -> List[str]:
    s = line.strip()
    if s.startswith("|"):
        s = s[1:]
    if s.endswith("|"):
        s = s[:-1]
    return [cell.strip() for cell in s.split("|")]


def is_table_sep(line: str) -> bool:
    cells = split_table_row(line)
    return len(cells) >= 2 and all(re.match(r"^:?-{3,}:?$", cell) for cell in cells)


def is_block_start(line: str, next_line: Optional[str]) -> bool:
    if not line.strip():
        return True
    stripped = line.lstrip()
    if stripped.startswith("```"):
        return True
    if re.match(r"^#{1,6}\s+", stripped):
        return True
    if stripped.startswith(">"):
        return True
    if ITEM_RE.match(line):
        return True
    if re.match(r"^(---+|\*\*\*+|___+)\s*$", stripped):
        return True
    if "|" in line and next_line is not None and is_table_sep(next_line):
        return True
    return False


def parse_list(
    lines: List[str], i: int, indent: int, ctx: LinkContext, headings: List[Tuple[int, str, str]]
) -> Tuple[str, int]:
    first = ITEM_RE.match(lines[i])
    assert first is not None
    ordered = bool(re.match(r"^\d+\.$", first.group(2)))
    items: List[str] = []

    while i < len(lines):
        match = ITEM_RE.match(lines[i])
        if not match:
            break
        current_indent = indent_width(match.group(1))
        if current_indent != indent:
            break
        content = match.group(3).strip()
        i += 1
        nested: List[str] = []

        while i < len(lines):
            line = lines[i]
            if not line.strip():
                j = i
                while j < len(lines) and not lines[j].strip():
                    j += 1
                if j < len(lines):
                    next_item = ITEM_RE.match(lines[j])
                    if next_item:
                        next_indent = indent_width(next_item.group(1))
                        if next_indent >= indent:
                            if next_indent == indent:
                                break
                            i = j
                            continue
                    leading = len(lines[j]) - len(lines[j].lstrip())
                    if leading > indent:
                        i = j
                        continue
                break

            next_item = ITEM_RE.match(line)
            if next_item:
                next_indent = indent_width(next_item.group(1))
                if next_indent > indent:
                    sub_html, i = parse_list(lines, i, next_indent, ctx, headings)
                    nested.append(sub_html)
                    continue
                break

            leading = len(line) - len(line.lstrip())
            if leading > indent:
                content += " " + line.strip()
                i += 1
                continue
            break

        task_html = ""
        item_class = ""
        task_match = re.match(r"^\[([ xX])\]\s+(.*)$", content)
        if task_match:
            checked = " checked" if task_match.group(1).lower() == "x" else ""
            task_html = f'<input type="checkbox" disabled{checked}> '
            content = task_match.group(2)
            item_class = ' class="task"'
        items.append(
            f"<li{item_class}>{task_html}{render_inline(content, ctx)}{''.join(nested)}</li>"
        )

    tag = "ol" if ordered else "ul"
    return f"<{tag}>" + "".join(items) + f"</{tag}>", i


def render_blocks(
    lines: List[str], ctx: LinkContext, headings: List[Tuple[int, str, str]]
) -> str:
    parts: List[str] = []
    i = 0
    total = len(lines)

    while i < total:
        line = lines[i]
        if not line.strip():
            i += 1
            continue

        stripped = line.lstrip()

        if stripped.startswith("```"):
            lang = stripped[3:].strip()
            code_lines: List[str] = []
            i += 1
            while i < total and not lines[i].lstrip().startswith("```"):
                code_lines.append(lines[i])
                i += 1
            if i < total:
                i += 1
            cls = f' class="language-{attr(lang)}"' if lang else ""
            parts.append(f"<pre><code{cls}>{html.escape(chr(10).join(code_lines), quote=False)}</code></pre>")
            continue

        heading = re.match(r"^(#{1,6})\s+(.*)$", stripped)
        if heading:
            level = len(heading.group(1))
            raw = heading.group(2).strip()
            base = slugify(raw)
            slug = base
            counter = 2
            while slug in ctx.used_ids:
                slug = f"{base}-{counter}"
                counter += 1
            ctx.used_ids.add(slug)
            headings.append((level, plain_text(raw), slug))
            parts.append(f'<h{level} id="{slug}">{render_inline(raw, ctx)}</h{level}>')
            i += 1
            continue

        if re.match(r"^(---+|\*\*\*+|___+)\s*$", stripped):
            parts.append("<hr>")
            i += 1
            continue

        if "|" in line and i + 1 < total and is_table_sep(lines[i + 1]):
            headers = split_table_row(line)
            sep_cells = split_table_row(lines[i + 1])
            aligns: List[str] = []
            for cell in sep_cells:
                if cell.startswith(":") and cell.endswith(":"):
                    aligns.append("center")
                elif cell.endswith(":"):
                    aligns.append("right")
                else:
                    aligns.append("left")
            i += 2
            rows: List[List[str]] = []
            while i < total and lines[i].strip() and "|" in lines[i]:
                rows.append(split_table_row(lines[i]))
                i += 1
            table = ['<div class="table-wrap"><table><thead><tr>']
            for idx, cell in enumerate(headers):
                align = aligns[idx] if idx < len(aligns) else "left"
                table.append(f'<th class="align-{align}">{render_inline(cell, ctx)}</th>')
            table.append("</tr></thead><tbody>")
            for row in rows:
                table.append("<tr>")
                for idx in range(len(headers)):
                    cell = row[idx] if idx < len(row) else ""
                    align = aligns[idx] if idx < len(aligns) else "left"
                    table.append(f'<td class="align-{align}">{render_inline(cell, ctx)}</td>')
                table.append("</tr>")
            table.append("</tbody></table></div>")
            parts.append("".join(table))
            continue

        if stripped.startswith(">"):
            quote_lines: List[str] = []
            while i < total and lines[i].lstrip().startswith(">"):
                quote_lines.append(re.sub(r"^\s*>\s?", "", lines[i]))
                i += 1
            inner = render_blocks(quote_lines, ctx, [])
            parts.append(f"<blockquote>{inner}</blockquote>")
            continue

        if ITEM_RE.match(line):
            list_html, i = parse_list(lines, i, indent_width(line) - len(line.lstrip()), ctx, headings)
            parts.append(list_html)
            continue

        para_lines = [line.strip()]
        i += 1
        while i < total:
            nxt = lines[i + 1] if i + 1 < total else None
            if is_block_start(lines[i], nxt):
                break
            para_lines.append(lines[i].strip())
            i += 1
        parts.append(f"<p>{render_inline(' '.join(para_lines), ctx)}</p>")

    return "\n".join(parts)


def extract_first_h1(markdown: str) -> Tuple[Optional[str], str]:
    lines = markdown.split("\n")
    for idx, line in enumerate(lines):
        if not line.strip():
            continue
        match = re.match(r"^#\s+(.+)$", line.strip())
        if match:
            return match.group(1).strip(), "\n".join(lines[:idx] + lines[idx + 1 :])
        break
    return None, markdown


def render_markdown(
    markdown: str, src_repo: str, out_rel: str, repo_to_page: Dict[str, str]
) -> Tuple[str, str, List[Tuple[int, str, str]]]:
    title, body = extract_first_h1(markdown)
    ctx = LinkContext(src_repo, out_rel, repo_to_page)
    headings: List[Tuple[int, str, str]] = []
    content = render_blocks(body.split("\n"), ctx, headings)
    return title or "Sin título", content, headings


def build_toc(headings: List[Tuple[int, str, str]]) -> str:
    visible = [(level, text, slug) for level, text, slug in headings if level in (2, 3)]
    if len(visible) < 3:
        return ""
    groups: List[Tuple[Optional[Tuple[int, str, str]], List[Tuple[int, str, str]]]] = []
    for entry in visible:
        if entry[0] == 2:
            groups.append((entry, []))
        else:
            if not groups:
                groups.append((None, []))
            groups[-1][1].append(entry)
    parts = ['<nav class="toc" aria-label="En esta página"><p class="toc-title">En esta página</p><ul>']
    for h2, subs in groups:
        parts.append("<li>")
        if h2 is not None:
            parts.append(f'<a href="#{h2[2]}">{esc(h2[1])}</a>')
        if subs:
            parts.append("<ul>")
            for h3 in subs:
                parts.append(f'<li><a href="#{h3[2]}">{esc(h3[1])}</a></li>')
            parts.append("</ul>")
        parts.append("</li>")
    parts.append("</ul></nav>")
    return "".join(parts)


# ---------------------------------------------------------------------------
# Datos del repositorio
# ---------------------------------------------------------------------------


def current_version() -> str:
    text = read_text(REPO_ROOT / "project.godot")
    match = re.search(r'^config/version="([^"]+)"', text, re.M)
    return match.group(1) if match else "0.0.0"


def semver_key(tag: str) -> Tuple[int, ...]:
    nums = [int(n) for n in re.findall(r"\d+", tag)]
    return tuple(nums) if nums else (0,)


def truncate(text: str, limit: int = 190) -> str:
    if len(text) <= limit:
        return text
    cut = text[: limit - 1].rsplit(" ", 1)[0]
    return cut + "…"


def parse_changelog(path: Path) -> Dict[str, str]:
    text = read_text(path)
    tag = path.stem
    version = tag[1:] if tag.startswith("v") else tag
    date_match = re.search(r"^-\s*Fecha:\s*(\d{4}-\d{2}-\d{2})", text, re.M)
    title_match = re.search(r"^##\s+(.+)$", text, re.M)
    source = path.relative_to(REPO_ROOT).as_posix()
    summary = ""
    if title_match:
        after_title = text[title_match.end() :]
        for line in after_title.splitlines():
            stripped = line.strip()
            if stripped.startswith("## "):
                break
            if stripped.startswith("- "):
                summary = truncate(plain_text(stripped[2:]))
                break
    return {
        "tag": tag,
        "version": version,
        "date": date_match.group(1) if date_match else "",
        "title": title_match.group(1).strip() if title_match else f"Changelog v{version}",
        "summary": summary,
        "source": source,
        "page": f"changelogs/{tag}.html",
    }


def parse_adr(path: Path) -> Dict[str, str]:
    text = read_text(path)
    source = path.relative_to(REPO_ROOT).as_posix()
    slug = path.stem
    head_match = re.search(r"^#\s+(.+)$", text, re.M)
    title = head_match.group(1).strip() if head_match else slug
    num_match = re.search(r"ADR-(\d+)", title) or re.match(r"(\d+)-", slug)
    number = num_match.group(1) if num_match else "0000"
    meta: Dict[str, str] = {}
    for key in ("Fecha", "Estado", "Versión", "Reafirmada en", "Contexto"):
        match = re.search(rf"^-\s*{key}:\s*(.+)$", text, re.M | re.I)
        if match:
            meta[key.lower()] = match.group(1).strip()

    summary = ""
    para: List[str] = []
    for line in text.splitlines()[1:]:
        stripped = line.strip()
        if not stripped:
            if para:
                break
            continue
        if stripped.startswith("#"):
            continue
        if not para and stripped.startswith("- "):
            continue
        para.append(stripped)
    if para:
        summary = truncate(plain_text(" ".join(para)))

    return {
        "slug": slug,
        "source": source,
        "page": f"adr/{slug}.html",
        "title": title,
        "number": number,
        "date": meta.get("fecha", ""),
        "status": meta.get("estado", "Aceptada"),
        "summary": summary,
    }


def github_blob(repo_path: str) -> str:
    return f"{REPO_URL}/blob/{REPO_BRANCH}/{repo_path}"


def github_edit(repo_path: str) -> str:
    return f"{REPO_URL}/edit/{REPO_BRANCH}/{repo_path}"


# ---------------------------------------------------------------------------
# Plantilla de página
# ---------------------------------------------------------------------------


def render_shell(
    out_rel: str,
    *,
    nav_key: str,
    eyebrow: str,
    title: str,
    version: str,
    subtitle: str = "",
    body_html: str = "",
    description: str = "",
    source_repo: Optional[str] = None,
    extra_actions: Optional[List[Tuple[str, str, str]]] = None,
    extra_scripts: Tuple[str, ...] = (),
    page_head: bool = True,
) -> str:
    rel = "../" * out_rel.count("/")
    meta_desc = description or "Documentación de diseño de Los Cuatro Reinos, demo táctica medieval Dark Gothic."
    canonical = SITE_URL + out_rel

    nav_items: List[str] = []
    for key, label, path, hint in NAV_ITEMS:
        current = ' aria-current="page"' if key == nav_key else ""
        nav_items.append(
            f'<li><a href="{rel}{path}"{current}><span>{esc(label)}</span><small>{esc(hint)}</small></a></li>'
        )

    actions: List[str] = []
    if source_repo:
        actions.append(f'<a class="btn btn-ghost" href="{github_edit(source_repo)}" rel="noopener">Editar en GitHub</a>')
        actions.append(f'<a class="btn btn-ghost" href="{github_blob(source_repo)}" rel="noopener">Ver fuente Markdown</a>')
    if extra_actions:
        for label, href, cls in extra_actions:
            actions.append(f'<a class="btn {cls}" href="{attr(href)}" rel="noopener">{esc(label)}</a>')
    actions_html = ""
    if actions:
        actions_html = '<div class="page-actions">' + "".join(actions) + "</div>"

    source_line = ""
    if source_repo:
        source_line = f'<p class="page-sub">Fuente: <code>{esc(source_repo)}</code> · Se edita por pull request y se regenera con <code>python tools/build_docs.py</code>.</p>'
    elif subtitle:
        source_line = f'<p class="page-sub">{subtitle}</p>'

    scripts = [f'<script src="{rel}assets/site.js" defer></script>']
    for script in extra_scripts:
        scripts.append(f'<script src="{rel}{script}" defer></script>')

    full_title = SITE_NAME if title == SITE_NAME else f"{title} · {SITE_NAME}"
    head_html = (
        f'<header class="page-head">\n'
        f'    <p class="eyebrow">{esc(eyebrow)}</p>\n'
        f'    <h1>{esc(title)}</h1>\n'
        f'    {source_line}\n'
        f'  </header>'
        if page_head
        else ""
    )

    return f"""<!doctype html>
<html lang="es">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>{esc(full_title)}</title>
<meta name="description" content="{attr(meta_desc)}">
<link rel="canonical" href="{attr(canonical)}">
<link rel="icon" href="{rel}assets/logo.svg" type="image/svg+xml">
<link rel="stylesheet" href="{rel}assets/site.css">
</head>
<body>
<a class="skip" href="#contenido">Saltar al contenido</a>
<div class="frame">
<header class="topbar">
  <a class="brand" href="{rel}index.html">
    <img src="{rel}assets/logo.svg" alt="" width="36" height="40">
    <span class="brand-text"><strong>Los Cuatro Reinos</strong><small>Documentación de diseño · Demo v{esc(version)}</small></span>
  </a>
  <form class="top-search" action="{rel}search.html" method="get" role="search">
    <input type="search" name="q" placeholder="Buscar en GDD, ADR, QA, changelogs…" aria-label="Buscar en la documentación">
  </form>
  <div class="top-links">
    <a href="{rel}releases.html">Releases</a>
    <a href="{REPO_URL}" rel="noopener">GitHub</a>
  </div>
  <button class="nav-toggle" type="button" aria-expanded="false" aria-controls="sidebar">Menú</button>
</header>
<div class="shell">
<nav class="sidebar" id="sidebar" aria-label="Navegación de la documentación">
  <p class="nav-title">Explorar</p>
  <ul class="nav-list">
    {''.join(nav_items)}
  </ul>
  <p class="nav-title">Repositorio</p>
  <ul class="nav-list">
    <li><a href="{REPO_URL}" rel="noopener"><span>Repositorio en GitHub</span><small>Código y fuentes</small></a></li>
    <li><a href="{REPO_URL}/issues" rel="noopener"><span>Issues</span><small>Bugs y propuestas</small></a></li>
    <li><a href="{REPO_URL}/pulls" rel="noopener"><span>Pull requests</span><small>Cambios en revisión</small></a></li>
    <li><a href="{REPO_URL}/releases/latest" rel="noopener"><span>Última release</span><small>Descargar demo v{esc(version)}</small></a></li>
  </ul>
  <div class="status-card">
    <span class="badge badge-gold">Demo v{esc(version)}</span>
    <p>Este proyecto sigue siendo una demo. No hay versión 1.0 hasta que el equipo lo decida.</p>
  </div>
</nav>
<main class="main" id="contenido">
  {head_html}
  {body_html}
  <footer class="page-foot">
    {actions_html}
    <p>Documentación de <strong>Los Cuatro Reinos</strong> · Demo v{esc(version)}. Generada desde el repositorio con <code>python tools/build_docs.py</code> y publicada con GitHub Pages.</p>
  </footer>
</main>
</div>
<footer class="site-foot">
  <div class="site-foot-inner">
    <span>Los Cuatro Reinos · demo táctica medieval Dark Gothic · Godot 4.8</span>
    <nav aria-label="Enlaces del repositorio">
      <a href="{REPO_URL}" rel="noopener">GitHub</a>
      <a href="{REPO_URL}/issues" rel="noopener">Issues</a>
      <a href="{rel}changelogs/index.html">Changelogs</a>
      <a href="{rel}releases.html">Releases</a>
    </nav>
  </div>
</footer>
</div>
{''.join(scripts)}
</body>
</html>
"""


# ---------------------------------------------------------------------------
# Generación de páginas
# ---------------------------------------------------------------------------


def markdown_page(
    *,
    src_repo: str,
    out_rel: str,
    nav_key: str,
    eyebrow: str,
    version: str,
    repo_to_page: Dict[str, str],
    description: str,
    display_title: Optional[str] = None,
) -> Tuple[str, List[Tuple[int, str, str]], str, str]:
    markdown = read_text(REPO_ROOT / src_repo)
    source_title, content, headings = render_markdown(markdown, src_repo, out_rel, repo_to_page)
    title = display_title or source_title
    toc = build_toc(headings)
    body = f'{toc}<article class="prose">\n{content}\n</article>'
    page = render_shell(
        out_rel,
        nav_key=nav_key,
        eyebrow=eyebrow,
        title=title,
        subtitle="",
        version=version,
        body_html=body,
        description=description,
        source_repo=src_repo,
    )
    return page, headings, markdown, source_title


def build_home(
    version: str,
    adrs: List[Dict[str, str]],
    changelogs: List[Dict[str, str]],
) -> str:
    latest = changelogs[0] if changelogs else None
    latest_version = latest["version"] if latest else version
    latest_title = latest["title"] if latest else "Sin releases"
    latest_date = latest["date"] if latest else ""
    latest_tag = latest["tag"] if latest else f"v{version}"

    cards = [
        (
            "GDD",
            f"v{version}",
            "Documento de diseño",
            "Visión, pilares, bucle de juego, modos, reglas de combate, razas y clases, IA, online, actualización y ajustes.",
            "gdd.html",
            "Abrir el GDD",
        ),
        (
            "ADR",
            f"{len(adrs)} decisiones",
            "Decisiones de diseño",
            "Por qué el juego usa Chebyshev, ataque manual, iniciativa por unidad, pausa por desconexión y actualización automática.",
            "adr/index.html",
            "Ver decisiones",
        ),
        (
            "QA",
            "v" + version,
            "QA y playtest",
            "Checklist de prueba manual, reportes del equipo y verificación automatizada vigente.",
            "qa.html",
            "Ver QA",
        ),
        (
            "Roadmap",
            "todo.md",
            "Roadmap y pendientes",
            "Game Master y reclutamiento aplazados, guardado, reconexión tras reiniciar, más habilidades y mapas.",
            "roadmap.html",
            "Ver roadmap",
        ),
        (
            "Changelogs",
            f"{len(changelogs)} versiones",
            "Historial de versiones",
            "Qué cambió en cada versión publicada, sin recaps de versiones anteriores.",
            "changelogs/index.html",
            "Ver changelogs",
        ),
        (
            "Releases",
            "GitHub API",
            "Versiones y descargas",
            "Listado estático de versiones y listado en vivo desde GitHub Releases con assets, tamaños y SHA-256.",
            "releases.html",
            "Ver releases",
        ),
    ]
    cards_html: List[str] = []
    for badge, badge_extra, heading, text, href, link_label in cards:
        cards_html.append(
            '<article class="panel card">'
            f'<div class="card-meta"><span class="badge">{esc(badge)}</span><span>{esc(badge_extra)}</span></div>'
            f'<h2><a href="{href}">{esc(heading)}</a></h2>'
            f"<p>{esc(text)}</p>"
            f'<div class="card-links"><a href="{href}">{esc(link_label)}</a></div>'
            "</article>"
        )

    version_rows: List[str] = []
    for cl in changelogs:
        release_url = f"{REPO_URL}/releases/tag/{cl['tag']}"
        version_rows.append(
            "<tr>"
            f'<td><a href="changelogs/{cl["tag"]}.html">v{esc(cl["version"])}</a></td>'
            f"<td>{esc(cl['date'])}</td>"
            f"<td>{esc(cl['title'])}</td>"
            f'<td><a href="{release_url}" rel="noopener">GitHub</a></td>'
            "</tr>"
        )

    latest_html = ""
    if latest:
        latest_html = f"""
<section class="panel latest" aria-labelledby="ultima-version">
  <div>
    <span class="badge badge-gold">Última versión · v{esc(latest_version)}</span>
    <h2 id="ultima-version">{esc(latest_title)}</h2>
    <p>Publicada el {esc(latest_date)}. Notas, verificación y descargas para Windows x64 y Android arm64.</p>
  </div>
  <div class="latest-actions">
    <a class="btn btn-primary" href="{REPO_URL}/releases/latest" rel="noopener">Descargar v{esc(latest_version)}</a>
    <a class="btn" href="changelogs/{latest_tag}.html">Leer changelog</a>
    <a class="btn btn-ghost" href="releases.html">Todas las releases</a>
  </div>
</section>
"""

    body = f"""
<section class="panel hero" aria-labelledby="titulo-portada">
  <div class="hero-copy">
    <p class="eyebrow">Documentación de diseño · Demo v{esc(version)}</p>
    <div class="hero-badges">
      <span class="badge badge-gold">Demo v{esc(version)}</span>
      <span class="badge">Godot 4.8</span>
      <span class="badge badge-crimson">Sin versión 1.0</span>
    </div>
    <h1 id="titulo-portada">Los Cuatro Reinos</h1>
    <p class="tagline">Táctica cooperativa medieval Dark Gothic. Aquí están el diseño vigente, las decisiones tomadas, el estado de QA, el roadmap y cada versión publicada.</p>
    <div class="hero-actions">
      <a class="btn btn-primary" href="gdd.html">Leer el GDD</a>
      <a class="btn" href="releases.html">Descargar demo v{esc(version)}</a>
      <a class="btn btn-ghost" href="{REPO_URL}" rel="noopener">Ver en GitHub</a>
    </div>
  </div>
  <img class="hero-emblem" src="assets/logo.svg" alt="Escudo de Los Cuatro Reinos">
</section>

{latest_html}

<section aria-labelledby="explora">
  <div class="section-head">
    <h2 id="explora">Explora la documentación</h2>
    <p>Todo el contenido se edita en Markdown dentro del repositorio y se revisa con el mismo flujo que el código.</p>
  </div>
  <div class="home-grid">
    {''.join(cards_html)}
  </div>
</section>

<section aria-labelledby="flujo-github">
  <div class="section-head">
    <h2 id="flujo-github">Revisable por GitHub</h2>
    <p>La web no tiene un panel de administración: la fuente de verdad es el repositorio.</p>
  </div>
  <ol class="flow-steps">
    <li><strong>Issue.</strong> Propón un cambio o reporta un bug en GitHub Issues con contexto y criterios de aceptación.</li>
    <li><strong>Rama y PR.</strong> Edita <code>docs/GDD.md</code>, <code>docs/adr/</code>, <code>docs/qa-playtest.md</code>, <code>todo.md</code> o <code>changelogs/game/</code> y abre un pull request.</li>
    <li><strong>Validación.</strong> El PR ejecuta <code>python tools/build_docs.py --check</code> para confirmar que el HTML generado está al día y que no hay enlaces internos rotos.</li>
    <li><strong>Publicación.</strong> Al fusionar en <code>main</code>, GitHub Pages publica la carpeta <code>docs/</code> y la versión de releases se consulta en vivo desde la API pública.</li>
  </ol>
</section>

<section aria-labelledby="versiones-portada">
  <div class="section-head">
    <h2 id="versiones-portada">Versiones publicadas</h2>
    <p>Cada changelog enlaza con su release en GitHub, donde están los assets y el SHA-256.</p>
  </div>
  <div class="table-wrap">
    <table>
      <thead><tr><th>Versión</th><th>Fecha</th><th>Cambios</th><th>Release</th></tr></thead>
      <tbody>
        {''.join(version_rows)}
      </tbody>
    </table>
  </div>
</section>
"""
    return render_shell(
        "index.html",
        nav_key="home",
        eyebrow=f"Documentación de diseño · Demo v{version}",
        title="Los Cuatro Reinos",
        version=version,
        body_html=body,
        description="GDD, decisiones de diseño, QA, roadmap, changelogs y releases de Los Cuatro Reinos, demo táctica medieval Dark Gothic hecha en Godot 4.8.",
        page_head=False,
    )


def build_adr_index(version: str, adrs: List[Dict[str, str]]) -> str:
    cards: List[str] = []
    for adr in adrs:
        display_title = re.sub(r"^ADR-\d+:\s*", "", adr["title"])
        status = adr["status"]
        meta_extra = adr["date"]
        if status:
            meta_extra = f"{meta_extra} · {status}" if meta_extra else status
        cards.append(
            '<article class="panel card adr-card">'
            f'<div class="card-meta"><span class="badge">ADR-{esc(adr["number"])}</span><span>{esc(meta_extra)}</span></div>'
            f'<h2><a href="{esc(Path(adr["page"]).name)}">{esc(display_title)}</a></h2>'
            f'<p>{esc(adr["summary"])}</p>'
            f'<div class="card-links"><a href="{esc(Path(adr["page"]).name)}">Leer decisión</a>'
            f'<a href="{github_blob(adr["source"])}" rel="noopener">Fuente</a></div>'
            "</article>"
        )
    body = (
        '<p class="lead">Cada ADR registra el contexto, la decisión y sus consecuencias. Las decisiones cerradas se numeran y no se reutilizan; si una cambia, se sustituye por una nueva.</p>'
        '<div class="cards-grid">'
        + "".join(cards)
        + "</div>"
        '<div class="notice"><p>Las fuentes están en <code>docs/adr/</code>. Para proponer una decisión nueva, abre un issue, crea el archivo <code>docs/adr/NNNN-titulo.md</code> en una rama, ejecuta <code>python tools/build_docs.py</code> y envía un pull request.</p></div>'
    )
    return render_shell(
        "adr/index.html",
        nav_key="adr",
        eyebrow="Decisiones de diseño",
        title="Registro de decisiones (ADR)",
        version=version,
        subtitle=f"{len(adrs)} decisiones registradas · fuentes en <code>docs/adr/</code>",
        body_html=body,
        description="Registro de decisiones de arquitectura y diseño de Los Cuatro Reinos.",
        extra_actions=[
            ("Ver carpeta en GitHub", f"{REPO_URL}/tree/{REPO_BRANCH}/docs/adr", "btn-ghost"),
        ],
    )


def build_changelog_index(version: str, changelogs: List[Dict[str, str]]) -> str:
    cards: List[str] = []
    for cl in changelogs:
        release_url = f"{REPO_URL}/releases/tag/{cl['tag']}"
        cards.append(
            '<article class="panel card changelog-card">'
            f'<div class="card-meta"><span class="badge badge-gold">v{esc(cl["version"])}</span><span>{esc(cl["date"])}</span></div>'
            f'<h2><a href="{cl["tag"]}.html">{esc(cl["title"])}</a></h2>'
            f'<p>{esc(cl["summary"])}</p>'
            f'<div class="card-links"><a href="{cl["tag"]}.html">Leer changelog</a>'
            f'<a href="{release_url}" rel="noopener">Release en GitHub</a></div>'
            "</article>"
        )
    body = (
        '<p class="lead">Historial de versiones publicadas de la demo. Cada changelog describe solo los cambios de su versión; las notas completas, los assets y el SHA-256 están en GitHub Releases.</p>'
        '<div class="cards-grid">'
        + "".join(cards)
        + "</div>"
        '<div class="notice"><p>El listado de descargas con datos en vivo de GitHub está en <a href="../releases.html">Versiones y releases</a>. La regla de redacción está en <a href="../adr/0008-notas-de-release-solo-cambios-de-la-version.html">ADR-0008</a>.</p></div>'
    )
    return render_shell(
        "changelogs/index.html",
        nav_key="changelogs",
        eyebrow="Historial de versiones",
        title="Changelogs",
        version=version,
        subtitle=f"{len(changelogs)} versiones publicadas · fuentes en <code>changelogs/game/</code>",
        body_html=body,
        description="Changelogs de las versiones publicadas de Los Cuatro Reinos.",
        extra_actions=[
            ("Ver carpeta en GitHub", f"{REPO_URL}/tree/{REPO_BRANCH}/changelogs/game", "btn-ghost"),
        ],
    )


def build_releases_page(version: str, changelogs: List[Dict[str, str]]) -> str:
    rows: List[str] = []
    for cl in changelogs:
        release_url = f"{REPO_URL}/releases/tag/{cl['tag']}"
        rows.append(
            "<tr>"
            f'<td><span class="badge badge-gold">v{esc(cl["version"])}</span></td>'
            f"<td>{esc(cl['date'])}</td>"
            f'<td><a href="changelogs/{cl["tag"]}.html">{esc(cl["title"])}</a></td>'
            f'<td><a href="{release_url}" rel="noopener">Abrir release</a><br>'
            f'<a href="changelogs/{cl["tag"]}.html">Changelog</a></td>'
            "</tr>"
        )
    body = f"""
<div class="prose">
  <p class="lead">Descargas y notas de cada versión publicada de la demo. El juego consulta esta misma API pública desde el menú para ofrecer la actualización.</p>
  <div class="notice">
    <h2>Cómo se actualiza el juego</h2>
    <p>Desde v0.3.0 el menú muestra la versión instalada y el botón <code>ACTUALIZAR</code>. Al entrar consulta la última release; si hay novedad, descarga el asset de la plataforma con barra de progreso, verifica su SHA-256 y lo instala. En Windows se reemplaza el ejecutable y el <code>.pck</code> con copia de seguridad; en Android se abre el instalador del sistema.</p>
    <p>Assets por versión: <code>LosCuatroReinos-X.Y.Z-windows-x64.zip</code> y <code>LosCuatroReinos-X.Y.Z-android-arm64-debug.apk</code>. Cada release publica sus líneas <code>SHA-256  archivo</code> en las notas, que sirven como respaldo si la API no devuelve el digest.</p>
  </div>

  <h2>Versiones publicadas</h2>
  <div class="table-wrap">
    <table>
      <thead><tr><th>Versión</th><th>Fecha</th><th>Cambios</th><th>Enlaces</th></tr></thead>
      <tbody>
        {''.join(rows)}
      </tbody>
    </table>
  </div>

  <h2>En vivo desde GitHub Releases</h2>
  <p class="muted">Este listado se consulta en el navegador a la API pública de GitHub Releases. Incluye assets, tamaño, digest SHA-256 cuando GitHub lo devuelve y las notas de cada release. Si la red o la API fallan, el listado estático de arriba sigue disponible.</p>
  <div id="live-releases" class="live-releases">
    <p class="muted">Cargando releases desde la API de GitHub…</p>
  </div>
  <noscript>
    <div class="notice notice-warn"><p>El listado en vivo necesita JavaScript. El listado estático de versiones de arriba enlaza a cada release en GitHub.</p></div>
  </noscript>
</div>
"""
    return render_shell(
        "releases.html",
        nav_key="releases",
        eyebrow="Descargas y versiones",
        title="Versiones y releases",
        version=version,
        body_html=body,
        description="Versiones, descargas, SHA-256 y releases de Los Cuatro Reinos consultadas en vivo desde GitHub.",
        extra_actions=[
            ("Todas las releases en GitHub", f"{REPO_URL}/releases", "btn-ghost"),
            ("API de releases", f"{REPO_URL}/releases/latest", "btn-ghost"),
        ],
        extra_scripts=("assets/releases.js",),
    )


def build_search_page(version: str) -> str:
    body = """
<div class="prose">
  <p class="lead">Busca en el GDD, los ADR, QA y playtest, el roadmap y los changelogs. El índice se genera en cada compilación de la web y la búsqueda se ejecuta en tu navegador.</p>
</div>
<div class="panel search-box">
  <label for="search-input">Palabras a buscar</label>
  <input id="search-input" type="search" name="q" placeholder="Ej.: Chebyshev, arquero, desconexión, Espíritu, IA…" autocomplete="off" autofocus>
  <p id="search-status" class="muted" role="status" aria-live="polite" style="margin:0.75rem 0 0">Cargando índice de búsqueda…</p>
</div>
<div id="search-results" class="search-results" aria-live="polite"></div>
<noscript>
  <div class="notice notice-warn"><p>El buscador necesita JavaScript. Puedes consultar el <a href="gdd.html">GDD</a>, los <a href="adr/index.html">ADR</a> y los <a href="changelogs/index.html">changelogs</a> directamente.</p></div>
</noscript>
"""
    return render_shell(
        "search.html",
        nav_key="search",
        eyebrow="Búsqueda",
        title="Buscar en la documentación",
        version=version,
        body_html=body,
        description="Buscador de la documentación de Los Cuatro Reinos: GDD, ADR, QA, roadmap y changelogs.",
        extra_scripts=("assets/search.js",),
    )


# ---------------------------------------------------------------------------
# Validación de enlaces
# ---------------------------------------------------------------------------


def validate_outputs(outputs: Dict[str, str]) -> List[str]:
    issues: List[str] = []
    ids_by_page: Dict[str, set[str]] = {}
    for page, content in outputs.items():
        if page.endswith(".html"):
            ids_by_page[page] = set(re.findall(r'\bid="([^"]+)"', content))

    attr_re = re.compile(r'\b(?:href|src)="([^"]*)"')
    external_prefixes = ("http://", "https://", "mailto:", "tel:", "data:", "javascript:", "//")

    for page, content in outputs.items():
        if not page.endswith(".html"):
            continue
        for match in attr_re.finditer(content):
            raw = html.unescape(match.group(1)).strip()
            if not raw:
                continue
            lowered = raw.lower()
            if lowered.startswith(external_prefixes):
                continue
            if raw.startswith("#"):
                frag = raw[1:]
                if frag and frag not in ids_by_page.get(page, set()):
                    issues.append(f"{page}: ancla rota #{frag}")
                continue

            path_part, sep, frag = raw.partition("#")
            path_part = path_part.split("?", 1)[0]
            if not path_part:
                continue

            if path_part.startswith("/"):
                issues.append(f"{page}: enlace absoluto local no permitido en Pages de proyecto: {raw}")
                continue

            target = posixpath.normpath(posixpath.join(posixpath.dirname(page) or ".", path_part))
            if target.startswith("../") or target == "..":
                issues.append(f"{page}: enlace fuera de docs/: {raw}")
                continue

            if target in outputs:
                if sep and frag and target.endswith(".html"):
                    if frag not in ids_by_page.get(target, set()):
                        issues.append(f"{page}: ancla rota {raw}")
                continue

            if (DOCS_DIR / target).is_file():
                continue

            issues.append(f"{page}: enlace local roto: {raw}")

    return issues


# ---------------------------------------------------------------------------
# Compilación
# ---------------------------------------------------------------------------


def build_outputs() -> Tuple[Dict[str, str], Dict[str, object]]:
    version = current_version()

    changelog_paths = sorted(
        (REPO_ROOT / "changelogs" / "game").glob("v*.md"),
        key=lambda path: semver_key(path.stem),
        reverse=True,
    )
    changelogs = [parse_changelog(path) for path in changelog_paths]

    adr_paths = sorted((REPO_ROOT / "docs" / "adr").glob("[0-9][0-9][0-9][0-9]-*.md"))
    adrs = [parse_adr(path) for path in adr_paths]

    repo_to_page: Dict[str, str] = {
        "docs/GDD.md": "gdd.html",
        "docs/qa-playtest.md": "qa.html",
        "todo.md": "roadmap.html",
        "changelogs/README.md": "changelogs/index.html",
    }
    for adr in adrs:
        repo_to_page[adr["source"]] = adr["page"]
    for cl in changelogs:
        repo_to_page[cl["source"]] = cl["page"]

    outputs: Dict[str, str] = {}
    search_entries: List[Dict[str, object]] = []

    def add_md_page(
        src_repo: str,
        out_rel: str,
        nav_key: str,
        eyebrow: str,
        description: str,
        *,
        display_title: Optional[str] = None,
        search_title: Optional[str] = None,
    ) -> None:
        page, headings, markdown, source_title = markdown_page(
            src_repo=src_repo,
            out_rel=out_rel,
            nav_key=nav_key,
            eyebrow=eyebrow,
            version=version,
            repo_to_page=repo_to_page,
            description=description,
            display_title=display_title,
        )
        outputs[out_rel] = page
        search_entries.append(
            {
                "title": search_title or source_title or out_rel,
                "url": out_rel,
                "headings": [
                    {"id": slug, "text": text}
                    for level, text, slug in headings
                    if level in (2, 3)
                ],
                "text": plain_text(markdown),
            }
        )

    add_md_page(
        "docs/GDD.md",
        "gdd.html",
        "gdd",
        f"Documento de diseño · Demo v{version}",
        "Game Design Document vigente de Los Cuatro Reinos, demo táctica medieval Dark Gothic.",
    )

    for adr in adrs:
        add_md_page(
            adr["source"],
            adr["page"],
            "adr",
            f"ADR-{adr['number']} · Decisión de diseño",
            adr["summary"] or adr["title"],
        )

    add_md_page(
        "docs/qa-playtest.md",
        "qa.html",
        "qa",
        "Calidad y playtest",
        "QA y playtest de Los Cuatro Reinos: checklist manual, reportes y verificación automatizada.",
    )

    add_md_page(
        "todo.md",
        "roadmap.html",
        "roadmap",
        "Roadmap y pendientes",
        "Roadmap y pendientes de Los Cuatro Reinos, generado desde todo.md.",
    )

    outputs["adr/index.html"] = build_adr_index(version, adrs)
    outputs["changelogs/index.html"] = build_changelog_index(version, changelogs)

    for cl in changelogs:
        add_md_page(
            cl["source"],
            cl["page"],
            "changelogs",
            f"Changelog · v{cl['version']}",
            cl["summary"] or cl["title"],
            display_title=f"Changelog v{cl['version']}",
            search_title=f"Changelog v{cl['version']} — {cl['title']}",
        )

    outputs["index.html"] = build_home(version, adrs, changelogs)
    outputs["releases.html"] = build_releases_page(version, changelogs)
    outputs["search.html"] = build_search_page(version)
    outputs["assets/search-index.json"] = (
        json.dumps(search_entries, ensure_ascii=False, separators=(",", ":")) + "\n"
    )
    outputs[".nojekyll"] = "\n"

    meta = {
        "version": version,
        "changelogs": changelogs,
        "adrs": adrs,
        "search_entries": search_entries,
        "outputs": outputs,
    }
    return outputs, meta


def compile_site(check_only: bool) -> int:
    outputs, meta = build_outputs()
    version = str(meta["version"])
    changelogs: List[Dict[str, str]] = meta["changelogs"]  # type: ignore[assignment]
    issues: List[str] = []

    if not changelogs:
        issues.append("no hay changelogs en changelogs/game/v*.md")
    elif changelogs[0]["version"] != version:
        issues.append(
            f"la última versión de changelogs ({changelogs[0]['version']}) no coincide con project.godot ({version})"
        )

    issues.extend(validate_outputs(outputs))

    if check_only:
        for rel, content in sorted(outputs.items()):
            path = DOCS_DIR / rel
            if not path.is_file():
                issues.append(f"falta el archivo generado docs/{rel} (ejecuta python tools/build_docs.py)")
            elif read_text(path) != content:
                issues.append(f"docs/{rel} está desactualizado (ejecuta python tools/build_docs.py)")
    else:
        for rel, content in sorted(outputs.items()):
            write_text(DOCS_DIR / rel, content)

    html_count = sum(1 for rel in outputs if rel.endswith(".html"))
    if issues:
        print(f"build_docs: {len(issues)} problema(s):", file=sys.stderr)
        for issue in issues:
            print(f"  - {issue}", file=sys.stderr)
        return 1

    mode = "check" if check_only else "build"
    print(
        f"build_docs ({mode}): OK · {html_count} páginas HTML, "
        f"{len(meta['adrs'])} ADR, {len(changelogs)} changelogs · "
        f"versión {version} · enlaces internos válidos"
    )
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description="Genera la web estática de documentación en docs/.")
    parser.add_argument(
        "--check",
        action="store_true",
        help="No escribe archivos: valida HTML generado, versión y enlaces internos.",
    )
    args = parser.parse_args()
    return compile_site(check_only=args.check)


if __name__ == "__main__":
    sys.exit(main())
