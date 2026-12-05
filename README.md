# Happy Cinema — myCinemaDB

Bài tập lớn 2 môn **Hệ cơ sở dữ liệu**: CSDL quản lý chuỗi rạp chiếu phim trên **MySQL 8**, kèm ứng dụng web **Flask** kết nối trực tiếp CSDL để thêm / sửa / xóa, tra cứu và thống kê suất chiếu.

- [Phân công](#phân-công)
- [Cấu trúc thư mục](#cấu-trúc-thư-mục)
- [Cài đặt và chạy](#cài-đặt-và-chạy)
- [Giả lập giờ khi demo](#giả-lập-giờ-khi-demo)
- [Kiểm thử phần SQL](#kiểm-thử-phần-sql)
- [Kiểm thử ứng dụng](#kiểm-thử-ứng-dụng)
- [Quy trình làm việc với Git](#quy-trình-làm-việc-với-git)
- [Lỗi thường gặp](#lỗi-thường-gặp)
- [Tài liệu thêm](#tài-liệu-thêm)

---

## Phân công

| Phần | Nội dung | Người làm | File |
|---|---|---|---|
| 1.1 | Tạo bảng, khóa, ràng buộc (CHECK + trigger cho ràng buộc ngữ nghĩa BTL1) | Ánh, Nhi | `myCinemaDB.sql`, `rang_buoc_ngu_nghia.sql`, `test_rang_buoc_ngu_nghia.sql` |
| 1.2 | Dữ liệu mẫu (≥ 5 dòng mỗi bảng) | Ánh, Nhi | `insert_data.sql` |
| 2.1 | Thủ tục thêm / sửa / xóa `SUAT_CHIEU` | Vũ | `procedures_suat_chieu.sql` |
| 2.2.1 | Trigger: suất cùng phòng cách nhau ≥ 15 phút | Ánh | `Trigger_2.2.1.sql`, `Test_trigger_2.2.1.sql` |
| 2.2.2 | Trigger tính `TongTien`, `TienGiam`, khuyến mãi của hóa đơn | Nhi | `trigger_tong_tien.sql`, `test_trigger.sql` |
| 2.3 | Thủ tục `sp_TimKiemSuatChieu`, `sp_ThongKeHieuQuaPhim` | Trí | `procedures_2_3.sql`, `demo_data_2_3.sql` |
| 2.4 | Hàm `fn_TyLeSuDungPhong`, `fn_TimDayGheTrong` | Tuấn | `2.4_funtion.sql`, `demo_data_2.4.sql` |
| 3.1 | Giao diện thêm / sửa / xóa suất chiếu | Trí | `app/routes/suat_chieu.py` |
| 3.2 | Giao diện danh sách, tìm kiếm, sắp xếp | Vũ | `app/routes/tra_cuu.py` |
| 3.3 | Giao diện thống kê và hàm | Tuấn | `app/routes/thong_ke.py` |

---

## Cấu trúc thư mục

```
MyCinemaDB/
├── myCinemaDB.sql              # 1.1 tạo CSDL, bảng, ràng buộc
├── trigger_tong_tien.sql       # 2.2.2 thủ tục TinhLaiTongTien + 6 trigger
├── rang_buoc_ngu_nghia.sql     # 1.1 trigger cho các ràng buộc ngữ nghĩa BTL1 (RB2–5, 7, 11–15, 18, 19, 21–26)
├── insert_data.sql             # 1.2 dữ liệu mẫu
├── Trigger_2.2.1.sql           # 2.2.1 trigger INSERT/UPDATE trên SUAT_CHIEU
├── procedures_suat_chieu.sql   # 2.1 sp_ThemSuatChieu / sp_SuaSuatChieu / sp_XoaSuatChieu
├── demo_data_2.4.sql           # dữ liệu minh họa cho 2.4 (phòng R01-P02, 02–06/12)
├── 2.4_funtion.sql             # 2.4 hai hàm + câu SELECT minh họa
├── demo_data_2_3.sql           # dữ liệu minh họa cho 2.3 (08–10/12)
├── procedures_2_3.sql          # 2.3 hai thủ tục + câu CALL minh họa
├── test_trigger.sql            # test 2.2.2 (chạy trong transaction, ROLLBACK)
├── test_rang_buoc_ngu_nghia.sql # test 1.1: mỗi ràng buộc 1 ca hợp lệ + 1 ca vi phạm (ROLLBACK)
├── Test_trigger_2.2.1.sql      # test 2.2.1 (chạy trong transaction, ROLLBACK)
├── docs/
│   └── trigger_tong_tien.md    # giải thích trigger tổng tiền và bảng dữ liệu mẫu
└── app/                        # ứng dụng web Flask (phần 3)
    ├── app.py                  # điểm chạy
    ├── nap_csdl.py             # nạp lại toàn bộ CSDL bằng một lệnh
    ├── config.py               # cấu hình kết nối (đọc thêm config_local.py)
    ├── db.py                   # kết nối MySQL, gọi thủ tục/hàm, dịch lỗi
    ├── routes/                 # 3.1 suat_chieu.py · 3.2 tra_cuu.py · 3.3 thong_ke.py
    ├── templates/              # giao diện HTML (Jinja)
    └── static/                 # CSS, JavaScript, phông chữ
```

---

## Cài đặt và chạy

### Yêu cầu

- **MySQL Server 8.0** trở lên, đang chạy (Windows: dịch vụ *MySQL80*).
- **Python 3.10** trở lên (`py --version`).
- Git.

### 1. Lấy mã nguồn

```powershell
git clone https://github.com/ngocanh512/MyCinemaDB.git
cd MyCinemaDB\app
py -m pip install -r requirements.txt
```

### 2. Khai báo mật khẩu MySQL (một lần)

```powershell
copy config_local.example.py config_local.py
notepad config_local.py
```

Điền `DB_PASSWORD = "mật khẩu MySQL của bạn"`. File này nằm trong `.gitignore`, **không bao giờ commit**.

### 3. Nạp CSDL

```powershell
py nap_csdl.py
```

Script **xóa** `myCinemaDB` hiện có rồi chạy 10 file `.sql` theo đúng thứ tự (gõ `y` để xác nhận). Kết quả đúng:

```
Xong: SuatChieu = 44, Ve = 55, HoaDon = 29, TriggerSo = 25, ThuTucHam = 10
```

<details>
<summary>Nạp bằng MySQL Workbench thay vì script</summary>

Xóa schema `myCinemaDB` (nếu có). Trong **cùng một tab**, chạy trước dòng giả lập giờ (xem mục [Giả lập giờ khi demo](#giả-lập-giờ-khi-demo)):

```sql
SET TIMESTAMP = UNIX_TIMESTAMP('2026-12-02 07:00:00');
```

rồi mở và chạy (⚡) lần lượt:

1. `myCinemaDB.sql`
2. `trigger_tong_tien.sql`
3. `rang_buoc_ngu_nghia.sql`
4. `insert_data.sql`
5. `Trigger_2.2.1.sql`
6. `procedures_suat_chieu.sql`
7. `demo_data_2.4.sql`
8. `2.4_funtion.sql`
9. `demo_data_2_3.sql`
10. `procedures_2_3.sql`

</details>

### 4. Chạy ứng dụng

```powershell
py app.py
```

Mở <http://127.0.0.1:5000>. Giữ cửa sổ PowerShell trong lúc dùng; **Ctrl + C** để tắt.

---

## Giả lập giờ khi demo

Dữ liệu minh họa 2.3 và 2.4 có ngày cố định (02/12 – 10/12/2026), còn các thủ tục và hàm dùng `NOW()` (VD `fn_TimDayGheTrong` không cho đặt vé khi suất đã qua giờ chiếu 15 phút). Để demo cho ra kết quả lặp lại được, nhóm **cố định thời điểm hiện tại của MySQL là 07:00 ngày 02/12/2026** bằng lệnh `SET TIMESTAMP`.

- Lệnh này chỉ áp dụng cho **phiên kết nối MySQL** đã chạy nó: không đổi giờ Windows, không sửa dữ liệu, không ảnh hưởng kết nối khác.
- `nap_csdl.py` và ứng dụng web **tự giả lập** (giá trị `FAKE_NOW` trong `app/config.py`); thanh menu hiện nhãn **⏱ Giờ giả lập: 02/12/2026 07:00**.
- Chạy CALL / SELECT trong **Workbench** thì chạy dòng sau trước, trong đúng tab đó (mở tab mới hoặc kết nối lại phải chạy lại):

  ```sql
  SET TIMESTAMP = UNIX_TIMESTAMP('2026-12-02 07:00:00');
  -- về giờ thật:  SET TIMESTAMP = DEFAULT;
  ```

- Muốn ứng dụng dùng giờ thật: thêm `FAKE_NOW = None` vào `app/config_local.py` rồi chạy lại `py app.py`. Khi đó `fn_TimDayGheTrong('SC2401', …)` sẽ báo *"Suất chiếu đã quá hạn để đặt vé"* — đúng ràng buộc số 2.

---

## Kiểm thử phần SQL

Các file test đều chạy trong `START TRANSACTION … ROLLBACK` nên **không làm thay đổi dữ liệu**. Trong Workbench, bật nút *Toggle whether execution of SQL script should continue after failed statements* trước khi chạy các file có ca cố ý sai. Chạy trong Workbench thì chạy dòng `SET TIMESTAMP` ở mục [Giả lập giờ khi demo](#giả-lập-giờ-khi-demo) trước.

| File | Kiểm tra | Kết quả đúng |
|---|---|---|
| `test_rang_buoc_ngu_nghia.sql` | Ràng buộc ngữ nghĩa BTL1: mỗi ràng buộc 1 ca hợp lệ (chạy được) + 1 ca vi phạm. Tự tạo suất SC9701–SC9703, chỉ cần dữ liệu gốc `insert_data.sql` | **Đúng 23 lỗi**, mỗi lỗi là thông báo ghi ở dòng *Mong đợi* ngay trên câu lệnh đó (VD "Vé đã thanh toán không được hoàn trả.") |
| `Test_trigger_2.2.1.sql` | 10 trường hợp hợp lệ, 9 trường hợp vi phạm khoảng cách 15 phút | 9 lỗi `Các suất cùng phòng phải cách nhau ít nhất 15 phút.` — đó là các ca **cố ý sai** |
| `test_trigger.sql` | 6 bước thêm / sửa / xóa vé và sản phẩm | 6 bảng `TongTien`, `TienGiam`, `MaKhuyenMai`, không lỗi (bước 1: HD900 144.500 · HD901 76.500 · HD902 80.750) |
| Cuối `procedures_2_3.sql` | 5 lệnh `CALL sp_TimKiemSuatChieu`, 4 lệnh `CALL sp_ThongKeHieuQuaPhim` | Giống bảng 3.2 và 3.3 bên dưới |
| Cuối `2.4_funtion.sql` | 5 câu `fn_TyLeSuDungPhong` + câu tìm dãy ghế `fn_TimDayGheTrong` | 69.27 · 66.67 · 66.67 · 65.50 · 64.71; tìm dãy ghế → A03 · A04 · NULL · B01 · C01 |

---

## Kiểm thử ứng dụng

Chạy `py nap_csdl.py` trước để có đúng dữ liệu mẫu. Ô ngày nhập kiểu **ngày/tháng/năm**: gõ `08122026` sẽ thành `08/12/2026` (hoặc bấm biểu tượng lịch). Ô giờ kiểu **24 giờ**: gõ `2130` thành `21:30`, mũi tên lên/xuống để tăng/giảm 5 phút.

### 3.1 Quản lý suất chiếu — `/suat-chieu/`

| # | Thao tác | Kết quả đúng |
|---|---|---|
| 1 | Ô mã đã gợi ý sẵn mã còn trống (VD `SC2442`); đổi thành `SC9901`, phim *Chị chị em em 3*, rạp R04, phòng P04, ngày `20/12/2026`, bắt đầu `0900` | Giờ kết thúc tự điền 11:00; "Đã thêm suất chiếu SC9901" |
| 2 | Thêm lại đúng `SC9901` | "Mã suất chiếu đã tồn tại." |
| 3 | Thêm `SC9902` cùng phòng, cùng ngày, bắt đầu `1110` | Kết thúc tự tính 13:10; "Các suất cùng phòng phải cách nhau ít nhất 15 phút." |
| 4 | Bắt đầu `2300`, rồi thử gõ vào ô giờ kết thúc | Ô giờ kết thúc chỉ đọc, không gõ được; tự tính 01:00 kèm chữ "qua nửa đêm" |
| 5 | Ngày `01/01/2025` | Báo đỏ "Thời điểm bắt đầu đã ở trong quá khứ." |
| 6 | **Sửa** SC2301 (đã bán vé) | Các ô bị khóa, chỉ đổi được quản trị viên; Lưu thành công |
| 7 | **Xóa** SC2301 | Hộp thoại cảnh báo; bấm Xóa → "Không thể xóa suất chiếu đã phát hành vé." |
| 8 | **Xóa** SC9901 | "Đã xóa suất chiếu SC9901." |

### 3.2 Tra cứu — `/tra-cuu/`

| # | Bộ lọc | Kết quả đúng |
|---|---|---|
| 1 | Từ `08/12/2026` đến `10/12/2026` | 7 suất; SC2302, SC2303 "Hết vé" |
| 2 | Thêm tên phim `bo sua` | SC2302, SC2307 |
| 3 | Bỏ tên phim, tuổi `15` | SC2302, SC2305, SC2307 |
| 4 | Bỏ tuổi, thể loại *Tình cảm*, tick "Chỉ suất còn ghế trống" | SC2301, SC2304, SC2307 |
| 5 | Bỏ thể loại và ô tick, rạp *Beta Cinemas Ung Văn Khiêm*, định dạng 2D | SC2301, SC2305 |
| 6 | Từ `10/12/2026` đến `08/12/2026` | Ô Đến ngày báo đỏ |
| 7 | Tuổi `130` | Ô Tuổi báo đỏ |
| 8 | Bấm tiêu đề cột "Ghế trống" hai lần | Sắp tăng rồi giảm |
| 9 | **Sửa** một dòng → đổi quản trị viên → Lưu | Quay về đúng danh sách đang lọc |
| 10 | **+ Thêm suất chiếu** → thêm → Lưu | Quay về danh sách tra cứu |
| 11 | **Xóa** SC2302 | "Không thể xóa suất chiếu đã phát hành vé." |
| 12 | Bấm **Ghế** ở dòng SC2302 | Mở thẻ *Tìm dãy ghế trống* của trang Thống kê với sơ đồ ghế SC2302 (3 ghế đều đã bán) |

### 3.3 Thống kê — `/thong-ke/`

| # | Thẻ / thông tin nhập | Kết quả đúng |
|---|---|---|
| 1 | Hiệu quả phim, `08/12/2026` – `10/12/2026` | 5 phim: Chị chị em em 3 300.000đ · Bò sữa bay 265.000đ · Trại buôn người 220.000đ (*Nên tăng suất chiếu*) · Khi Thần Chết Đổ Chuông 170.000đ (*Cân nhắc giảm*) · Shaun The Sheep 150.000đ |
| 2 | Như trên + doanh thu tối thiểu `200000` | 3 phim đầu |
| 3 | Như mục 1 + lấp đầy tối thiểu `60` | Chị chị em em 3, Trại buôn người, Shaun The Sheep |
| 4 | Như mục 1 + rạp *Beta Cinemas Trần Quang Khải* | Bò sữa bay 265.000đ, Chị chị em em 3 150.000đ |
| 5 | Lấp đầy tối thiểu `150` | Ô báo đỏ "phải từ 0 đến 100" |
| 6 | Công suất phòng: R01, P02, ngày `02/12` → `06/12/2026` | 69,27% · 66,67% · 66,67% · 65,50% · 64,71% |
| 7 | Tìm dãy ghế: SC2401, 4 ghế Thường | Bắt đầu từ **A03**, sơ đồ tô đỏ A03–A06 (phòng R01-P02: hàng A Thường, B VIP, C Đôi) |
| 8 | SC2419 3 Thường · SC2402 5 VIP · SC2433 4 VIP · SC2434 1 Đôi | A04 · "Không còn dãy…" · B01 · C01 |
| 9 | Suất SC001 (chiếu 01/12, đã qua) | "Suất chiếu đã quá hạn để đặt vé" |
| 10 | Số ghế `11` | Ô báo đỏ "từ 1 đến 10" |

> Kết quả trên tính với giờ giả lập 02/12/2026 07:00 (nhãn ⏱ trên thanh menu). Nếu tắt giả lập, các suất đã qua giờ chiếu sẽ báo "quá hạn" — đó là đúng ràng buộc số 2.

Thấy kết quả khác bảng trên: ghi lại thao tác + ảnh chụp màn hình rồi báo trong nhóm (hoặc mở *Issue* trên GitHub).

---

## Quy trình làm việc với Git

1. Trước khi làm: `git checkout main` → `git pull`.
2. Tạo nhánh riêng: `git checkout -b <loai>/<mo-ta>` (VD `feature/giao-dien-3-2`, `fix/comment-test-trigger`).
3. Chỉ sửa file thuộc phần của mình; cần sửa file của người khác thì báo trước.
4. `git add <file>` → `git status` (kiểm tra **không có `config_local.py`**) → `git commit -m "..."` → `git push -u origin <nhánh>`.
5. Mở Pull Request vào `main`, ghi rõ đã thay đổi gì và cách test; người khác kéo nhánh về test rồi mới merge.
6. Merge xong, mọi người `git checkout main` → `git pull`.

Test thử nhánh của người khác:

```powershell
git fetch
git checkout <ten-nhanh>
cd app
py nap_csdl.py
py app.py
```

---

## Lỗi thường gặp

| Thông báo | Cách xử lý |
|---|---|
| "Không kết nối được MySQL tại localhost:3306" | MySQL chưa chạy: mở *Services* → khởi động *MySQL80* |
| "Không đăng nhập được MySQL: sai tên đăng nhập hoặc mật khẩu" | Sửa `DB_PASSWORD` (và `DB_USER` nếu không dùng root) trong `app/config_local.py` |
| "Không tìm thấy CSDL 'myCinemaDB'" / "Chưa có thủ tục/hàm cần gọi" | Chạy `py nap_csdl.py` |
| "Suất chiếu đã quá hạn để đặt vé" khi chạy demo trong Workbench | Chạy dòng `SET TIMESTAMP = UNIX_TIMESTAMP('2026-12-02 07:00:00');` trong tab đó trước |
| `nap_csdl.py`: "Không tìm thấy chương trình mysql" | Thêm vào `config_local.py`: `MYSQL_EXE = r"C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe"` (sửa đúng phiên bản) |
| `ModuleNotFoundError: No module named 'flask'` | `py -m pip install -r requirements.txt` |
| Mở <http://127.0.0.1:5000> không được | Chưa chạy `py app.py` hoặc cửa sổ PowerShell đã đóng |
| Trang hiện giao diện cũ sau khi `git pull` | Bấm **Ctrl + F5** |
| `ERROR 1064 … near '--…'` khi chạy file SQL | Sau `--` phải có dấu cách |

---

## Tài liệu thêm

- [docs/trigger_tong_tien.md](docs/trigger_tong_tien.md) — công thức khuyến mãi, bảng giá, hóa đơn mẫu và các bước của `test_trigger.sql` (Nhi).
- [app/README.md](app/README.md) — cấu trúc mã ứng dụng, cách thêm trang mới, cách kiểm tra dữ liệu nhập.
