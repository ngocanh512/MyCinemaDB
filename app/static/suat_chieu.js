// 3.1 - Kiểm tra dữ liệu phía trình duyệt cho form suất chiếu.
// Thủ tục sp_Them/Sua/XoaSuatChieu vẫn kiểm tra lại toàn bộ; phần này giúp
// người dùng thấy lỗi ngay khi nhập, trước khi gửi lên máy chủ.
(function () {
  const D = window.DU_LIEU;
  const $ = (id) => document.getElementById(id);
  const form = $("form-suat");
  const elPhim = $("phim"), elRap = $("rap"), elPhong = $("phong");
  const elNgay = $("ngay"), elBd = $("gio_bd"), elKt = $("gio_kt");

  const phimTheoMa = Object.fromEntries(D.phim.map((p) => [p.MaPhim, p]));

  // ---------- tiện ích ----------
  const phut = (hhmm) => {
    if (!hhmm) return null;
    const [h, m] = hhmm.split(":").map(Number);
    return h * 60 + m;
  };
  const hhmm = (tong) => {
    tong = ((tong % 1440) + 1440) % 1440;
    return String(Math.floor(tong / 60)).padStart(2, "0") + ":" + String(tong % 60).padStart(2, "0");
  };
  const ngayISO = (v) => (v ? String(v).slice(0, 10) : "");
  const ngayVN = (iso) => (iso ? iso.split("-").reverse().join("/") : "");

  // Thời lượng khung giờ, giờ kết thúc nhỏ hơn giờ bắt đầu = qua nửa đêm (RB 18)
  function thoiLuongKhung() {
    const bd = phut(elBd.value), kt = phut(elKt.value);
    if (bd === null || kt === null) return null;
    return kt > bd ? kt - bd : kt + 1440 - bd;
  }

  // ---------- phòng theo rạp ----------
  function napPhong() {
    const rap = elRap.value;
    const dangChon = elPhong.value || elPhong.dataset.chon || "";
    elPhong.innerHTML = "";
    const dau = document.createElement("option");
    dau.value = "";
    dau.textContent = rap ? "— Chọn phòng —" : "— Chọn rạp trước —";
    elPhong.appendChild(dau);
    D.phong.filter((p) => p.MaRap === rap).forEach((p) => {
      const o = document.createElement("option");
      o.value = p.MaPhong;
      o.textContent = `${p.MaPhong} (${p.SoGhe} ghế)`;
      if (p.MaPhong === dangChon) o.selected = true;
      elPhong.appendChild(o);
    });
  }

  // ---------- gợi ý giờ kết thúc theo thời lượng phim ----------
  let gioKtTuDong = null;
  function capNhatGoiY(tuDienGioKt) {
    const p = phimTheoMa[elPhim.value];
    const hintPhim = $("hint-phim"), hintGio = $("hint-gio");
    hintPhim.textContent = p
      ? `Thời lượng ${p.ThoiLuong} phút` + (p.NgayKhoiChieu ? ` · khởi chiếu ${ngayVN(ngayISO(p.NgayKhoiChieu))}` : "")
      : "";
    if (!p || !elBd.value) { hintGio.textContent = ""; return; }
    // làm tròn lên bội số 5 phút
    const ketThucSomNhat = Math.ceil((phut(elBd.value) + p.ThoiLuong) / 5) * 5;
    if (tuDienGioKt && !D.khoa && (!elKt.value || elKt.value === gioKtTuDong)) {
      elKt.value = gioKtTuDong = hhmm(ketThucSomNhat);
      elKt.dispatchEvent(new Event("change"));   // để ô giờ 24h (chung.js) hiện giá trị mới
    }
    const khung = thoiLuongKhung();
    hintGio.textContent = `Kết thúc sớm nhất ${hhmm(ketThucSomNhat)}` +
      (khung !== null ? ` · khung giờ hiện tại ${khung} phút` : "") +
      (ketThucSomNhat >= 1440 ? " (qua nửa đêm)" : "");
  }

  // ---------- kiểm tra dữ liệu ----------
  function datLoi(ten, thongBao) {
    const o = document.querySelector(`[data-error-for="${ten}"]`);
    if (o) o.textContent = thongBao || "";
    const field = o ? o.closest(".field") : null;
    if (field) field.classList.toggle("invalid", !!thongBao);
  }

  function kiemTra() {
    const loi = {};
    const ma = $("ma").value.trim();
    if (!/^[A-Za-z0-9_]{1,10}$/.test(ma)) loi.ma = "Mã suất chiếu gồm 1–10 ký tự chữ, số hoặc dấu gạch dưới.";
    if (!elPhim.value) loi.phim = "Vui lòng chọn phim.";
    if (!elRap.value) loi.rap = "Vui lòng chọn rạp.";
    if (!elPhong.value) loi.phong = "Vui lòng chọn phòng chiếu.";
    if (!elNgay.value) loi.ngay = "Vui lòng chọn ngày chiếu.";
    if (!elBd.value) loi.gio_bd = "Vui lòng nhập giờ bắt đầu.";
    if (!elKt.value) loi.gio_kt = "Vui lòng nhập giờ kết thúc.";

    if (!D.khoa) {
      const p = phimTheoMa[elPhim.value];
      // RB 19: không chiếu trước ngày khởi chiếu
      if (p && p.NgayKhoiChieu && elNgay.value && elNgay.value < ngayISO(p.NgayKhoiChieu)) {
        loi.ngay = `Phim khởi chiếu ngày ${ngayVN(ngayISO(p.NgayKhoiChieu))}, không thể chiếu trước ngày này.`;
      }
      if (elBd.value && elKt.value) {
        const khung = thoiLuongKhung();
        if (elBd.value === elKt.value) loi.gio_kt = "Giờ kết thúc phải khác giờ bắt đầu.";
        // RB 18: khung giờ phải đủ thời lượng phim
        else if (p && khung < p.ThoiLuong) {
          loi.gio_kt = `Khung giờ chỉ ${khung} phút, ngắn hơn thời lượng phim (${p.ThoiLuong} phút).`;
        }
      }
      // RB 20: khi thêm mới hoặc đổi ngày/giờ, thời điểm bắt đầu không được ở quá khứ
      const doiThoiGian = D.cheDo === "them" ||
        elNgay.value !== D.goc.ngay || elBd.value !== D.goc.gio_bd || elKt.value !== D.goc.gio_kt;
      if (doiThoiGian && elNgay.value && elBd.value && new Date(`${elNgay.value}T${elBd.value}`) < new Date()) {
        loi.gio_bd = "Thời điểm bắt đầu đã ở trong quá khứ.";
      }
    }

    ["ma", "phim", "rap", "phong", "ngay", "gio_bd", "gio_kt"].forEach((t) => datLoi(t, loi[t]));
    return Object.keys(loi).length === 0;
  }

  // ---------- gắn sự kiện ----------
  if (form) {
    elRap.addEventListener("change", () => { elPhong.dataset.chon = ""; napPhong(); datLoi("rap"); datLoi("phong"); });
    elPhim.addEventListener("change", () => { capNhatGoiY(true); datLoi("phim"); });
    elBd.addEventListener("change", () => { capNhatGoiY(true); datLoi("gio_bd"); });
    elKt.addEventListener("change", () => { capNhatGoiY(false); datLoi("gio_kt"); });
    elNgay.addEventListener("change", () => datLoi("ngay"));
    form.addEventListener("submit", (e) => {
      if (!kiemTra()) {
        e.preventDefault();
        const dau = form.querySelector(".field.invalid input, .field.invalid select");
        if (dau && !dau.disabled) dau.focus();
      }
    });
    const nutMoi = $("nut-lam-moi");
    if (nutMoi) nutMoi.addEventListener("click", () => setTimeout(() => {
      elPhong.dataset.chon = ""; napPhong(); gioKtTuDong = null; capNhatGoiY(false);
      document.querySelectorAll("[data-error-for]").forEach((o) => datLoi(o.dataset.errorFor));
    }, 0));
    napPhong();
    capNhatGoiY(false);
  }

  // ---------- lọc nhanh danh sách ----------
  const boDau = (s) => s.normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/đ/g, "d").replace(/Đ/g, "D").toLowerCase();
  const oTim = $("tim");
  if (oTim) {
    oTim.addEventListener("input", () => {
      const tu = boDau(oTim.value.trim());
      let dem = 0;
      document.querySelectorAll("#bang tbody tr[data-search]").forEach((tr) => {
        const hien = !tu || boDau(tr.dataset.search).includes(tu);
        tr.hidden = !hien;
        if (hien) dem++;
      });
      $("dem").textContent = `(${dem})`;
    });
  }

  // ---------- hộp thoại xóa ----------
  const hop = $("hop-xoa");
  document.querySelectorAll(".js-xoa").forEach((nut) => {
    nut.addEventListener("click", () => {
      $("xoa-ma").textContent = nut.dataset.ma;
      $("xoa-mo-ta").textContent = nut.dataset.moTa;
      const soVe = Number(nut.dataset.soVe);
      const canhBao = $("xoa-canh-bao");
      canhBao.hidden = soVe === 0;
      canhBao.textContent = soVe > 0
        ? `Suất này đã bán ${soVe} vé nên không thể xóa.` : "";
      $("form-xoa").action = D.urlXoa.replace("__MA__", encodeURIComponent(nut.dataset.ma));
      hop.showModal();
    });
  });
  $("xoa-huy").addEventListener("click", () => hop.close());
})();
