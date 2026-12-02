// Dùng chung mọi trang: ô ngày kiểu dd/mm/yyyy và ô giờ kiểu 24 giờ HH:MM.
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

// ---------------------------------------------------------------------------
// Ô giờ gốc (<input type="time">) hiện SA/CH hoặc AM/PM tùy ngôn ngữ máy.
// Thay bằng ô gõ 24 giờ HH:MM: gõ 0930 -> 09:30; mũi tên lên/xuống tăng/giảm 5 phút.
// Ô gốc được giữ lại (ẩn) và vẫn mang name + giá trị HH:MM gửi lên máy chủ.
(function () {
  const pad = (n) => String(n).padStart(2, "0");
  const hopLe = (t) => {
    const m = /^(\d{2}):(\d{2})$/.exec(t);
    return m && +m[1] <= 23 && +m[2] <= 59 ? t : null;
  };

  function datLoi(o, thongBao) {
    const field = o.closest(".field");
    const loi = field && field.querySelector(".field-error");
    if (loi) loi.textContent = thongBao || "";
    if (field) field.classList.toggle("invalid", !!thongBao);
  }

  document.querySelectorAll('input[type="time"]').forEach((goc) => {
    const boc = document.createElement("div");
    boc.className = "time-wrap";
    goc.parentNode.insertBefore(boc, goc);

    const o = document.createElement("input");
    o.type = "text";
    o.inputMode = "numeric";
    o.autocomplete = "off";
    o.placeholder = "HH:MM";
    o.maxLength = 5;
    o.disabled = goc.disabled;
    o.readOnly = goc.readOnly;
    if (goc.readOnly) o.tabIndex = -1;
    o.value = (goc.value || "").slice(0, 5);
    o.title = "Giờ 24h, VD 09:30 hoặc 21:45. Mũi tên lên/xuống: ±5 phút";
    if (goc.id) { o.id = goc.id + "_24h"; const nhan = document.querySelector(`label[for="${goc.id}"]`); if (nhan) nhan.htmlFor = o.id; }

    goc.classList.add("date-native");
    goc.tabIndex = -1;
    boc.append(o, goc);

    let dangGo = false;
    const ghi = (gio) => {   // ghi giá trị vào ô gốc và báo cho code của trang
      if (goc.value === gio) return;
      goc.value = gio;
      dangGo = true;
      goc.dispatchEvent(new Event("input", { bubbles: true }));
      goc.dispatchEvent(new Event("change", { bubbles: true }));
      dangGo = false;
    };

    o.addEventListener("input", () => {
      const so = o.value.replace(/\D/g, "").slice(0, 4);
      o.value = so.length > 2 ? `${so.slice(0, 2)}:${so.slice(2)}` : so;
      const gio = so.length === 4 ? hopLe(o.value) : null;
      if (so.length === 4 && !gio) datLoi(o, "Giờ từ 00:00 đến 23:59.");
      else datLoi(o, "");
      ghi(gio || "");
    });
    o.addEventListener("blur", () => {
      if (!o.value) return;
      const so = o.value.replace(/\D/g, "");
      if (so.length === 1 || so.length === 2) {           // gõ "9" hoặc "21" -> 09:00 / 21:00
        const h = +so;
        if (h <= 23) { o.value = `${pad(h)}:00`; datLoi(o, ""); ghi(o.value); return; }
      }
      if (!goc.value) datLoi(o, "Nhập giờ dạng 24h HH:MM, VD 09:30 hoặc 21:45.");
    });
    o.addEventListener("keydown", (e) => {               // mũi tên: ±5 phút
      if (o.readOnly || (e.key !== "ArrowUp" && e.key !== "ArrowDown")) return;
      e.preventDefault();
      const [h, m] = (hopLe(o.value) || "00:00").split(":").map(Number);
      let p = h * 60 + m + (e.key === "ArrowUp" ? 5 : -5);
      p = ((p % 1440) + 1440) % 1440;
      o.value = `${pad(Math.floor(p / 60))}:${pad(p % 60)}`;
      datLoi(o, "");
      ghi(o.value);
    });

    // code của trang tự đặt giá trị (VD tự điền giờ kết thúc) -> cập nhật ô chữ
    goc.addEventListener("change", () => { if (!dangGo) { o.value = (goc.value || "").slice(0, 5); datLoi(o, ""); } });
    if (goc.form) goc.form.addEventListener("reset", () => setTimeout(() => { o.value = (goc.value || "").slice(0, 5); }, 0));
  });
})();

// ---------------------------------------------------------------------------
// Nút × để đóng thông báo; khóa nút gửi khi form đang được gửi (tránh bấm 2 lần).
(function () {
  document.querySelectorAll(".alert").forEach((a) => {
    const nut = document.createElement("button");
    nut.type = "button";
    nut.className = "alert-close";
    nut.setAttribute("aria-label", "Đóng thông báo");
    nut.textContent = "×";
    nut.addEventListener("click", () => a.remove());
    a.appendChild(nut);
  });

  // Lắng nghe ở document: chạy SAU phần kiểm tra dữ liệu của từng trang,
  // nên chỉ khóa nút khi form thật sự được gửi đi.
  document.addEventListener("submit", (e) => {
    if (e.defaultPrevented) return;
    e.target.querySelectorAll('button[type="submit"]').forEach((b) => {
      b.dataset.nhan = b.textContent;
      b.textContent = "Đang xử lý…";
      setTimeout(() => { b.disabled = true; }, 0);
    });
  });
  // Quay lại bằng nút Back của trình duyệt: mở khóa nút
  window.addEventListener("pageshow", () => {
    document.querySelectorAll('button[type="submit"][disabled]').forEach((b) => {
      b.disabled = false;
      if (b.dataset.nhan) b.textContent = b.dataset.nhan;
    });
  });
})();
