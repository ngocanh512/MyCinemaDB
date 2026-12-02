-- =====================================================================
-- KIỂM THỬ CÁC TRIGGER RÀNG BUỘC NGỮ NGHĨA (rang_buoc_ngu_nghia.sql)
-- Mỗi ràng buộc có 1 trường hợp HỢP LỆ (phải chạy được) và 1 trường hợp
-- VI PHẠM (phải bị chặn, kèm thông báo lỗi cụ thể).
-- Toàn bộ chạy trong 1 giao dịch và ROLLBACK ở cuối: không thay đổi dữ liệu.
--
-- Chạy trong Workbench: bật "tiếp tục khi gặp lỗi" (nút Toggle whether execution
-- of SQL script should continue after failed statements) rồi chạy cả file.
-- Kết quả đúng: đúng 23 dòng lỗi, mỗi dòng là thông báo của ràng buộc ghi ở
-- mục "Mong đợi" của trường hợp đó; các câu còn lại chạy thành công.
-- =====================================================================
SET NAMES utf8mb4;
USE myCinemaDB;
SET TIMESTAMP = UNIX_TIMESTAMP('2026-12-02 07:00:00');  -- giả lập giờ (README)
START TRANSACTION;

-- Chỉ dùng dữ liệu mẫu gốc (insert_data.sql): chạy được ngay sau khi nạp
-- myCinemaDB.sql + trigger + insert_data.sql, không cần dữ liệu demo 2.3 / 2.4.
-- Phòng R04-P04 có 3 ghế: D01 Thường, D02 VIP, D03 Đôi.
-- Giá 2D: Thường 65.000, VIP 85.000, Đôi 70.000.
--
-- Tạo 3 suất chiếu riêng cho bài test (đều hợp lệ, bị hoàn tác ở cuối file):
--   SC9701: 02/12/2026 17:10-19:05, 2D, PH005 (nhãn T18, 115 phút), R04-P04
--   SC9702: 02/12/2026 19:30-21:25, 2D, PH005, R04-P04  (suất khác, dùng cho RB22)
--   SC9703: 08/12/2026 09:00-11:00, 2D, PH001 (120 phút), R04-P04 (dùng cho RB24)
INSERT INTO SUAT_CHIEU (MaSuatChieu, NgayChieu, GioBatDau, GioKetThuc, DinhDang,
                        HinhThucNgonNgu, MaPhim, MaRap, MaPhong, MaQuanLy) VALUES
    ('SC9701', '2026-12-02', '17:10:00', '19:05:00', '2D', 'Phụ đề', 'PH005', 'R04', 'P04', 'NV004'),
    ('SC9702', '2026-12-02', '19:30:00', '21:25:00', '2D', 'Phụ đề', 'PH005', 'R04', 'P04', 'NV004'),
    ('SC9703', '2026-12-08', '09:00:00', '11:00:00', '2D', 'Phụ đề', 'PH001', 'R04', 'P04', 'NV004');

-- =====================================================================
-- RB2, RB11, RB13, RB14, RB23, RB26: vé mua trực tuyến
-- =====================================================================
-- HỢP LỆ: KH001 (có tài khoản, 25 tuổi) đặt online 17:20 (10 phút sau giờ chiếu),
-- thanh toán ví điện tử ngay lúc đặt, không có nhân viên lập, giá đúng bảng giá.
INSERT INTO HOA_DON (MaHoaDon, ThoiGian, PhuongThucThanhToan, MaNhanVien, MaKhachHang)
VALUES ('HT01', '2026-12-02 17:20:00', 'Ví điện tử', NULL, 'KH001');
INSERT INTO VE (MaVe, GiaVe, HinhThucMua, ThoiGianDat, DinhDang, LoaiGhe, MaSuatChieu, MaRap, MaPhong, MaGhe, MaHoaDon)
VALUES ('VT01', 65000, 'Trực tuyến', '2026-12-02 17:20:00', '2D', 'Thường', 'SC9701', 'R04', 'P04', 'D01', 'HT01');

-- RB2 VI PHẠM: đặt online lúc 17:30, trễ 20 phút so với giờ bắt đầu.
-- Mong đợi: "Đã quá thời hạn bán vé trực tuyến (15 phút sau giờ bắt đầu suất chiếu)."
INSERT INTO HOA_DON (MaHoaDon, ThoiGian, PhuongThucThanhToan, MaNhanVien, MaKhachHang)
VALUES ('HT02', '2026-12-02 17:30:00', 'Ví điện tử', NULL, 'KH002');
INSERT INTO VE VALUES ('VT02', 65000, 'Trực tuyến', '2026-12-02 17:30:00', '2D', 'Thường', 'SC9701', 'R04', 'P04', 'D01', 'HT02');

