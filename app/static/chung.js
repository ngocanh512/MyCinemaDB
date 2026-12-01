// Dùng chung mọi trang.
// Ô chọn ngày gốc của trình duyệt hiển thị theo ngôn ngữ máy (có máy là tháng/ngày/năm), dễ nhập nhầm.
// Ở đây mỗi <input type="date"> được thay bằng ô gõ theo kiểu Việt Nam dd/mm/yyyy:
//   - gõ số, dấu "/" tự chèn; nút lịch bên phải vẫn mở bảng chọn ngày của trình duyệt;
//   - ô date gốc được giữ lại (ẩn) và vẫn mang name + giá trị yyyy-mm-dd gửi lên máy chủ,
//     nên code kiểm tra ở từng trang và phía máy chủ không phải đổi gì.
(function () {
  const pad = (n) => String(n).padStart(2, "0");
  const isoSangVN = (iso) => (iso ? iso.split("-").reverse().join("/") : "");

  function vnSangIso(text) {
    const m = /^(\d{2})\/(\d{2})\/(\d{4})$/.exec(text);
    if (!m) return null;
    const [d, mo, y] = [+m[1], +m[2], +m[3]];
    const dt = new Date(y, mo - 1, d);
    if (dt.getFullYear() !== y || dt.getMonth() !== mo - 1 || dt.getDate() !== d) return null;
    return `${y}-${pad(mo)}-${pad(d)}`;
  }

  function datLoi(o, thongBao) {
    const field = o.closest(".field");
    const loi = field && field.querySelector(".field-error");
    if (loi) loi.textContent = thongBao || "";
    if (field) field.classList.toggle("invalid", !!thongBao);
  }

  document.querySelectorAll('input[type="date"]').forEach((goc) => {
    const boc = document.createElement("div");
    boc.className = "date-wrap";
    goc.parentNode.insertBefore(boc, goc);

    const o = document.createElement("input");
    o.type = "text";
    o.inputMode = "numeric";
    o.autocomplete = "off";
    o.placeholder = "dd/mm/yyyy";
    o.maxLength = 10;
    o.disabled = goc.disabled;
    o.value = isoSangVN(goc.value);
    if (goc.id) { o.id = goc.id + "_vn"; const nhan = document.querySelector(`label[for="${goc.id}"]`); if (nhan) nhan.htmlFor = o.id; }

    const nut = document.createElement("button");
    nut.type = "button";
    nut.className = "date-btn";
    nut.title = "Chọn ngày trên lịch";
    nut.disabled = goc.disabled;
    nut.innerHTML = '<svg viewBox="0 0 20 20" width="16" height="16" fill="none" stroke="currentColor" stroke-width="1.6"><rect x="3" y="4.5" width="14" height="12" rx="2"/><path d="M3 8.5h14M7 2.5v4M13 2.5v4"/></svg>';

    goc.classList.add("date-native");
    goc.tabIndex = -1;
    boc.append(o, nut, goc);

    const thu = document.createElement("div");
    thu.className = "date-hint";
    boc.insertAdjacentElement("afterend", thu);
    const ghiThu = () => {
      thu.textContent = goc.value
        ? new Date(goc.value + "T00:00").toLocaleDateString("vi-VN", { weekday: "long" })
        : "";
    };

    let dangGo = false;       // true khi thay đổi đến từ việc gõ tay (không đồng bộ ngược lại ô chữ)
    const baoTrang = () => {  // báo cho code của trang biết giá trị đã đổi
      dangGo = true;
      goc.dispatchEvent(new Event("input", { bubbles: true }));
      goc.dispatchEvent(new Event("change", { bubbles: true }));
      dangGo = false;
    };

    // gõ tay: tự chèn dấu /
    o.addEventListener("input", () => {
      const so = o.value.replace(/\D/g, "").slice(0, 8);
      o.value = so.length > 4 ? `${so.slice(0, 2)}/${so.slice(2, 4)}/${so.slice(4)}`
              : so.length > 2 ? `${so.slice(0, 2)}/${so.slice(2)}` : so;
      const iso = vnSangIso(o.value);
      const cu = goc.value;
      goc.value = iso || "";
      if (so.length === 8 && !iso) datLoi(o, "Ngày không tồn tại, nhập theo dạng ngày/tháng/năm.");
      else datLoi(o, "");
      ghiThu();
      if (goc.value !== cu) baoTrang();
    });
    o.addEventListener("blur", () => {
      if (o.value && !goc.value) datLoi(o, "Nhập ngày theo dạng ngày/tháng/năm, VD 08/12/2026.");
    });

    // chọn trên lịch
    nut.addEventListener("click", () => {
      try { goc.showPicker(); } catch (e) { o.focus(); }
    });
    goc.addEventListener("change", () => {   // chọn ngày trên bảng lịch
      if (!dangGo) { o.value = isoSangVN(goc.value); datLoi(o, ""); }
      ghiThu();
    });

    // nút "Làm mới" (reset) của form
    if (goc.form) goc.form.addEventListener("reset", () => setTimeout(() => { o.value = isoSangVN(goc.value); ghiThu(); }, 0));

    ghiThu();
  });
})();
