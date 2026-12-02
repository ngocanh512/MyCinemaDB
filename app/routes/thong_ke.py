"""3.3 - Thống kê & công cụ (Tuấn).

Ba thẻ, mỗi thẻ minh họa một hàm / thủ tục:
  - hieu-qua : thủ tục câu 2.3  sp_ThongKeHieuQuaPhim(tu_ngay, den_ngay, rap, doanh_thu_min, ty_le_min)
  - cong-suat: hàm câu 2.4      fn_TyLeSuDungPhong(rap, phong, ngay)  (+ các biến @ hàm ghi lại)
  - day-ghe  : hàm câu 2.4      fn_TimDayGheTrong(suat_chieu, so_ghe, loai_ghe)
"""
import calendar
import datetime
import re

from flask import Blueprint, render_template, request

import db

bp = Blueprint("thong_ke", __name__, url_prefix="/thong-ke")

THE = ["hieu-qua", "cong-suat", "day-ghe"]
LOAI_GHE = ["Thường", "VIP", "Đôi"]
GIO_MO = 8 * 60      # 08:00, khớp với hàm fn_TyLeSuDungPhong
GIO_DONG = 24 * 60
DOANH_THU_TOI_DA = 2_000_000_000   # p_DoanhThuToiThieu là INT (tối đa ~2,1 tỷ)


def _ngay(s):
    try:
        return datetime.date.fromisoformat(s)
    except (TypeError, ValueError):
        return None


def _so_nguyen(chuoi):
    """Chuỗi chỉ gồm chữ số 0-9 -> int, ngược lại None.

    Không dùng str.isdigit(): nó nhận cả ký tự như '²' mà int() lại báo lỗi (trang lỗi 500)."""
    return int(chuoi) if re.fullmatch(r"[0-9]+", chuoi or "") else None


def _phut(t):
    """TIME (timedelta) -> số phút từ 00:00."""
    return int(t.total_seconds()) // 60 if isinstance(t, datetime.timedelta) else 0


# ---------------------------------------------------------------------------
def _hieu_qua(a):
    hom_nay = datetime.date.today()
    f = {
        "tu_ngay": a.get("tu_ngay") or hom_nay.replace(day=1).isoformat(),
        "den_ngay": a.get("den_ngay") or hom_nay.replace(
            day=calendar.monthrange(hom_nay.year, hom_nay.month)[1]).isoformat(),
        "rap": (a.get("rap") or "").strip(),
        "doanh_thu": (a.get("doanh_thu") or "").strip(),
        "ty_le": (a.get("ty_le") or "").strip(),
    }
    loi = {}
    tu, den = _ngay(f["tu_ngay"]), _ngay(f["den_ngay"])
    if not tu:
        loi["tu_ngay"] = "Vui lòng chọn Từ ngày."
    if not den:
        loi["den_ngay"] = "Vui lòng chọn Đến ngày."
    if tu and den and tu > den:
        loi["den_ngay"] = "Đến ngày phải bằng hoặc sau Từ ngày."
    doanh_thu = 0
    if f["doanh_thu"]:
        doanh_thu = _so_nguyen(f["doanh_thu"])
        if doanh_thu is None:
            loi["doanh_thu"] = "Doanh thu tối thiểu là số nguyên không âm."
        elif doanh_thu > DOANH_THU_TOI_DA:   # tham số thủ tục kiểu INT
            loi["doanh_thu"] = "Doanh thu tối thiểu không được vượt quá 2.000.000.000 đ."
    ty_le = 0
    if f["ty_le"]:
        try:
            ty_le = float(f["ty_le"])
            if not 0 <= ty_le <= 100:
                raise ValueError
        except ValueError:
            loi["ty_le"] = "Tỷ lệ lấp đầy phải từ 0 đến 100."

    kq, thong_bao = [], None
    if loi:
        thong_bao = "Bộ lọc chưa hợp lệ, xem các ô báo đỏ."
    else:
        try:
            bang = db.call_proc("sp_ThongKeHieuQuaPhim", (tu, den, f["rap"] or None, doanh_thu, ty_le))
            kq = bang[0] if bang else []
        except db.DbError as e:
            thong_bao = e.message
    tong = {
        "doanh_thu": sum(int(r["DoanhThuVe"] or 0) for r in kq),
        "ve": sum(int(r["SoVeBan"] or 0) for r in kq),
        "suat": sum(int(r["SoSuatChieu"] or 0) for r in kq),
        "max": max([int(r["DoanhThuVe"] or 0) for r in kq] or [1]) or 1,
    }
    return {"f": f, "loi": loi, "thong_bao": thong_bao, "kq": kq, "tong": tong}


