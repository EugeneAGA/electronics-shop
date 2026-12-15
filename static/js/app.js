// Подтверждение удаления и отмены
document.querySelectorAll("form[data-confirm]").forEach(function (f) {
  f.addEventListener("submit", function (e) {
    if (!confirm(f.dataset.confirm)) e.preventDefault();
  });
});

// Автоматические GET-фильтры. POST-формы требуют явного подтверждения.
document.querySelectorAll("form[data-auto-filter]").forEach(function (form) {
  var timer;
  form.classList.add("auto-filter-ready");
  function apply() {
    clearTimeout(timer);
    var from = form.elements.namedItem("from");
    var to = form.elements.namedItem("to");
    if (from && to) {
      to.setCustomValidity(from.value > to.value ? "Конечная дата должна быть не раньше начальной." : "");
    }
    if (form.checkValidity()) form.requestSubmit();
    else form.reportValidity();
  }
  form.addEventListener("change", function (event) {
    if (event.target.matches("select, input[type=checkbox], input[type=date]")) apply();
  });
  form.querySelectorAll("input[data-live], input[name=q]").forEach(function (input) {
    input.addEventListener("input", function () {
      clearTimeout(timer);
      timer = setTimeout(apply, 450);
    });
    input.addEventListener("keydown", function (event) {
      if (event.key === "Enter") clearTimeout(timer);
    });
  });
  form.addEventListener("submit", function () { clearTimeout(timer); });
});

// Показывать поля нового адреса при выборе доставки.
var delivery = document.getElementById("delivery");
var address = document.querySelector(".new-address");
if (delivery && address) {
  function syncAddress() {
    var isNew = delivery.value === "new";
    address.hidden = !isNew;
    address.querySelector("details").open = isNew;
  }
  delivery.addEventListener("change", syncAddress);
  syncAddress();
}

// Выбор товаров для архивирования.
var all = document.getElementById("checkAll");
if (all) {
  var rows = Array.from(document.querySelectorAll(".row-check"));
  var buttons = all.form.querySelectorAll(".archive-actions button");
  function syncSelection() {
    var count = rows.filter(function (c) { return c.checked; }).length;
    all.checked = rows.length > 0 && count === rows.length;
    all.indeterminate = count > 0 && count < rows.length;
    all.disabled = rows.length === 0;
    buttons.forEach(function (b) { b.disabled = count === 0; });
  }
  all.addEventListener("change", function () {
    rows.forEach(function (c) { c.checked = all.checked; });
    syncSelection();
  });
  rows.forEach(function (c) { c.addEventListener("change", syncSelection); });
  syncSelection();
}

// Ширина полос в отчёте
document.querySelectorAll(".progress-bar[data-w]").forEach(function (b) {
  b.style.width = b.dataset.w + "%";
});