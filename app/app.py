"""Ứng dụng web minh họa BTL2 - myCinemaDB (Flask).

Chạy:  python app.py   rồi mở  http://127.0.0.1:5000

Mỗi phần giao diện là một blueprint trong thư mục routes/:
  - 3.1 (Trí): routes/suat_chieu.py   -> /suat-chieu   thêm/sửa/xóa suất chiếu (gọi thủ tục 2.1)
  - 3.2 (Vũ):   routes/tra_cuu.py     -> /tra-cuu     danh sách từ sp_TimKiemSuatChieu, sửa/xóa từ danh sách
  - 3.3 (Tuấn): routes/thong_ke.py    -> /thong-ke    sp_ThongKeHieuQuaPhim, fn_TyLeSuDungPhong, fn_TimDayGheTrong
"""
from flask import Flask, redirect, render_template, url_for

import config
import db
from routes.suat_chieu import bp as suat_chieu_bp
from routes.thong_ke import bp as thong_ke_bp
from routes.tra_cuu import bp as tra_cuu_bp

app = Flask(__name__)
app.secret_key = config.SECRET_KEY

app.register_blueprint(suat_chieu_bp)   # 3.1
app.register_blueprint(tra_cuu_bp)      # 3.2
app.register_blueprint(thong_ke_bp)     # 3.3

# Hàm định dạng dùng được trong mọi template
app.jinja_env.filters["gio"] = db.time_to_str
app.jinja_env.filters["ngay"] = db.date_to_str


@app.context_processor
def gio_gia_lap():
    """Cho base.html biết đang giả lập giờ để hiện nhãn trên thanh menu."""
    if not config.FAKE_NOW:
        return {"gio_gia_lap": None}
    ngay, _, gio = config.FAKE_NOW.partition(" ")
    return {"gio_gia_lap": f"{'/'.join(reversed(ngay.split('-')))} {gio[:5]}"}


@app.errorhandler(404)
def khong_tim_thay(_):
    return render_template("loi.html", ma=404, tieu_de="Không tìm thấy trang",
                           mo_ta="Đường dẫn này không tồn tại. Chọn một trang trên thanh menu."), 404


@app.errorhandler(500)
def loi_may_chu(_):
    return render_template("loi.html", ma=500, tieu_de="Có lỗi xảy ra",
                           mo_ta="Máy chủ gặp lỗi khi xử lý yêu cầu. Thử lại, hoặc xem thông báo trong cửa sổ đang chạy py app.py."), 500


@app.route("/")
def trang_chu():
    return redirect(url_for("suat_chieu.danh_sach"))


if __name__ == "__main__":
    app.run(debug=True)
