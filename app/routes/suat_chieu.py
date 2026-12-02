"""3.1 - Màn hình thêm / sửa / xóa SUAT_CHIEU (Trần Đại Trí).

Mọi thao tác ghi dữ liệu đều gọi thủ tục của câu 2.1:
    sp_ThemSuatChieu, sp_SuaSuatChieu, sp_XoaSuatChieu
Thủ tục kiểm tra lại toàn bộ ràng buộc (RB 1, 18-21...) và báo lỗi bằng SIGNAL;
ứng dụng hiện nguyên văn câu báo lỗi đó cho người dùng.
"""
import datetime
import re

from flask import Blueprint, flash, redirect, render_template, request, url_for

import db

bp = Blueprint("suat_chieu", __name__, url_prefix="/suat-chieu")

DINH_DANG = ["2D", "3D", "IMAX"]
NGON_NGU = ["Phụ đề", "Lồng tiếng"]
MA_HOP_LE = re.compile(r"^[A-Za-z0-9_]{1,10}$")

SQL_DANH_SACH = """
SELECT sc.MaSuatChieu, sc.NgayChieu, sc.GioBatDau, sc.GioKetThuc,
       sc.DinhDang, sc.HinhThucNgonNgu,
       sc.MaPhim, p.TuaDe, p.ThoiLuong,
       sc.MaRap, r.TenRap, sc.MaPhong, pc.SoGhe,
       sc.MaQuanLy, CONCAT(nv.Ho, ' ', nv.Ten) AS TenQuanLy,
       (SELECT COUNT(*) FROM VE v WHERE v.MaSuatChieu = sc.MaSuatChieu) AS SoVe
FROM SUAT_CHIEU sc
JOIN PHIM p         ON p.MaPhim = sc.MaPhim
JOIN RAP_PHIM r     ON r.MaRap = sc.MaRap
JOIN PHONG_CHIEU pc ON pc.MaRap = sc.MaRap AND pc.MaPhong = sc.MaPhong
LEFT JOIN NHAN_VIEN nv ON nv.MaNhanVien = sc.MaQuanLy
ORDER BY sc.NgayChieu DESC, sc.GioBatDau, sc.MaRap
"""


def _du_lieu_chon():
    """Dữ liệu cho các danh sách chọn trên form."""
    phim = db.query("SELECT MaPhim, TuaDe, ThoiLuong, NgayKhoiChieu FROM PHIM ORDER BY TuaDe")
    for p in phim:  # đưa ngày về dạng YYYY-MM-DD để JavaScript so sánh
        p["NgayKhoiChieu"] = db.date_to_str(p["NgayKhoiChieu"], "%Y-%m-%d") or None
    return {
        "phim": phim,
        "rap": db.query("SELECT MaRap, TenRap FROM RAP_PHIM ORDER BY MaRap"),
        "phong": db.query("SELECT MaRap, MaPhong, SoGhe FROM PHONG_CHIEU ORDER BY MaRap, MaPhong"),
        "quan_ly": db.query(
            "SELECT q.MaNhanVien, CONCAT(n.Ho, ' ', n.Ten) AS HoTen, n.MaRap, q.CapQuyen "
            "FROM QUAN_TRI_VIEN q JOIN NHAN_VIEN n ON n.MaNhanVien = q.MaNhanVien "
            "ORDER BY q.MaNhanVien"),
        "dinh_dang": DINH_DANG,
        "ngon_ngu": NGON_NGU,
    }


def _tiep():
    """Trang cần quay về sau khi lưu (VD trang tra cứu 3.2). Chỉ nhận đường dẫn nội bộ."""
    tiep = (request.values.get("tiep") or "").strip()
    return tiep if tiep.startswith("/") and not tiep.startswith("//") else None


def _form_rong():
    return {"ma": "", "ngay": "", "gio_bd": "", "gio_kt": "", "dinh_dang": "2D",
            "ngon_ngu": "Phụ đề", "phim": "", "rap": "", "phong": "", "quan_ly": ""}


def _form_tu_suat(sc):
    return {
        "ma": sc["MaSuatChieu"],
        "ngay": db.date_to_str(sc["NgayChieu"], "%Y-%m-%d"),
        "gio_bd": db.time_to_str(sc["GioBatDau"]),
        "gio_kt": db.time_to_str(sc["GioKetThuc"]),
        "dinh_dang": sc["DinhDang"],
        "ngon_ngu": sc["HinhThucNgonNgu"],
        "phim": sc["MaPhim"],
        "rap": sc["MaRap"],
        "phong": sc["MaPhong"],
        "quan_ly": sc["MaQuanLy"] or "",
    }


def _ma_goi_y():
    """Mã suất chiếu kế tiếp còn trống theo mẫu SC + số (VD đang có tới SC2441 -> SC2442)."""
    try:
        rows = db.query("SELECT MaSuatChieu FROM SUAT_CHIEU WHERE MaSuatChieu REGEXP '^SC[0-9]+$'")
    except db.DbError:
        return ""
    so = [int(r["MaSuatChieu"][2:]) for r in rows]
    return f"SC{(max(so) + 1 if so else 1):03d}"


