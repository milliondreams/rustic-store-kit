// Filters the app cards on the home page by search text and category, and
// adds a Copy button to the store address. It reads only data attributes
// and textContent, so nothing from a package is ever parsed as HTML.
(function () {
  "use strict";

  var cards = Array.prototype.slice.call(document.querySelectorAll("[data-app]"));
  var search = document.querySelector("[data-search]");
  var chips = Array.prototype.slice.call(document.querySelectorAll("[data-category]")).filter(function (el) {
    return el.tagName === "BUTTON";
  });
  var count = document.querySelector("[data-count]");
  var empty = document.querySelector("[data-empty]");
  var category = "";

  function apply() {
    var words = (search ? search.value : "").toLowerCase().split(/\s+/).filter(Boolean);
    var shown = 0;
    cards.forEach(function (card) {
      var text = card.getAttribute("data-text") || "";
      var matches = (!category || card.getAttribute("data-category") === category) &&
        words.every(function (word) { return text.indexOf(word) !== -1; });
      card.hidden = !matches;
      if (matches) shown++;
    });
    if (count) count.textContent = String(shown);
    if (empty) empty.hidden = shown !== 0;
  }

  if (search) search.addEventListener("input", apply);
  chips.forEach(function (chip) {
    chip.addEventListener("click", function () {
      category = chip.getAttribute("data-category") || "";
      chips.forEach(function (other) { other.setAttribute("aria-pressed", String(other === chip)); });
      apply();
    });
  });

  Array.prototype.slice.call(document.querySelectorAll("[data-copy]")).forEach(function (button) {
    var source = button.parentNode.querySelector("[data-copy-text]");
    if (!source || !navigator.clipboard) return;
    // A relative address becomes absolute before it is copied.
    var text = source.textContent.trim();
    if (text.indexOf("://") === -1) text = new URL(text, window.location.href).href;
    source.textContent = text;
    button.hidden = false;
    button.addEventListener("click", function () {
      navigator.clipboard.writeText(text).then(function () {
        button.textContent = "Copied";
        setTimeout(function () { button.textContent = "Copy"; }, 2000);
      });
    });
  });
})();
