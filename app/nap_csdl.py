"""Nạp lại toàn bộ CSDL myCinemaDB theo đúng thứ tự file .sql của nhóm.

Cách dùng (PowerShell, đứng trong thư mục app):
    py nap_csdl.py

Script sẽ XÓA CSDL myCinemaDB hiện có rồi tạo lại từ đầu, nên sẽ hỏi xác nhận trước.
Dùng tài khoản MySQL trong config.py / config_local.py.
Cần có chương trình mysql (MySQL Command Line Client); script tự tìm trong các thư mục
cài đặt thường gặp. Nếu không tìm được, ghi đường dẫn vào config_local.py:
    MYSQL_EXE = r"C:\\Program Files\\MySQL\\MySQL Server 8.0\\bin\\mysql.exe"
"""
import glob
import os
import shutil
import subprocess
import sys
import tempfile

import config

THU_TU = [
    "myCinemaDB.sql",            # 1.1 bảng + ràng buộc
    "trigger_tong_tien.sql",     # 2.2.2 trigger tổng tiền (Nhi)
    "rang_buoc_ngu_nghia.sql",   # 1.1 trigger cho các ràng buộc ngữ nghĩa BTL1
    "insert_data.sql",           # 1.2 dữ liệu mẫu
    "Trigger_2.2.1.sql",         # 2.2.1 trigger RB1 (Ánh)
    "procedures_suat_chieu.sql", # 2.1 thêm/sửa/xóa suất chiếu (Vũ)
    "demo_data_2.4.sql",         # dữ liệu minh họa 2.4
    "2.4_funtion.sql",           # 2.4 hàm (Tuấn)
    "demo_data_2_3.sql",         # dữ liệu minh họa 2.3
    "procedures_2_3.sql",        # 2.3 thủ tục truy vấn (Trí)
]
THU_MUC_SQL = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

# Giả lập giờ (xem config.py): chèn vào đầu mỗi file để NOW() của phiên nạp là FAKE_NOW,
# nhờ đó các câu minh họa cuối file 2.3 / 2.4 không báo "quá hạn".
TIEN_TO = (f"SET TIMESTAMP = UNIX_TIMESTAMP('{config.FAKE_NOW}');\n".encode()
           if config.FAKE_NOW else b"")


def tim_mysql():
    ung_vien = [getattr(config, "MYSQL_EXE", None), shutil.which("mysql")]
    for mau in (r"C:\Program Files\MySQL\MySQL Server*\bin\mysql.exe",
                r"C:\Program Files (x86)\MySQL\MySQL Server*\bin\mysql.exe",
                r"C:\xampp\mysql\bin\mysql.exe",
                "/usr/bin/mysql", "/usr/local/bin/mysql", "/opt/homebrew/bin/mysql"):
        ung_vien += sorted(glob.glob(mau), reverse=True)
    return next((p for p in ung_vien if p and os.path.isfile(p)), None)


def main():
    mysql = tim_mysql()
    if not mysql:
        sys.exit("Không tìm thấy chương trình mysql. Ghi đường dẫn mysql.exe vào config_local.py (MYSQL_EXE = r\"...\").")

    thieu = [f for f in THU_TU if not os.path.isfile(os.path.join(THU_MUC_SQL, f))]
    if thieu:
        sys.exit(f"Thiếu file trong {THU_MUC_SQL}: {', '.join(thieu)}")

    print(f"MySQL: {config.DB_USER}@{config.DB_HOST}:{config.DB_PORT}  ({mysql})")
    print(f"Sẽ XÓA và tạo lại CSDL '{config.DB_NAME}' từ {len(THU_TU)} file .sql.")
    print(f"Giờ giả lập cho MySQL: {config.FAKE_NOW}" if config.FAKE_NOW else "Dùng giờ thật (FAKE_NOW = None).")
    if "--yes" not in sys.argv and input("Gõ y rồi Enter để tiếp tục: ").strip().lower() != "y":
        sys.exit("Đã hủy.")

    # Mật khẩu ghi vào file tạm (không hiện trên dòng lệnh), xóa ngay khi xong
    mat_khau = str(config.DB_PASSWORD).replace("\\", "\\\\").replace('"', '\\"')
    fd, tep_cau_hinh = tempfile.mkstemp(suffix=".cnf")
    with os.fdopen(fd, "w", encoding="utf-8") as f:
        f.write(f'[client]\nuser="{config.DB_USER}"\npassword="{mat_khau}"\n'
                f"host={config.DB_HOST}\nport={config.DB_PORT}\ndefault-character-set=utf8mb4\n")
    lenh = [mysql, f"--defaults-extra-file={tep_cau_hinh}"]

    def chay(ten, du_lieu):
        kq = subprocess.run(lenh, input=TIEN_TO + du_lieu, capture_output=True)
        loi = kq.stderr.decode("utf-8", "replace").strip()
        if kq.returncode != 0:
            print(f"  LỖI  {ten}\n{loi}")
            return False
        print(f"  OK   {ten}")
        return True

    try:
        ok = chay("Xóa CSDL cũ", f"DROP DATABASE IF EXISTS `{config.DB_NAME}`;".encode())
        for ten in THU_TU:
            if not ok:
                break
            with open(os.path.join(THU_MUC_SQL, ten), "rb") as f:
                ok = chay(ten, f.read())
    finally:
        os.remove(tep_cau_hinh)

    if not ok:
        sys.exit("Dừng lại vì có lỗi ở trên.")

    import db  # kiểm tra nhanh sau khi nạp
    dem = db.query(
        "SELECT (SELECT COUNT(*) FROM SUAT_CHIEU) AS SuatChieu, (SELECT COUNT(*) FROM VE) AS Ve, "
        "(SELECT COUNT(*) FROM HOA_DON) AS HoaDon, "
        "(SELECT COUNT(*) FROM information_schema.TRIGGERS WHERE TRIGGER_SCHEMA = DATABASE()) AS TriggerSo, "
        "(SELECT COUNT(*) FROM information_schema.ROUTINES WHERE ROUTINE_SCHEMA = DATABASE()) AS ThuTucHam")[0]
    print("\nXong: " + ", ".join(f"{k} = {v}" for k, v in dem.items()))


if __name__ == "__main__":
    main()
