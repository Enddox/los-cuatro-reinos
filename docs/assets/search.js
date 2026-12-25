/* Los Cuatro Reinos — buscador estático sobre assets/search-index.json */
(function () {
  "use strict";

  var input = document.getElementById("search-input");
  var results = document.getElementById("search-results");
  var status = document.getElementById("search-status");
  if (!input || !results || !status) return;

  var index = null;
  var loadError = "";

  function norm(value) {
    return String(value == null ? "" : value)
      .normalize("NFD")
      .replace(/[\u0300-\u036f]/g, "")
      .toLowerCase();
  }

  function esc(value) {
    return String(value == null ? "" : value).replace(/[&<>"']/g, function (ch) {
      return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[ch];
    });
  }

  function tokenize(query) {
    return norm(query).split(/\s+/).filter(Boolean);
  }

  function snippetFor(text, tokens) {
    var ntext = norm(text);
    var pos = -1;
    tokens.forEach(function (token) {
      var p = ntext.indexOf(token);
      if (p !== -1 && (pos === -1 || p < pos)) pos = p;
    });
    if (pos === -1) return text.slice(0, 190) + (text.length > 190 ? "…" : "");
    var start = Math.max(0, pos - 75);
    var end = Math.min(text.length, pos + 175);
    return (start > 0 ? "…" : "") + text.slice(start, end) + (end < text.length ? "…" : "");
  }

  function renderHits(hits, query) {
    if (hits.length === 0) {
      results.innerHTML = "";
      status.textContent = "Sin resultados para «" + query + "». Prueba con otra palabra o revisa el GDD completo.";
      return;
    }

    status.textContent = hits.length + (hits.length === 1 ? " resultado" : " resultados") + " para «" + query + "».";
    var html = [];
    hits.forEach(function (hit) {
      html.push('<article class="panel search-hit">');
      html.push('<h2><a href="' + esc(hit.page.url) + '">' + esc(hit.page.title) + "</a></h2>");
      html.push("<p>" + esc(hit.snippet) + "</p>");
      if (hit.headings.length > 0) {
        html.push('<div class="hit-headings">');
        hit.headings.forEach(function (heading) {
          html.push('<a href="' + esc(hit.page.url + "#" + heading.id) + '">' + esc(heading.text) + "</a>");
        });
        html.push("</div>");
      }
      html.push("</article>");
    });
    results.innerHTML = html.join("\n");
  }

  function runSearch() {
    var query = input.value.trim();
    var params = new URLSearchParams(window.location.search);
    if (query) params.set("q", query);
    else params.delete("q");
    var nextUrl = window.location.pathname + (params.toString() ? "?" + params.toString() : "");
    try {
      window.history.replaceState(null, "", nextUrl);
    } catch (err) {
      /* history API no disponible: se ignora */
    }

    if (!index) {
      status.textContent = loadError || "Cargando índice de búsqueda…";
      return;
    }

    var tokens = tokenize(query);
    if (tokens.length === 0) {
      results.innerHTML = "";
      status.textContent = "Escribe una o más palabras para buscar en el GDD, los ADR, QA, el roadmap y los changelogs.";
      return;
    }

    var hits = [];
    index.forEach(function (page) {
      var titleN = norm(page.title);
      var headings = page.headings || [];
      var headingText = headings.map(function (h) { return norm(h.text); }).join(" ");
      var haystack = titleN + " " + headingText + " " + norm(page.text);
      var matchesAll = tokens.every(function (token) { return haystack.indexOf(token) !== -1; });
      if (!matchesAll) return;

      var score = 0;
      tokens.forEach(function (token) {
        if (titleN.indexOf(token) !== -1) score += 6;
        if (headingText.indexOf(token) !== -1) score += 3;
      });
      var matchedHeadings = headings
        .filter(function (h) {
          var hn = norm(h.text);
          return tokens.some(function (token) { return hn.indexOf(token) !== -1; });
        })
        .slice(0, 4);

      hits.push({
        page: page,
        score: score,
        snippet: snippetFor(page.text || "", tokens),
        headings: matchedHeadings
      });
    });

    hits.sort(function (a, b) {
      return b.score - a.score || a.page.title.localeCompare(b.page.title, "es");
    });
    renderHits(hits.slice(0, 60), query);
  }

  var timer = null;
  input.addEventListener("input", function () {
    window.clearTimeout(timer);
    timer = window.setTimeout(runSearch, 120);
  });

  var params = new URLSearchParams(window.location.search);
  if (params.get("q")) input.value = params.get("q");

  fetch("assets/search-index.json")
    .then(function (response) {
      if (!response.ok) throw new Error("HTTP " + response.status);
      return response.json();
    })
    .then(function (data) {
      index = data;
      loadError = "";
      runSearch();
    })
    .catch(function (error) {
      loadError = "No se pudo cargar el índice de búsqueda (" + error.message + ").";
      status.textContent = loadError;
    });
})();
