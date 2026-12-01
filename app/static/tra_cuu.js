// 3.2 - Tra cứu suất chiếu: kiểm tra bộ lọc, sắp xếp theo cột, hộp thoại xóa.
(function () {
  const $ = (id) => document.getElementById(id);

  // ---------- kiểm tra bộ lọc trước khi gửi ----------
  function datLoi(ten, thongBao) {
    const o = document.querySelector(`[data-error-for="${ten}"]`);
    if (!o) return;
    o.textContent = thongBao || "";
    o.closest(".field").classList.toggle("invalid", !!thongBao);
  }

  const form = $("form-loc");
  form.addEventListener("submit", (e) => {
    const loi = {};
    const tu = $("tu_ngay").value, den = $("den_ngay").value;
    if (tu && den && tu > den) loi.den_ngay = "Đến ngày phải bằng hoặc sau Từ ngày.";
    const tuoi = $("tuoi").value.trim();
    if (tuoi && !(/^\d+$/.test(tuoi) && Number(tuoi) <= 120)) loi.tuoi = "Tuổi phải là số nguyên từ 0 đến 120.";
    if ($("tu_khoa").value.trim().length > 100) loi.tu_khoa = "Từ khóa tối đa 100 ký tự.";
    ["tu_khoa", "tu_ngay", "den_ngay", "tuoi"].forEach((t) => datLoi(t, loi[t]));
    if (Object.keys(loi).length) e.preventDefault();
  });
  ["tu_ngay", "den_ngay", "tuoi", "tu_khoa"].forEach((id) =>
    $(id).addEventListener("input", () => datLoi(id === "tu_ngay" ? "den_ngay" : id)));

  // ---------- sắp xếp theo cột ----------
  const bang = $("bang-kq");
  if (bang) {
    const tbody = bang.tBodies[0];
    const so = (v) => Number(v);
    const chu = (a, b) => a.localeCompare(b, "vi", { numeric: true, sensitivity: "base" });
    bang.querySelectorAll("th[data-kieu]").forEach((th, cot) => {
      th.tabIndex = 0;
      const sapXep = () => {
        const tang = !th.classList.contains("sap-xep-tang");
        bang.querySelectorAll("th").forEach((t) => t.classList.remove("sap-xep-tang", "sap-xep-giam"));
        th.classList.add(tang ? "sap-xep-tang" : "sap-xep-giam");
        const rows = Array.from(tbody.rows);
        rows.sort((r1, r2) => {
          const a = r1.cells[cot].dataset.v || "", b = r2.cells[cot].dataset.v || "";
          const kq = th.dataset.kieu === "so" ? so(a) - so(b) : chu(a, b);
          return tang ? kq : -kq;
        });
        rows.forEach((r) => tbody.appendChild(r));
      };
      th.addEventListener("click", sapXep);
      th.addEventListener("keydown", (e) => { if (e.key === "Enter") sapXep(); });
    });
  }

  // ---------- hộp thoại xóa ----------
  const hop = $("hop-xoa");
  document.querySelectorAll(".js-xoa").forEach((nut) => {
    nut.addEventListener("click", () => {
      $("xoa-ma").textContent = nut.dataset.ma;
      $("xoa-mo-ta").textContent = nut.dataset.moTa;
      const soVe = Number(nut.dataset.soVe);
      const cb = $("xoa-canh-bao");
      cb.hidden = soVe === 0;
      cb.textContent = soVe > 0 ? `Suất này đã bán ${soVe} vé nên không thể xóa.` : "";
      $("form-xoa").action = window.URL_XOA.replace("__MA__", encodeURIComponent(nut.dataset.ma));
      hop.showModal();
    });
  });
  if ($("xoa-huy")) $("xoa-huy").addEventListener("click", () => hop.close());
})();
