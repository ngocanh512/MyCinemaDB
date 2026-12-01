// 3.3 - Thống kê: lọc phòng theo rạp, kiểm tra dữ liệu nhập trước khi gửi.
(function () {
  const $ = (id) => document.getElementById(id);

  // ---------- phòng theo rạp ----------
  document.querySelectorAll("select[data-phong]").forEach((elRap) => {
    const elPhong = $(elRap.dataset.phong);
    const nap = () => {
      const chon = elPhong.value || elPhong.dataset.chon || "";
      elPhong.innerHTML = `<option value="">${elRap.value ? "— Chọn phòng —" : "— Chọn rạp trước —"}</option>`;
      window.PHONG.filter((p) => p.MaRap === elRap.value).forEach((p) => {
        const o = new Option(`${p.MaPhong} (${p.SoGhe} ghế)`, p.MaPhong);
        o.selected = p.MaPhong === chon;
        elPhong.add(o);
      });
    };
    elRap.addEventListener("change", () => { elPhong.dataset.chon = ""; nap(); });
    nap();
  });

  // ---------- kiểm tra dữ liệu ----------
  function datLoi(input, thongBao) {
    const field = input.closest(".field");
    const o = field && field.querySelector(".field-error");
    if (o) o.textContent = thongBao || "";
    if (field) field.classList.toggle("invalid", !!thongBao);
  }

  document.querySelectorAll("form.js-kiem-tra").forEach((form) => {
    form.addEventListener("submit", (e) => {
      let ok = true;
      form.querySelectorAll("input, select").forEach((el) => {
        if (el.type === "hidden") return;
        let loi = "";
        const v = el.value.trim();
        if (el.required && !v) loi = "Vui lòng nhập thông tin này.";
        else if (el.type === "number" && v) {
          const n = Number(v), min = el.min !== "" ? Number(el.min) : -Infinity, max = el.max !== "" ? Number(el.max) : Infinity;
          if (!Number.isFinite(n)) loi = "Phải là một số.";
          else if (el.step === "1" && !Number.isInteger(n)) loi = "Phải là số nguyên.";
          else if (n < min || n > max) loi = max === Infinity ? `Không được nhỏ hơn ${min}.` : `Phải từ ${min} đến ${max}.`;
        }
        datLoi(el, loi);
        if (loi) ok = false;
      });
      const tu = form.querySelector("[name=tu_ngay]"), den = form.querySelector("[name=den_ngay]");
      if (tu && den && tu.value && den.value && tu.value > den.value) {
        datLoi(den, "Đến ngày phải bằng hoặc sau Từ ngày.");
        ok = false;
      }
      if (!ok) e.preventDefault();
    });
    form.querySelectorAll("input, select").forEach((el) =>
      el.addEventListener("input", () => datLoi(el, "")));
  });
})();
