// Markiert die sichtbare "Pille" um das Google-Suchfeld mit .gt-box,
// damit terminal.css ihr einen gruenen Rahmen geben kann.
// Google aendert seine Klassennamen oft, deshalb wird die Pille ueber
// den abgerundeten Vorfahren des Suchfelds gesucht statt ueber Klassen.
(function () {
  function mark() {
    var q = document.querySelector('textarea[name="q"], input[name="q"]');
    if (!q) return;
    var el = q.parentElement;
    for (var i = 0; el && i < 8; i++, el = el.parentElement) {
      if (el.classList.contains('gt-box')) return;
      var r = parseFloat(getComputedStyle(el).borderTopLeftRadius) || 0;
      if (r >= 16 && el.offsetWidth > 250) {
        el.classList.add('gt-box');
        return;
      }
    }
  }
  mark();
  new MutationObserver(mark).observe(document.documentElement, { childList: true, subtree: true });
})();