-- RB23 VI PHẠM: vé online nhưng hóa đơn trả tiền mặt.
-- Mong đợi: "Vé mua trực tuyến không được thanh toán bằng tiền mặt."
INSERT INTO HOA_DON (MaHoaDon, ThoiGian, PhuongThucThanhToan, MaNhanVien, MaKhachHang)
VALUES ('HT03', '2026-12-02 15:00:00', 'Tiền mặt', NULL, 'KH002');
INSERT INTO VE VALUES ('VT03', 65000, 'Trực tuyến', '2026-12-02 15:00:00', '2D', 'Thường', 'SC9701', 'R04', 'P04', 'D01', 'HT03');

-- RB26 VI PHẠM: vé online nhưng hóa đơn có nhân viên lập.
-- Mong đợi: "Hóa đơn của vé mua trực tuyến do hệ thống ghi nhận, không có nhân viên lập."
INSERT INTO HOA_DON (MaHoaDon, ThoiGian, PhuongThucThanhToan, MaNhanVien, MaKhachHang)
VALUES ('HT04', '2026-12-02 15:00:00', 'Ví điện tử', 'NV006', 'KH002');
INSERT INTO VE VALUES ('VT04', 65000, 'Trực tuyến', '2026-12-02 15:00:00', '2D', 'Thường', 'SC9701', 'R04', 'P04', 'D01', 'HT04');

-- RB11 VI PHẠM: khách KH900 chưa có tài khoản đặt vé online.
-- Mong đợi: "Khách hàng KH900 chưa có tài khoản nên không được đặt vé trực tuyến."
INSERT INTO KHACH_HANG (MaKhachHang, Ten, NgaySinh, LaHSSV) VALUES ('KH900', 'Khách chưa có tài khoản', '2000-01-01', 0);
INSERT INTO HOA_DON (MaHoaDon, ThoiGian, PhuongThucThanhToan, MaNhanVien, MaKhachHang)
VALUES ('HT05', '2026-12-02 15:00:00', 'Ví điện tử', NULL, 'KH900');
INSERT INTO VE VALUES ('VT05', 65000, 'Trực tuyến', '2026-12-02 15:00:00', '2D', 'Thường', 'SC9701', 'R04', 'P04', 'D01', 'HT05');

-- RB14 VI PHẠM: đặt 15:00 nhưng hóa đơn thanh toán 15:20 (quá 10 phút giữ ghế).
-- Mong đợi: "Hóa đơn phải được thanh toán trong vòng 10 phút kể từ khi đặt vé (thời gian giữ ghế)."
INSERT INTO HOA_DON (MaHoaDon, ThoiGian, PhuongThucThanhToan, MaNhanVien, MaKhachHang)
VALUES ('HT06', '2026-12-02 15:20:00', 'Ví điện tử', NULL, 'KH002');
INSERT INTO VE VALUES ('VT06', 65000, 'Trực tuyến', '2026-12-02 15:00:00', '2D', 'Thường', 'SC9701', 'R04', 'P04', 'D01', 'HT06');

-- RB13 VI PHẠM: ghế D02 là VIP nhưng vé ghi loại Thường.
-- Mong đợi: "Loại ghế của vé (Thường) phải trùng loại của ghế D02 (VIP)."
INSERT INTO VE VALUES ('VT07', 65000, 'Trực tuyến', '2026-12-02 17:20:00', '2D', 'Thường', 'SC9701', 'R04', 'P04', 'D02', 'HT01');

-- RB13 VI PHẠM: giá vé không bằng đơn giá hiện hành.
-- Mong đợi: "Giá vé phải bằng đơn giá hiện hành của mức giá 2D - VIP (85.000 đ)."
INSERT INTO VE VALUES ('VT08', 50000, 'Trực tuyến', '2026-12-02 17:20:00', '2D', 'VIP', 'SC9701', 'R04', 'P04', 'D02', 'HT01');

-- =====================================================================
-- RB22, RB25: các vé trong cùng hóa đơn
-- =====================================================================
-- HỢP LỆ: thêm vé thứ hai cùng suất, cùng hình thức vào HT01.
INSERT INTO VE VALUES ('VT09', 85000, 'Trực tuyến', '2026-12-02 17:20:00', '2D', 'VIP', 'SC9701', 'R04', 'P04', 'D02', 'HT01');

-- RB22 VI PHẠM: thêm vào HT01 một vé của suất khác (SC9702).
-- Mong đợi: "Các vé trong cùng một hóa đơn phải thuộc cùng một suất chiếu."
INSERT INTO VE VALUES ('VT10', 65000, 'Trực tuyến', '2026-12-02 17:20:00', '2D', 'Thường', 'SC9702', 'R04', 'P04', 'D01', 'HT01');

