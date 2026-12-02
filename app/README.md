# Ứng dụng web Happy Cinema (Phần 3)

Ứng dụng Flask kết nối thẳng vào MySQL `myCinemaDB`.

| Phần | Người làm | Trang | Gọi tới |
|---|---|---|---|
| 3.1 | Trí | `/suat-chieu/` — thêm / sửa / xóa suất chiếu | `sp_ThemSuatChieu`, `sp_SuaSuatChieu`, `sp_XoaSuatChieu` (2.1) |
| 3.2 | Vũ | `/tra-cuu/` — danh sách, tìm kiếm, sắp xếp, sửa / xóa từ danh sách | `sp_TimKiemSuatChieu` (2.3), `sp_XoaSuatChieu` (2.1); nút Sửa / Thêm mở form 3.1 |
| 3.3 | Tuấn | `/thong-ke/` — 3 thẻ: hiệu quả phim, công suất phòng, tìm dãy ghế trống | `sp_ThongKeHieuQuaPhim` (2.3), `fn_TyLeSuDungPhong`, `fn_TimDayGheTrong` (2.4) |

## Chạy trên Windows

Làm trong thư mục `app` của bản clone git (thư mục cha phải có các file `.sql` của nhóm).

Lần đầu:
```powershell
py -m pip install -r requirements.txt
copy config_local.example.py config_local.py
notepad config_local.py      # điền DB_PASSWORD = "mật khẩu MySQL của bạn"
```

Nạp (hoặc nạp lại) CSDL — xóa `myCinemaDB` rồi chạy 9 file `.sql` theo đúng thứ tự:
```powershell
py nap_csdl.py
```
Nếu script báo không tìm thấy `mysql`, thêm vào `config_local.py`:
`MYSQL_EXE = r"C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe"` (sửa đúng phiên bản máy bạn).

Chạy ứng dụng:
```powershell
py app.py
```
rồi mở <http://127.0.0.1:5000>. Giữ cửa sổ PowerShell khi dùng, bấm Ctrl + C để tắt.

`config_local.py` nằm trong `.gitignore`, nên mật khẩu của mỗi người không bị đẩy lên GitHub.

Ứng dụng và `nap_csdl.py` giả lập giờ MySQL là 02/12/2026 07:00 (`FAKE_NOW` trong `config.py`) để dữ liệu minh họa luôn còn hạn; xem mục *Giả lập giờ khi demo* trong [README gốc](../README.md#giả-lập-giờ-khi-demo).

## Hướng dẫn test

Xem mục **Kiểm thử ứng dụng** trong [README ở thư mục gốc](../README.md#kiểm-thử-ứng-dụng).

## Cấu trúc

```
app/
├── app.py              # tạo Flask app, đăng ký các blueprint
├── config.py           # cấu hình kết nối (đọc thêm config_local.py)
├── db.py               # kết nối MySQL, gọi thủ tục/hàm, dịch lỗi sang tiếng Việt
├── nap_csdl.py         # nạp lại toàn bộ CSDL theo thứ tự
├── routes/
│   ├── suat_chieu.py   # 3.1
│   ├── tra_cuu.py      # 3.2
│   └── thong_ke.py     # 3.3
├── templates/
│   ├── base.html       # khung chung: thanh menu, thông báo, chân trang
│   ├── loi.html        # trang báo lỗi 404 / 500
│   ├── suat_chieu.html # 3.1
│   ├── tra_cuu.html    # 3.2
│   └── thong_ke.html   # 3.3
└── static/
    ├── style.css       # giao diện dùng chung (tự co theo màn hình điện thoại / máy tính bảng)
    ├── chung.js        # dùng chung: ô ngày dd/mm/yyyy, ô giờ 24h, nút đóng thông báo, chống bấm gửi 2 lần
    ├── suat_chieu.js   # 3.1: kiểm tra dữ liệu, gợi ý giờ kết thúc
    ├── tra_cuu.js      # 3.2: kiểm tra bộ lọc, sắp xếp theo cột, hộp thoại xóa
    ├── thong_ke.js     # 3.3: lọc phòng theo rạp, kiểm tra dữ liệu
    └── fonts/          # phông Oswald + Be Vietnam Pro (OFL), chạy được khi không có mạng
```

## Thêm một trang mới

1. Tạo `routes/<ten>.py` với `bp = Blueprint("<ten>", __name__, url_prefix="/<duong-dan>")`.
2. Đăng ký trong `app.py`.
3. Tạo `templates/<ten>.html` bắt đầu bằng `{% extends "base.html" %}` và thêm một mục menu trong `base.html`.
4. Gọi CSDL bằng `db.query(sql, params)`, `db.call_proc(ten, args)` hoặc `db.call_func(ten, args)`. Lỗi `SIGNAL` từ thủ tục được trả về dưới dạng `db.DbError` với câu báo lỗi gốc trong `e.message`.

Mở form của 3.1 từ trang khác: `/suat-chieu/?sua=<MaSuatChieu>&tiep=<đường dẫn quay về>` (bỏ `sua` để thêm mới). Lưu xong sẽ quay về trang `tiep`.

## Kiểm tra dữ liệu (ví dụ ở 3.1; 3.2 và 3.3 làm tương tự)

- **Trình duyệt** (`suat_chieu.js`): mã 1–10 ký tự, đủ trường bắt buộc, giờ kết thúc khác giờ bắt đầu, khung giờ đủ thời lượng phim (tính cả suất qua nửa đêm), không chiếu trước ngày khởi chiếu, không đặt suất ở quá khứ; tự gợi ý giờ kết thúc theo thời lượng phim.
- **Máy chủ** (`routes/suat_chieu.py`): kiểm tra lại kiểu dữ liệu và giá trị hợp lệ trước khi gọi thủ tục.
- **CSDL** (thủ tục 2.1): kiểm tra toàn bộ ràng buộc (trùng mã, phòng thuộc rạp, cách nhau 15 phút, suất đã có vé chỉ đổi quản lý, không xóa suất đã bán vé…). Câu báo lỗi của thủ tục được hiện nguyên văn lên màn hình.
