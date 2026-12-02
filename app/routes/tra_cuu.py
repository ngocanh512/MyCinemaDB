"""3.2 - Danh sách / tra cứu suất chiếu (Vũ).

Danh sách lấy từ thủ tục câu 2.3: sp_TimKiemSuatChieu (8 tham số, NULL = không lọc).
Từ danh sách có thể:
  - tạo mới / sửa một suất: mở lại form của 3.1 (gọi sp_ThemSuatChieu / sp_SuaSuatChieu),
    lưu xong quay về đúng kết quả tìm kiếm đang xem;
  - xóa một suất: gọi sp_XoaSuatChieu (câu 2.1).
Sắp xếp theo cột làm ở trình duyệt (static/tra_cuu.js).
"""
import datetime

from flask import Blueprint, flash, redirect, render_template, request, url_for

import db

bp = Blueprint("tra_cuu", __name__, url_prefix="/tra-cuu")

DINH_DANG = ["2D", "3D", "IMAX"]
TRUONG = ["tu_khoa", "rap", "the_loai", "tu_ngay", "den_ngay", "dinh_dang", "tuoi", "con_ghe"]


def _du_lieu_chon():
    return {
        "rap": db.query("SELECT MaRap, TenRap FROM RAP_PHIM ORDER BY MaRap"),
        "the_loai": db.query("SELECT MaTheLoai, TenTheLoai FROM THE_LOAI ORDER BY TenTheLoai"),
        "dinh_dang": DINH_DANG,
    }


def _doc_bo_loc(args):
    """Đọc bộ lọc từ URL. Trả về (bo_loc để vẽ lại form, tham_so cho thủ tục, lỗi theo ô)."""
    f = {k: (args.get(k) or "").strip() for k in TRUONG}
    loi = {}

    if len(f["tu_khoa"]) > 100:
        loi["tu_khoa"] = "Từ khóa tối đa 100 ký tự."

    ngay = {}
    for k, ten in (("tu_ngay", "Từ ngày"), ("den_ngay", "Đến ngày")):
        if f[k]:
            try:
                ngay[k] = datetime.date.fromisoformat(f[k])
            except ValueError:
                loi[k] = f"{ten} không hợp lệ."
    if "tu_ngay" in ngay and "den_ngay" in ngay and ngay["tu_ngay"] > ngay["den_ngay"]:
        loi["den_ngay"] = "Đến ngày phải bằng hoặc sau Từ ngày."

    tuoi = None
    if f["tuoi"]:
        try:
            tuoi_nhap = int(f["tuoi"]) if f["tuoi"].isdigit() else -1
        except ValueError:
            tuoi_nhap = -1
        if 0 <= tuoi_nhap <= 120:
            tuoi = tuoi_nhap
        else:
            loi["tuoi"] = "Tuổi phải là số nguyên từ 0 đến 120."

    if f["dinh_dang"] and f["dinh_dang"] not in DINH_DANG:
        loi["dinh_dang"] = "Định dạng phải là 2D, 3D hoặc IMAX."

    tham_so = (f["tu_khoa"] or None, f["rap"] or None, f["the_loai"] or None,
               ngay.get("tu_ngay"), ngay.get("den_ngay"), f["dinh_dang"] or None,
               tuoi, f["con_ghe"] == "1")
    return f, tham_so, loi


@bp.route("/")
def danh_sach():
    bo_loc, tham_so, loi_truong = _doc_bo_loc(request.args)
    ket_qua, loi = [], None
    try:
        chon = _du_lieu_chon()
    except db.DbError as e:
        chon, loi = {"rap": [], "the_loai": [], "dinh_dang": DINH_DANG}, e.message

    if loi_truong:
        loi = "Bộ lọc chưa hợp lệ, xem các ô báo đỏ."
    elif not loi:
        try:
            bang = db.call_proc("sp_TimKiemSuatChieu", tham_so)
            ket_qua = bang[0] if bang else []
        except db.DbError as e:
            loi = e.message

    # số vé đã bán của các suất trong kết quả -> biết suất nào xóa được
    so_ve = {}
    if ket_qua:
        ma = [r["MaSuatChieu"] for r in ket_qua]
        try:
            rows = db.query(
                "SELECT MaSuatChieu, COUNT(*) AS n FROM VE WHERE MaSuatChieu IN (%s) GROUP BY MaSuatChieu"
                % ", ".join(["%s"] * len(ma)), ma)
            so_ve = {r["MaSuatChieu"]: r["n"] for r in rows}
        except db.DbError:
            pass

    dang_loc = any(bo_loc[k] for k in TRUONG)
    return render_template(
        "tra_cuu.html", bo_loc=bo_loc, ket_qua=ket_qua, so_ve=so_ve, loi=loi,
        loi_truong=loi_truong, dang_loc=dang_loc, trang_nay=request.full_path.rstrip("?"),
        **chon,
    ), (400 if loi_truong else 200)


@bp.route("/xoa/<ma>", methods=["POST"])
def xoa(ma):
    tiep = request.form.get("tiep") or ""
    if not tiep.startswith("/") or tiep.startswith("//"):
        tiep = url_for(".danh_sach")
    try:
        db.call_proc("sp_XoaSuatChieu", (ma,))
        flash(f"Đã xóa suất chiếu {ma}.", "success")
    except db.DbError as e:
        flash(f"Không xóa được suất {ma}: {e.message}", "error")
    return redirect(tiep)
