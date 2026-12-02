"""Kết nối MySQL và gọi thủ tục cho cả ứng dụng (dùng chung cho 3.1, 3.2, 3.3)."""
import datetime

import mysql.connector
from mysql.connector import errorcode

import config


class DbError(Exception):
    """Lỗi từ CSDL, đã đổi sang câu thông báo tiếng Việt để hiện cho người dùng."""

    def __init__(self, message, errno=None):
        super().__init__(message)
        self.message = message
        self.errno = errno


def get_connection():
    try:
        conn = mysql.connector.connect(
            host=config.DB_HOST,
            port=config.DB_PORT,
            user=config.DB_USER,
            password=config.DB_PASSWORD,
            database=config.DB_NAME,
            charset="utf8mb4",
            collation="utf8mb4_0900_ai_ci",
            autocommit=True,  # các thủ tục tự mở/đóng giao dịch
        )
    except mysql.connector.Error as e:
        raise DbError(_thong_bao_ket_noi(e), e.errno) from e
    if config.FAKE_NOW:  # giả lập giờ cho riêng phiên này: NOW(), CURRENT_DATE()... trả về FAKE_NOW
        cur = conn.cursor()
        cur.execute("SET TIMESTAMP = UNIX_TIMESTAMP(%s)", (config.FAKE_NOW,))
        cur.close()
    return conn


def query(sql, params=None):
    """Chạy câu SELECT, trả về danh sách dict."""
    conn = get_connection()
    try:
        cur = conn.cursor(dictionary=True)
        cur.execute(sql, params or ())
        return cur.fetchall()
    except mysql.connector.Error as e:
        raise DbError(_thong_bao_loi(e), e.errno) from e
    finally:
        conn.close()


def call_proc(name, args=()):
    """Gọi thủ tục. Trả về danh sách các bảng kết quả (mỗi bảng là list dict).

    Lỗi SIGNAL trong thủ tục (mã 1644) được trả nguyên văn câu thông báo của thủ tục.
    """
    conn = get_connection()
    try:
        cur = conn.cursor(dictionary=True)
        cur.callproc(name, args)
        ket_qua = [r.fetchall() for r in cur.stored_results()]
        return ket_qua
    except mysql.connector.Error as e:
        raise DbError(_thong_bao_loi(e), e.errno) from e
    finally:
        conn.close()


def query_cung_phien(cac_cau):
    """Chạy nhiều câu SELECT trên CÙNG một kết nối, trả về list kết quả (mỗi phần tử là list dict).

    Dùng khi hàm gán biến phiên (@bien) và cần đọc lại các biến đó ở câu sau.
    cac_cau: list các cặp (sql, params).
    """
    conn = get_connection()
    try:
        cur = conn.cursor(dictionary=True)
        ket_qua = []
        for sql, params in cac_cau:
            cur.execute(sql, params or ())
            ket_qua.append(cur.fetchall())
        return ket_qua
    except mysql.connector.Error as e:
        raise DbError(_thong_bao_loi(e), e.errno) from e
    finally:
        conn.close()


def call_func(name, args=()):
    """Gọi hàm (FUNCTION) và trả về giá trị."""
    placeholders = ", ".join(["%s"] * len(args))
    rows = query(f"SELECT {name}({placeholders}) AS ketqua", args)
    return rows[0]["ketqua"] if rows else None


# ---------------------------------------------------------------------------
# Đổi mã lỗi MySQL sang thông báo dễ hiểu
# ---------------------------------------------------------------------------
def _thong_bao_ket_noi(e):
    if e.errno == errorcode.ER_ACCESS_DENIED_ERROR:
        return "Không đăng nhập được MySQL: sai tên đăng nhập hoặc mật khẩu (xem app/config.py)."
    if e.errno == errorcode.ER_BAD_DB_ERROR:
        return f"Không tìm thấy CSDL '{config.DB_NAME}'. Hãy chạy các file .sql tạo CSDL trước."
    return f"Không kết nối được MySQL tại {config.DB_HOST}:{config.DB_PORT}. Kiểm tra MySQL đã chạy chưa."


def _thong_bao_loi(e):
    if e.errno == 1644:  # SIGNAL SQLSTATE '45000' trong thủ tục/trigger
        return e.msg
    if e.errno == errorcode.ER_DUP_ENTRY:
        return "Dữ liệu bị trùng khóa: mã này đã tồn tại."
    if e.errno in (errorcode.ER_ROW_IS_REFERENCED, errorcode.ER_ROW_IS_REFERENCED_2):
        return "Không thể xóa hoặc sửa vì dữ liệu đang được bảng khác tham chiếu."
    if e.errno in (errorcode.ER_NO_REFERENCED_ROW, errorcode.ER_NO_REFERENCED_ROW_2):
        return "Giá trị tham chiếu không tồn tại (mã phim, rạp, phòng hoặc quản lý không có trong CSDL)."
    if e.errno == 3819:  # vi phạm CHECK
        return f"Dữ liệu vi phạm ràng buộc kiểm tra của bảng: {e.msg}"
    if e.errno == errorcode.ER_DATA_TOO_LONG:
        return "Dữ liệu nhập quá dài so với độ dài cho phép."
    if e.errno in (errorcode.ER_TRUNCATED_WRONG_VALUE, errorcode.ER_TRUNCATED_WRONG_VALUE_FOR_FIELD):
        return "Giá trị ngày hoặc giờ không hợp lệ."
    if e.errno == errorcode.ER_SP_DOES_NOT_EXIST:
        return "Chưa có thủ tục/hàm cần gọi trong CSDL. Hãy chạy các file .sql của nhóm trước."
    return f"Lỗi CSDL ({e.errno}): {e.msg}"


# ---------------------------------------------------------------------------
# Tiện ích định dạng dùng trong template
# ---------------------------------------------------------------------------
def time_to_str(value):
    """MySQL trả TIME dưới dạng timedelta; đổi về 'HH:MM'."""
    if value is None:
        return ""
    if isinstance(value, datetime.timedelta):
        total = int(value.total_seconds())
        return f"{total // 3600 % 24:02d}:{total % 3600 // 60:02d}"
    if isinstance(value, datetime.time):
        return value.strftime("%H:%M")
    return str(value)[:5]


def date_to_str(value, fmt="%d/%m/%Y"):
    if value is None:
        return ""
    if isinstance(value, (datetime.date, datetime.datetime)):
        return value.strftime(fmt)
    return str(value)