-- RB25 VI PHẠM: thêm vào HT01 một vé mua trực tiếp.
-- Mong đợi: "Các vé trong cùng một hóa đơn phải có cùng hình thức mua."
INSERT INTO VE VALUES ('VT11', 65000, 'Trực tiếp', '2026-12-02 17:20:00', '2D', 'Thường', 'SC9701', 'R04', 'P04', 'D01', 'HT01');

-- =====================================================================
-- RB3, RB24: độ tuổi, đặt vé quá sớm (mua trực tiếp tại quầy)
-- =====================================================================
-- RB3 VI PHẠM: khách 11 tuổi mua vé phim T18.
-- Mong đợi: "Khách hàng chưa đủ 18 tuổi để xem phim nhãn T18."
INSERT INTO KHACH_HANG (MaKhachHang, Ten, NgaySinh, LaHSSV) VALUES ('KH901', 'Bé 11 tuổi', '2015-01-01', 1);
INSERT INTO HOA_DON (MaHoaDon, ThoiGian, PhuongThucThanhToan, MaNhanVien, MaKhachHang)
VALUES ('HT12', '2026-12-02 15:00:00', 'Tiền mặt', 'NV006', 'KH901');
INSERT INTO VE VALUES ('VT12', 65000, 'Trực tiếp', '2026-12-02 15:00:00', '2D', 'Thường', 'SC9701', 'R04', 'P04', 'D01', 'HT12');

-- RB24 HỢP LỆ: đặt 13 ngày trước ngày chiếu SC9703 (08/12).
INSERT INTO HOA_DON (MaHoaDon, ThoiGian, PhuongThucThanhToan, MaNhanVien, MaKhachHang)
VALUES ('HT13', '2026-11-25 09:00:00', 'Tiền mặt', 'NV006', 'KH002');
INSERT INTO VE VALUES ('VT13', 70000, 'Trực tiếp', '2026-11-25 09:00:00', '2D', 'Đôi', 'SC9703', 'R04', 'P04', 'D03', 'HT13');

-- RB24 VI PHẠM: đặt ngày 10/11, sớm hơn 22 ngày so với ngày chiếu SC9701 (02/12).
-- Mong đợi: "Chỉ được đặt vé trong vòng 14 ngày trước ngày chiếu."
INSERT INTO HOA_DON (MaHoaDon, ThoiGian, PhuongThucThanhToan, MaNhanVien, MaKhachHang)
VALUES ('HT14', '2026-11-10 09:00:00', 'Tiền mặt', 'NV006', 'KH002');
INSERT INTO VE VALUES ('VT14', 65000, 'Trực tiếp', '2026-11-10 09:00:00', '2D', 'Thường', 'SC9701', 'R04', 'P04', 'D01', 'HT14');

-- =====================================================================
-- RB4: vé đã thanh toán không được đổi / hoàn trả
-- (hiện tại = 02/12/2026 07:00; HD001 thanh toán 28/11 -> đã thanh toán)
-- =====================================================================
-- HỢP LỆ: HT01 thanh toán 02/12 17:20 (chưa tới) -> đang giữ ghế, được đổi ghế VT01 D01 (Thường) -> D03 (Đôi).
UPDATE VE SET MaGhe = 'D03', LoaiGhe = 'Đôi', GiaVe = 70000 WHERE MaVe = 'VT01';

-- VI PHẠM: đổi ghế vé VE001 (hóa đơn HD001 đã thanh toán).
-- Mong đợi: "Vé đã thanh toán không được đổi sang ghế hoặc suất chiếu khác."
UPDATE VE SET MaGhe = 'A02', LoaiGhe = 'VIP', GiaVe = 85000 WHERE MaVe = 'VE001';

-- VI PHẠM: hoàn trả (xóa) vé VE001.
-- Mong đợi: "Vé đã thanh toán không được hoàn trả."
DELETE FROM VE WHERE MaVe = 'VE001';

-- =====================================================================
-- RB5: khuyến mãi phải còn hiệu lực tại thời điểm thanh toán
-- =====================================================================
-- VI PHẠM: KM001 hết hạn 31/12/2026, hóa đơn thanh toán 05/01/2027.
-- Mong đợi: "Mã khuyến mãi không còn hiệu lực tại thời điểm thanh toán."
INSERT INTO HOA_DON (MaHoaDon, ThoiGian, PhuongThucThanhToan, MaNhanVien, MaKhachHang, MaKhuyenMai)
VALUES ('HT15', '2027-01-05 10:00:00', 'Tiền mặt', 'NV006', 'KH002', 'KM001');

-- =====================================================================
-- RB7, RB15: ca trực
-- NV006 ngày 28/11 đã trực CA01 (08:00-12:00).
-- =====================================================================
-- RB7 HỢP LỆ: thêm CA03 (16:00-20:00) cùng ngày, không trùng giờ.
INSERT INTO TRUC (MaCa, MaNhanVien, NgayLamViec) VALUES ('CA03', 'NV006', '2026-11-28');

