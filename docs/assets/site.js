/* Los Cuatro Reinos — navegación móvil de la web de documentación */
(function () {
  "use strict";

  var toggle = document.querySelector(".nav-toggle");
  if (!toggle) return;

  function setOpen(open) {
    document.body.classList.toggle("nav-open", open);
    toggle.setAttribute("aria-expanded", open ? "true" : "false");
    toggle.textContent = open ? "Cerrar menú" : "Menú";
  }

  toggle.addEventListener("click", function () {
    setOpen(!document.body.classList.contains("nav-open"));
  });

  document.addEventListener("keydown", function (event) {
    if (event.key === "Escape" && document.body.classList.contains("nav-open")) {
      setOpen(false);
      toggle.focus();
    }
  });

  document.querySelectorAll(".sidebar a").forEach(function (link) {
    link.addEventListener("click", function () {
      if (window.matchMedia("(max-width: 980px)").matches) setOpen(false);
    });
  });
})();