# ---------------------------------------------------------------------------
def _cong_suat(a):
    f = {"rap": (a.get("rap") or "").strip(), "phong": (a.get("phong") or "").strip(),
         "ngay": (a.get("ngay") or "").strip()}
    da_gui = "ngay" in a
    loi, kq, thong_bao = {}, None, None
    if da_gui:
        if not f["rap"]:
            loi["rap"] = "Vui lòng chọn rạp."
        if not f["phong"]:
            loi["phong"] = "Vui lòng chọn phòng."
        ngay = _ngay(f["ngay"])
        if not ngay:
            loi["ngay"] = "Vui lòng chọn ngày."
        if loi:
            thong_bao = "Thông tin chưa hợp lệ, xem các ô báo đỏ."
        else:
            try:
                r1, r2 = db.query_cung_phien([
                    ("SELECT fn_TyLeSuDungPhong(%s, %s, %s) AS TyLe", (f["rap"], f["phong"], ngay)),
                    ("SELECT @tong_phut_chieu AS TongPhut, @phut_lo_qua_ngay_sau AS PhutLo, "
                     "@gio_ket_thuc_tinh AS GioKetThuc, @so_khoang_nghi_ngan AS SoNghiNgan, "
                     "@chi_tiet_khoang_nghi AS ChiTietNghi", None),
                ])
                kq = {**r1[0], **r2[0]}
                kq["TyLe"] = float(kq["TyLe"] or 0)
                ket_thuc = int(kq["GioKetThuc"] or GIO_DONG)
                kq["PhutHoatDong"] = ket_thuc - GIO_MO
                suat = db.query(
                    "SELECT sc.MaSuatChieu, sc.GioBatDau, sc.GioKetThuc, p.TuaDe "
                    "FROM SUAT_CHIEU sc JOIN PHIM p ON p.MaPhim = sc.MaPhim "
                    "WHERE sc.MaRap = %s AND sc.MaPhong = %s AND sc.NgayChieu = %s ORDER BY sc.GioBatDau",
                    (f["rap"], f["phong"], ngay))
                tong_truc = max(ket_thuc, GIO_DONG) - GIO_MO
                for s in suat:  # vị trí từng suất trên thanh thời gian 08:00 -> hết ngày
                    bd, kt = _phut(s["GioBatDau"]), _phut(s["GioKetThuc"])
                    if kt <= bd:
                        kt += 24 * 60
                    s["trai"] = max(0, (bd - GIO_MO)) * 100 / tong_truc
                    s["rong"] = (kt - max(bd, GIO_MO)) * 100 / tong_truc
                kq["suat"] = suat
                kq["moc"] = [(h, (h * 60 - GIO_MO) * 100 / tong_truc)
                             for h in range(8, (GIO_MO + tong_truc) // 60 + 1, 2)]
            except db.DbError as e:
                thong_bao = e.message
    return {"f": f, "loi": loi, "thong_bao": thong_bao, "kq": kq}


# ---------------------------------------------------------------------------
def _day_ghe(a):
    f = {"suat": (a.get("suat") or "").strip(), "so_ghe": (a.get("so_ghe") or "").strip(),
         "loai": (a.get("loai") or "Thường").strip()}
    da_gui = "suat" in a and "so_ghe" in a   # chỉ có ?suat=... (từ trang Tra cứu) -> chỉ xem sơ đồ ghế
    loi, kq, thong_bao = {}, None, None
    if da_gui:
        if not f["suat"]:
            loi["suat"] = "Vui lòng chọn suất chiếu."
        so_ghe = _so_nguyen(f["so_ghe"])
        if so_ghe is None or not 1 <= so_ghe <= 10:
            loi["so_ghe"] = "Số ghế phải là số nguyên từ 1 đến 10."
        if f["loai"] not in LOAI_GHE:
            loi["loai"] = "Loại ghế phải là Thường, VIP hoặc Đôi."
        if loi:
            thong_bao = "Thông tin chưa hợp lệ, xem các ô báo đỏ."
        else:
            so_ghe = int(f["so_ghe"])
            try:
                ghe_dau = db.call_func("fn_TimDayGheTrong", (f["suat"], so_ghe, f["loai"]))
                kq = {"ghe_dau": ghe_dau, "so_ghe": so_ghe, "loai": f["loai"]}
            except db.DbError as e:
                thong_bao = e.message
    # sơ đồ ghế của suất đang chọn (vẽ cả khi chưa tìm)
    so_do = []
    if f["suat"]:
        try:
            ghe = db.query(
                "SELECT g.MaGhe, g.LoaiGhe, (v.MaVe IS NOT NULL) AS DaBan "
                "FROM SUAT_CHIEU sc JOIN GHE g ON g.MaRap = sc.MaRap AND g.MaPhong = sc.MaPhong "
                "LEFT JOIN VE v ON v.MaSuatChieu = sc.MaSuatChieu AND v.MaRap = g.MaRap "
                " AND v.MaPhong = g.MaPhong AND v.MaGhe = g.MaGhe "
                "WHERE sc.MaSuatChieu = %s", (f["suat"],))
        except db.DbError:
            ghe = []
        chon = set()
        if kq and kq["ghe_dau"]:  # đánh dấu dãy ghế tìm được
            hang, so = kq["ghe_dau"][0], int(re.sub(r"\D", "", kq["ghe_dau"]) or 0)
            chon = {f"{hang}{so + i:0{len(kq['ghe_dau']) - 1}d}" for i in range(kq["so_ghe"])}
        hang_map = {}
        for g in sorted(ghe, key=lambda g: (g["MaGhe"][0], int(re.sub(r"\D", "", g["MaGhe"]) or 0))):
            g["chon"] = g["MaGhe"] in chon
            hang_map.setdefault(g["MaGhe"][0], []).append(g)
        so_do = list(hang_map.items())
    return {"f": f, "loi": loi, "thong_bao": thong_bao, "kq": kq, "so_do": so_do}


# ---------------------------------------------------------------------------
@bp.route("/")
def trang():
    the = request.args.get("the", "hieu-qua")
    if the not in THE:
        the = "hieu-qua"
    try:
        chon = {
            "rap": db.query("SELECT MaRap, TenRap FROM RAP_PHIM ORDER BY MaRap"),
            "phong": db.query("SELECT MaRap, MaPhong, SoGhe FROM PHONG_CHIEU ORDER BY MaRap, MaPhong"),
            "suat": db.query(
                "SELECT sc.MaSuatChieu, sc.NgayChieu, sc.GioBatDau, sc.MaRap, sc.MaPhong, p.TuaDe, "
                "(TIMESTAMP(sc.NgayChieu, sc.GioBatDau) + INTERVAL 15 MINUTE >= NOW()) AS ConBan "
                "FROM SUAT_CHIEU sc JOIN PHIM p ON p.MaPhim = sc.MaPhim "
                "ORDER BY sc.NgayChieu, sc.GioBatDau, sc.MaRap"),
        }
        loi_chung = None
    except db.DbError as e:
        chon, loi_chung = {"rap": [], "phong": [], "suat": []}, e.message

    du_lieu = {"hieu-qua": _hieu_qua, "cong-suat": _cong_suat, "day-ghe": _day_ghe}[the](request.args)
    co_loi = bool(du_lieu["loi"])
    return render_template("thong_ke.html", the=the, d=du_lieu, loi_chung=loi_chung,
                           loai_ghe=LOAI_GHE, **chon), (400 if co_loi else 200)
