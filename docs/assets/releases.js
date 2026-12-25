/* Los Cuatro Reinos — listado en vivo de releases desde la API pública de GitHub */
(function () {
  "use strict";

  var container = document.getElementById("live-releases");
  if (!container) return;

  var OWNER = "Enddox";
  var REPO = "los-cuatro-reinos";
  var API = "https://api.github.com/repos/" + OWNER + "/" + REPO + "/releases?per_page=30";
  var HTML_URL = "https://github.com/" + OWNER + "/" + REPO;

  function esc(value) {
    return String(value == null ? "" : value).replace(/[&<>"']/g, function (ch) {
      return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[ch];
    });
  }

  function fmtSize(bytes) {
    var n = Number(bytes);
    if (!isFinite(n) || n <= 0) return "";
    if (n >= 1048576) return (n / 1048576).toFixed(1).replace(".", ",") + " MB";
    if (n >= 1024) return Math.round(n / 1024) + " KB";
    return n + " B";
  }

  function fmtDate(iso) {
    if (!iso) return "";
    var d = new Date(iso);
    if (isNaN(d.getTime())) return String(iso);
    try {
      return d.toLocaleDateString("es", { year: "numeric", month: "short", day: "numeric" });
    } catch (err) {
      return d.toISOString().slice(0, 10);
    }
  }

  function inlineMd(text) {
    var out = esc(text);
    out = out.replace(/`([^`\n]+)`/g, function (_, code) {
      return "<code>" + code + "</code>";
    });
    out = out.replace(/\*\*([^*]+)\*\*/g, "<strong>$1</strong>");
    out = out.replace(/\[([^\]]+)\]\((https?:\/\/[^)\s]+)\)/g, function (_, label, url) {
      return '<a href="' + esc(url) + '" rel="noopener">' + label + "</a>";
    });
    return out;
  }

  function renderMarkdown(md) {
    var lines = String(md || "").replace(/\r\n?/g, "\n").split("\n");
    var html = [];
    var i = 0;

    function splitRow(line) {
      var s = line.trim();
      if (s.charAt(0) === "|") s = s.slice(1);
      if (s.charAt(s.length - 1) === "|") s = s.slice(0, -1);
      return s.split("|").map(function (c) { return c.trim(); });
    }

    function isSep(line) {
      var cells = splitRow(line);
      if (cells.length < 2) return false;
      return cells.every(function (c) { return /^:?-{3,}:?$/.test(c); });
    }

    while (i < lines.length) {
      var line = lines[i];
      if (!line.trim()) { i++; continue; }

      if (line.trim().indexOf("```") === 0) {
        var code = [];
        i++;
        while (i < lines.length && lines[i].trim().indexOf("```") !== 0) {
          code.push(lines[i]);
          i++;
        }
        if (i < lines.length) i++;
        html.push("<pre><code>" + esc(code.join("\n")) + "</code></pre>");
        continue;
      }

      var heading = line.match(/^(#{1,6})\s+(.*)$/);
      if (heading) {
        var level = Math.min(6, Math.max(3, heading[1].length + 1));
        html.push("<h" + level + ">" + inlineMd(heading[2]) + "</h" + level + ">");
        i++;
        continue;
      }

      if (i + 1 < lines.length && line.indexOf("|") !== -1 && isSep(lines[i + 1])) {
        var headers = splitRow(line);
        var aligns = splitRow(lines[i + 1]).map(function (c) {
          if (c.indexOf(":") === 0 && c.lastIndexOf(":") === c.length - 1) return "center";
          if (c.lastIndexOf(":") === c.length - 1) return "right";
          return "left";
        });
        i += 2;
        var rows = [];
        while (i < lines.length && lines[i].trim() && lines[i].indexOf("|") !== -1) {
          rows.push(splitRow(lines[i]));
          i++;
        }
        var table = ['<div class="table-wrap"><table><thead><tr>'];
        headers.forEach(function (cell, idx) {
          table.push('<th class="align-' + aligns[idx] + '">' + inlineMd(cell) + "</th>");
        });
        table.push("</tr></thead><tbody>");
        rows.forEach(function (row) {
          table.push("<tr>");
          for (var c = 0; c < headers.length; c++) {
            table.push('<td class="align-' + aligns[c] + '">' + inlineMd(row[c] || "") + "</td>");
          }
          table.push("</tr>");
        });
        table.push("</tbody></table></div>");
        html.push(table.join(""));
        continue;
      }

      if (/^\s*([-*+]|\d+\.)\s+/.test(line)) {
        var ordered = /^\s*\d+\./.test(line);
        var items = [];
        while (i < lines.length && /^\s*([-*+]|\d+\.)\s+/.test(lines[i])) {
          items.push("<li>" + inlineMd(lines[i].replace(/^\s*([-*+]|\d+\.)\s+/, "")) + "</li>");
          i++;
        }
        html.push((ordered ? "<ol>" : "<ul>") + items.join("") + (ordered ? "</ol>" : "</ul>"));
        continue;
      }

      if (/^\s*---+\s*$/.test(line)) {
        html.push("<hr>");
        i++;
        continue;
      }

      if (line.trim().charAt(0) === ">") {
        var quote = [];
        while (i < lines.length && lines[i].trim().charAt(0) === ">") {
          quote.push(lines[i].replace(/^\s*>\s?/, ""));
          i++;
        }
        html.push("<blockquote><p>" + inlineMd(quote.join(" ")) + "</p></blockquote>");
        continue;
      }

      var para = [line.trim()];
      i++;
      while (i < lines.length && lines[i].trim() && !/^(#{1,6}\s|```|>|\s*([-*+]|\d+\.)\s+)/.test(lines[i]) && !/^\s*---+\s*$/.test(lines[i])) {
        para.push(lines[i].trim());
        i++;
      }
      html.push("<p>" + inlineMd(para.join(" ")) + "</p>");
    }

    return html.join("\n");
  }

  function render(releases) {
    if (!Array.isArray(releases) || releases.length === 0) {
      container.innerHTML = '<div class="notice"><p>Todavía no hay releases publicadas en la API de GitHub.</p></div>';
      return;
    }

    var html = [];
    releases.forEach(function (release, index) {
      var tag = esc(release.tag_name || release.name || "");
      var title = esc(release.name || release.tag_name || "");
      var isLatest = index === 0 && !release.draft && !release.prerelease;
      html.push('<article class="panel release-card">');
      html.push('<div class="release-meta">');
      if (isLatest) html.push('<span class="badge badge-gold">Última versión</span>');
      if (release.prerelease) html.push('<span class="badge badge-crimson">Pre-release</span>');
      if (release.draft) html.push('<span class="badge">Borrador</span>');
      html.push('<span class="badge">' + tag + "</span>");
      if (release.published_at) html.push("<span>" + esc(fmtDate(release.published_at)) + "</span>");
      html.push("</div>");
      html.push("<h3>" + title + "</h3>");
      html.push('<div class="asset-meta"><a href="' + esc(release.html_url) + '" rel="noopener">Ver release en GitHub</a></div>');

      var assets = Array.isArray(release.assets) ? release.assets : [];
      if (assets.length > 0) {
        html.push('<ul class="release-assets">');
        assets.forEach(function (asset) {
          var digest = asset.digest ? String(asset.digest).replace(/^sha256:/, "") : "";
          html.push('<li class="asset">');
          html.push('<span class="asset-name">' + esc(asset.name) + "</span>");
          html.push('<span class="asset-meta">');
          if (asset.size) html.push("<span>" + esc(fmtSize(asset.size)) + "</span>");
          if (digest) html.push('<span title="SHA-256: ' + esc(digest) + '">SHA-256 ' + esc(digest.slice(0, 12)) + "…</span>");
          html.push('<a class="btn btn-ghost" href="' + esc(asset.browser_download_url) + '" rel="noopener">Descargar</a>');
          html.push("</span></li>");
        });
        html.push("</ul>");
      } else {
        html.push('<p class="muted">Esta release no tiene assets adjuntos.</p>');
      }

      if (release.body) {
        html.push('<div class="release-body">' + renderMarkdown(release.body) + "</div>");
      }
      html.push("</article>");
    });

    container.innerHTML = html.join("\n");
  }

  container.innerHTML = '<p class="muted">Cargando releases desde la API de GitHub…</p>';

  fetch(API, { headers: { Accept: "application/vnd.github+json" } })
    .then(function (response) {
      if (!response.ok) throw new Error("HTTP " + response.status);
      return response.json();
    })
    .then(function (data) {
      render(data);
    })
    .catch(function (error) {
      container.innerHTML =
        '<div class="notice notice-warn"><h2>No se pudo consultar la API de GitHub</h2>' +
        "<p>El listado en vivo no está disponible en este momento (" + esc(error.message) + "). " +
        'El listado estático de versiones de arriba sigue disponible y enlaza a cada release en <a href="' +
        esc(HTML_URL + "/releases") + '" rel="noopener">GitHub Releases</a>.</p></div>';
    });
})();