def _hien_trang(form=None, che_do="them", loi=None, loi_truong=None, chon=None, status=200):
    """Vẽ lại màn hình. Khi có lỗi, giữ nguyên dữ liệu người dùng vừa nhập."""
    danh_sach, ds_loi = [], None
    try:
        danh_sach = db.query(SQL_DANH_SACH)
        chon_data = _du_lieu_chon()
    except db.DbError as e:
        ds_loi, chon_data = e.message, {"phim": [], "rap": [], "phong": [], "quan_ly": [],
                                        "dinh_dang": DINH_DANG, "ngon_ngu": NGON_NGU}
    hom_nay = datetime.date.today()
    thong_ke = {
        "tong": len(danh_sach),
        "sap_chieu": sum(1 for s in danh_sach if s["NgayChieu"] >= hom_nay),
        "ve_da_ban": sum(s["SoVe"] for s in danh_sach),
        "phim": len({s["MaPhim"] for s in danh_sach}),
    }
    if form is None:
        form = _form_rong()
        form["ma"] = _ma_goi_y()
    so_ve = 0
    if che_do == "sua" and form:
        so_ve = next((s["SoVe"] for s in danh_sach if s["MaSuatChieu"] == form["ma"]), 0)
    return render_template(
        "suat_chieu.html",
        danh_sach=danh_sach, ds_loi=ds_loi, chon=chon or (form or {}).get("ma"),
        form=form or _form_rong(), che_do=che_do, so_ve=so_ve, thong_ke=thong_ke, tiep=_tiep(),
        loi=loi, loi_truong=loi_truong or {}, **chon_data,
    ), status


def _doc_form(ma=None):
    """Đọc và kiểm tra dữ liệu form phía máy chủ. Trả về (form, tham_so, loi_truong).

    Khi sửa, mã suất chiếu lấy từ URL (khóa chính, không cho đổi)."""
    f = {k: (request.form.get(k) or "").strip() for k in _form_rong()}
    if ma is not None:
        f["ma"] = ma
    loi = {}

    if not MA_HOP_LE.match(f["ma"]):
        loi["ma"] = "Mã suất chiếu gồm 1–10 ký tự chữ, số hoặc dấu gạch dưới."
    try:
        ngay = datetime.date.fromisoformat(f["ngay"])
    except ValueError:
        ngay, loi["ngay"] = None, "Ngày chiếu không hợp lệ."
    gio = {}
    for k, ten in (("gio_bd", "Giờ bắt đầu"), ("gio_kt", "Giờ kết thúc")):
        try:
            gio[k] = datetime.time.fromisoformat(f[k])
        except ValueError:
            loi[k] = f"{ten} không hợp lệ."
    if "gio_bd" in gio and "gio_kt" in gio and gio["gio_bd"] == gio["gio_kt"]:
        loi["gio_kt"] = "Giờ kết thúc phải khác giờ bắt đầu."
    if f["dinh_dang"] not in DINH_DANG:
        loi["dinh_dang"] = "Định dạng phải là 2D, 3D hoặc IMAX."
    if f["ngon_ngu"] not in NGON_NGU:
        loi["ngon_ngu"] = "Hình thức ngôn ngữ phải là Phụ đề hoặc Lồng tiếng."
    for k, ten in (("phim", "phim"), ("rap", "rạp"), ("phong", "phòng chiếu")):
        if not f[k]:
            loi[k] = f"Vui lòng chọn {ten}."

    tham_so = None
    if not loi:
        tham_so = (f["ma"], ngay, gio["gio_bd"].strftime("%H:%M:%S"), gio["gio_kt"].strftime("%H:%M:%S"),
                   f["dinh_dang"], f["ngon_ngu"], f["phim"], f["rap"], f["phong"], f["quan_ly"] or None)
    return f, tham_so, loi


# ---------------------------------------------------------------------------
@bp.route("/")
def danh_sach():
    ma_sua = request.args.get("sua")
    if ma_sua:  # mở form sửa (3.2 cũng có thể dẫn tới đây: /suat-chieu/?sua=SC001)
        try:
            rows = db.query(SQL_DANH_SACH.replace("ORDER BY", "WHERE sc.MaSuatChieu = %s ORDER BY"), (ma_sua,))
        except db.DbError as e:
            rows = []
            flash(e.message, "error")
        if rows:
            return _hien_trang(form=_form_tu_suat(rows[0]), che_do="sua")
        flash(f"Không tìm thấy suất chiếu {ma_sua}.", "error")
    return _hien_trang(chon=request.args.get("chon"))


@bp.route("/them", methods=["POST"])
def them():
    f, tham_so, loi_truong = _doc_form()
    if loi_truong:
        return _hien_trang(f, "them", "Dữ liệu nhập chưa hợp lệ, xem các ô báo đỏ.", loi_truong, status=400)
    try:
        db.call_proc("sp_ThemSuatChieu", tham_so)
    except db.DbError as e:
        return _hien_trang(f, "them", f"Không thêm được: {e.message}", status=400)
    flash(f"Đã thêm suất chiếu {f['ma']}.", "success")
    return redirect(_tiep() or url_for(".danh_sach", chon=f["ma"]))


@bp.route("/sua/<ma>", methods=["POST"])
def sua(ma):
    f, tham_so, loi_truong = _doc_form(ma)
    if loi_truong:
        return _hien_trang(f, "sua", "Dữ liệu nhập chưa hợp lệ, xem các ô báo đỏ.", loi_truong, status=400)
    try:
        db.call_proc("sp_SuaSuatChieu", tham_so)
    except db.DbError as e:
        return _hien_trang(f, "sua", f"Không cập nhật được: {e.message}", status=400)
    flash(f"Đã cập nhật suất chiếu {ma}.", "success")
    return redirect(_tiep() or url_for(".danh_sach", chon=ma))


@bp.route("/xoa/<ma>", methods=["POST"])
def xoa(ma):
    try:
        db.call_proc("sp_XoaSuatChieu", (ma,))
    except db.DbError as e:
        flash(f"Không xóa được suất {ma}: {e.message}", "error")
        return redirect(url_for(".danh_sach", chon=ma))
    flash(f"Đã xóa suất chiếu {ma}.", "success")
    return redirect(url_for(".danh_sach"))
