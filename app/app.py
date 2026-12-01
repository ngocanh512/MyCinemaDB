"""Ứng dụng web minh họa BTL2 - myCinemaDB (Flask).

Chạy:  python app.py   rồi mở  http://127.0.0.1:5000

Mỗi phần giao diện là một blueprint trong thư mục routes/:
  - 3.1 (Trí): routes/suat_chieu.py   -> /suat-chieu   thêm/sửa/xóa suất chiếu (gọi thủ tục 2.1)
  - 3.2 (Vũ):  thêm routes/<ten>.py rồi đăng ký ở bên dưới
  - 3.3 (Tuấn): thêm routes/<ten>.py rồi đăng ký ở bên dưới
"""
from flask import Flask, redirect, url_for

import config
import db
from routes.suat_chieu import bp as suat_chieu_bp

app = Flask(__name__)
app.secret_key = config.SECRET_KEY

app.register_blueprint(suat_chieu_bp)
# 3.2, 3.3: đăng ký blueprint của mình ở đây, ví dụ:
# from routes.tra_cuu import bp as tra_cuu_bp
# app.register_blueprint(tra_cuu_bp)

# Hàm định dạng dùng được trong mọi template
app.jinja_env.filters["gio"] = db.time_to_str
app.jinja_env.filters["ngay"] = db.date_to_str


@app.route("/")
def trang_chu():
    return redirect(url_for("suat_chieu.danh_sach"))


if __name__ == "__main__":
    app.run(debug=True)
