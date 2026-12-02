# Cấu hình kết nối MySQL.
# KHÔNG ghi mật khẩu vào file này (file này được đưa lên git).
# Mỗi người tạo file config_local.py cạnh file này (đã có trong .gitignore), ví dụ:
#     DB_PASSWORD = "mat_khau_mysql_cua_ban"
# hoặc đặt biến môi trường cùng tên (DB_HOST, DB_PORT, DB_USER, DB_PASSWORD, DB_NAME).
import os

DB_HOST = os.getenv("DB_HOST", "localhost")
DB_PORT = int(os.getenv("DB_PORT", "3306"))
DB_USER = os.getenv("DB_USER", "root")
DB_PASSWORD = os.getenv("DB_PASSWORD", "")      # mật khẩu MySQL của bạn
DB_NAME = os.getenv("DB_NAME", "myCinemaDB")

# Giả lập giờ cho MySQL (đề xuất của Tuấn).
# Dữ liệu minh họa 2.3 / 2.4 có ngày cố định (02–10/12/2026); các thủ tục, hàm dùng NOW()
# nên khi ngày thật đã qua giờ chiếu thì báo "Suất chiếu đã quá hạn để đặt vé".
# Ứng dụng và nap_csdl.py chạy  SET TIMESTAMP = <FAKE_NOW>  cho riêng phiên kết nối MySQL của mình
# (không đổi giờ Windows, không ảnh hưởng kết nối khác). Muốn dùng giờ thật: FAKE_NOW = None
# trong config_local.py, hoặc đặt biến môi trường FAKE_NOW="" .
FAKE_NOW = os.getenv("FAKE_NOW", "2026-12-02 07:00:00") or None

# Khóa bí mật cho Flask (dùng để hiện thông báo sau khi thêm/sửa/xóa)
SECRET_KEY = os.getenv("SECRET_KEY", "btl2-mycinemadb")

# Ghi đè bằng cấu hình riêng trên máy (nếu có)
try:
    from config_local import *  # noqa: F401,F403
except ImportError:
    pass