-- RB7 VI PHẠM: thêm CA05 (09:00-17:00), trùng giờ với CA01.
-- Mong đợi: "Nhân viên đã có ca làm việc trùng giờ trong ngày này."
INSERT INTO TRUC (MaCa, MaNhanVien, NgayLamViec) VALUES ('CA05', 'NV006', '2026-11-28');

-- RB7 VI PHẠM (đổi giờ ca): CA03 bắt đầu 11:00 sẽ trùng CA01 của NV006 ngày 28/11.
-- Mong đợi: "Giờ mới của ca làm trùng với ca khác của nhân viên đã được phân công."
UPDATE CA_LAM_VIEC SET GioBatDau = '11:00:00' WHERE MaCa = 'CA03';

-- RB15 HỢP LỆ: xóa ca CA03 vừa thêm (NV006 và CA03 vẫn còn bản ghi phân ca khác).
DELETE FROM TRUC WHERE MaCa = 'CA03' AND MaNhanVien = 'NV006' AND NgayLamViec = '2026-11-28';

-- RB15 VI PHẠM: xóa toàn bộ phân ca của NV007 (đến bản ghi cuối sẽ bị chặn).
-- Mong đợi: "Không được xóa bản ghi phân ca cuối cùng của nhân viên vận hành."
DELETE FROM TRUC WHERE MaNhanVien = 'NV007';

-- =====================================================================
-- RB12: một tài khoản không vừa của khách hàng vừa của nhân viên
-- =====================================================================
-- HỢP LỆ: tài khoản mới TK900 gắn cho khách KH900.
INSERT INTO TAI_KHOAN (MaTaiKhoan, TenDangNhap, MatKhau) VALUES ('TK900', 'kh900', 'matkhau900');
INSERT INTO KHACH_HANG_TAI_KHOAN (MaKhachHang, MaTaiKhoan) VALUES ('KH900', 'TK900');

-- VI PHẠM: gắn tài khoản TK001 (của nhân viên NV001) cho khách KH901.
-- Mong đợi: "Tài khoản này đã thuộc về một nhân viên, không thể gắn cho khách hàng."
INSERT INTO KHACH_HANG_TAI_KHOAN (MaKhachHang, MaTaiKhoan) VALUES ('KH901', 'TK001');

-- =====================================================================
-- RB18, RB19, RB21: suất chiếu (INSERT / UPDATE / DELETE trực tiếp,
-- không qua thủ tục 2.1)
-- =====================================================================
-- RB18 VI PHẠM: PH001 dài 120 phút nhưng khung giờ chỉ 60 phút.
-- Mong đợi: "Khung giờ suất chiếu ngắn hơn thời lượng phim."
INSERT INTO SUAT_CHIEU VALUES ('SC9801', '2026-12-20', '09:00:00', '10:00:00', '2D', 'Phụ đề', 'PH001', 'R04', 'P04', NULL);

-- RB19 VI PHẠM: PH001 khởi chiếu 20/11 nhưng suất chiếu ngày 10/11.
-- Mong đợi: "Ngày chiếu không được trước ngày khởi chiếu của phim."
INSERT INTO SUAT_CHIEU VALUES ('SC9802', '2026-11-10', '09:00:00', '11:00:00', '2D', 'Phụ đề', 'PH001', 'R04', 'P04', NULL);

-- RB21 HỢP LỆ: suất SC006 đã bán vé, chỉ đổi mã quản lý.
UPDATE SUAT_CHIEU SET MaQuanLy = 'NV002' WHERE MaSuatChieu = 'SC006';

-- RB21 VI PHẠM: đổi giờ suất SC006 đã bán vé.
-- Mong đợi: "Suất đã có vé. Chỉ được cập nhật mã quản lý."
UPDATE SUAT_CHIEU SET GioBatDau = '09:10:00', GioKetThuc = '11:10:00' WHERE MaSuatChieu = 'SC006';

-- RB21 VI PHẠM: xóa suất SC006 đã bán vé.
-- Mong đợi: "Không thể xóa suất chiếu đã phát hành vé."
DELETE FROM SUAT_CHIEU WHERE MaSuatChieu = 'SC006';

-- RB18 VI PHẠM (đổi phim): tăng thời lượng PH001 lên 150 phút trong khi suất SC001 chỉ có 120 phút.
-- Mong đợi: "Thời lượng mới dài hơn khung giờ của một suất chiếu đã xếp cho phim này."
UPDATE PHIM SET ThoiLuong = 150 WHERE MaPhim = 'PH001';

-- =====================================================================
-- Hoàn tác toàn bộ, giữ nguyên dữ liệu gốc
-- =====================================================================
ROLLBACK;
