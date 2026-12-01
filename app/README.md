# Ứng dụng web myCinemaDB (Phần 3)

Ứng dụng Flask kết nối thẳng vào MySQL `myCinemaDB`.

| Phần | Người làm | Trang | Gọi tới |
|---|---|---|---|
| 3.1 | Trí | `/suat-chieu/` — thêm / sửa / xóa suất chiếu | `sp_ThemSuatChieu`, `sp_SuaSuatChieu`, `sp_XoaSuatChieu` (câu 2.1) |
| 3.2 | Vũ | (thêm vào `routes/`) | |
| 3.3 | Tuấn | (thêm vào `routes/`) | |

## Chạy trên Windows

1. Nạp CSDL theo đúng thứ tự trong README của repo (ít nhất `myCinemaDB.sql`, `trigger_tong_tien.sql`, `insert_data.sql`, `procedures_suat_chieu.sql`).
2. Mở PowerShell tại thư mục `app`:

   ```powershell
   py -m pip install -r requirements.txt
   copy config_local.example.py config_local.py
   notepad config_local.py      # điền DB_PASSWORD = "mật khẩu MySQL của bạn"
   py app.py
   ```

3. Mở trình duyệt: <http://127.0.0.1:5000>

`config_local.py` nằm trong `.gitignore`, nên mật khẩu của mỗi người không bị đẩy lên GitHub.

## Cấu trúc

```
app/
├── app.py              # tạo Flask app, đăng ký các blueprint
├── config.py           # cấu hình kết nối (đọc thêm config_local.py)
├── db.py               # kết nối MySQL, gọi thủ tục/hàm, dịch lỗi sang tiếng Việt
├── routes/
│   └── suat_chieu.py   # 3.1
├── templates/
│   ├── base.html       # khung chung: thanh menu, thông báo
│   └── suat_chieu.html # 3.1
└── static/
    ├── style.css       # giao diện dùng chung
    ├── suat_chieu.js   # 3.1: kiểm tra dữ liệu phía trình duyệt
    └── fonts/          # phông Oswald + Be Vietnam Pro (OFL), chạy được khi không có mạng
```

## Thêm trang của 3.2 / 3.3

1. Tạo `routes/<ten>.py` với `bp = Blueprint("<ten>", __name__, url_prefix="/<duong-dan>")`.
2. Đăng ký trong `app.py` (đã có dòng mẫu).
3. Tạo `templates/<ten>.html` bắt đầu bằng `{% extends "base.html" %}` và thêm một mục menu trong `base.html`.
4. Gọi CSDL bằng `db.query(sql, params)`, `db.call_proc(ten, args)` hoặc `db.call_func(ten, args)`. Lỗi `SIGNAL` từ thủ tục được trả về dưới dạng `db.DbError` với câu báo lỗi gốc trong `e.message`.

Muốn mở form sửa của 3.1 từ trang khác: dẫn tới `/suat-chieu/?sua=<MaSuatChieu>`.

## Kiểm tra dữ liệu ở 3.1

- **Trình duyệt** (`suat_chieu.js`): mã 1–10 ký tự, đủ trường bắt buộc, giờ kết thúc khác giờ bắt đầu, khung giờ đủ thời lượng phim (tính cả suất qua nửa đêm), không chiếu trước ngày khởi chiếu, không đặt suất ở quá khứ; tự gợi ý giờ kết thúc theo thời lượng phim.
- **Máy chủ** (`routes/suat_chieu.py`): kiểm tra lại kiểu dữ liệu và giá trị hợp lệ trước khi gọi thủ tục.
- **CSDL** (thủ tục 2.1): kiểm tra toàn bộ ràng buộc (trùng mã, phòng thuộc rạp, cách nhau 15 phút, suất đã có vé chỉ đổi quản lý, không xóa suất đã bán vé…). Câu báo lỗi của thủ tục được hiện nguyên văn lên màn hình.
