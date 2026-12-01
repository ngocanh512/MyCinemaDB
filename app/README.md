# Ứng dụng web myCinemaDB (Phần 3)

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

## Hướng dẫn test (cho cả nhóm)

Trước khi test nên chạy `py nap_csdl.py` để có đúng bộ dữ liệu mẫu (44 suất chiếu, 55 vé). Ô ngày nhập theo kiểu **ngày/tháng/năm**: gõ `08122026` là thành `08/12/2026` (hoặc bấm biểu tượng lịch).

### 3.1 Quản lý suất chiếu — `/suat-chieu/`

| # | Thao tác | Kết quả đúng |
|---|---|---|
| 1 | Thêm `SC9901`, phim *Chị chị em em 3*, rạp R04, phòng P04, ngày `20/12/2026`, bắt đầu 09:00 | Giờ kết thúc tự điền 11:00; báo "Đã thêm suất chiếu SC9901" |
| 2 | Thêm lại đúng `SC9901` | "Mã suất chiếu đã tồn tại." |
| 3 | Thêm `SC9902` cùng phòng, ngày đó, 11:10–13:10 | "Các suất cùng phòng phải cách nhau ít nhất 15 phút." |
| 4 | Đổi giờ kết thúc còn 10:00 rồi bấm Thêm | Ô giờ kết thúc báo đỏ "Khung giờ chỉ 60 phút…" (chưa gửi lên máy chủ) |
| 5 | Ngày `01/01/2025` | Báo đỏ "Thời điểm bắt đầu đã ở trong quá khứ." |
| 6 | Bấm **Sửa** ở SC2301 (đã bán vé) | Các ô bị khóa, chỉ đổi được quản trị viên; đổi rồi Lưu → thành công |
| 7 | **Xóa** SC2301 | Hộp thoại cảnh báo đã bán vé; bấm Xóa → "Không thể xóa suất chiếu đã phát hành vé." |
| 8 | **Xóa** SC9901 | "Đã xóa suất chiếu SC9901." |

### 3.2 Tra cứu — `/tra-cuu/`

| # | Bộ lọc | Kết quả đúng |
|---|---|---|
| 1 | Từ `08/12/2026` đến `10/12/2026` | 7 suất; SC2302, SC2303 "Hết vé" |
| 2 | Thêm tên phim `bo sua` | SC2302, SC2307 |
| 3 | Bỏ tên phim, tuổi `15` | SC2302, SC2305, SC2307 |
| 4 | Bỏ tuổi, thể loại *Tình cảm*, tick "Chỉ suất còn ghế trống" | SC2301, SC2304, SC2307 |
| 5 | Bỏ thể loại và ô tick, rạp *Beta Cinemas Ung Văn Khiêm*, định dạng 2D | SC2301, SC2305 |
| 6 | Từ `10/12/2026` đến `08/12/2026` | Ô Đến ngày báo đỏ, không tìm |
| 7 | Tuổi `130` | Ô Tuổi báo đỏ |
| 8 | Bấm tiêu đề cột "Ghế trống" hai lần | Sắp tăng rồi giảm |
| 9 | Bấm **Sửa** một dòng → đổi quản trị viên → Lưu | Quay về đúng danh sách đang lọc, có thông báo đã cập nhật |
| 10 | Bấm **+ Thêm suất chiếu** → thêm suất mới → Lưu | Quay về danh sách tra cứu |
| 11 | **Xóa** SC2302 | "Không thể xóa suất chiếu đã phát hành vé." |

### 3.3 Thống kê — `/thong-ke/`

| # | Thẻ / thông tin nhập | Kết quả đúng |
|---|---|---|
| 1 | Hiệu quả phim, `08/12/2026` – `10/12/2026` | 5 phim; Chị chị em em 3 300.000đ, Bò sữa bay 265.000đ, Trại buôn người 220.000đ (Nên tăng suất chiếu), Khi Thần Chết Đổ Chuông 170.000đ (Cân nhắc giảm), Shaun The Sheep 150.000đ |
| 2 | Như trên + doanh thu tối thiểu `200000` | 3 phim đầu |
| 3 | Như mục 1 + lấp đầy tối thiểu `60` | Chị chị em em 3, Trại buôn người, Shaun The Sheep |
| 4 | Như mục 1 + rạp *Beta Cinemas Trần Quang Khải* | Bò sữa bay 265.000đ, Chị chị em em 3 150.000đ |
| 5 | Lấp đầy tối thiểu `150` | Ô báo đỏ "phải từ 0 đến 100" |
| 6 | Công suất phòng: R01, P02, ngày `02/12` → `06/12/2026` | 69,27% · 66,67% · 66,67% · 65,50% · 64,71% |
| 7 | Tìm dãy ghế: SC2401, 4 ghế Thường | Bắt đầu từ **F03**, sơ đồ tô đỏ F03–F06 |
| 8 | SC2419, 3 ghế Thường / SC2402, 3 ghế VIP / SC2433, 4 ghế VIP / SC2434, 1 ghế Đôi | F04 / "Không còn dãy…" / F07 / F12 |
| 9 | Suất SC001 (đã chiếu) | "Suất chiếu đã quá hạn để đặt vé" |
| 10 | Số ghế `11` | Ô báo đỏ "từ 1 đến 10" |

Kết quả 3.2 khớp các test TC1.x và 3.3 khớp TC2.x trong báo cáo câu 2.3; công suất phòng và dãy ghế khớp phần demo trong `2.4_funtion.sql`.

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
│   ├── base.html       # khung chung: thanh menu, thông báo
│   ├── suat_chieu.html # 3.1
│   ├── tra_cuu.html    # 3.2
│   └── thong_ke.html   # 3.3
└── static/
    ├── style.css       # giao diện dùng chung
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
