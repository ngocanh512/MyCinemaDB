-- =====================================================================
-- RÀNG BUỘC NGỮ NGHĨA (mục 1.3 BTL1) CÀI BẰNG TRIGGER
-- Các ràng buộc kiểm tra được trong câu lệnh tạo bảng đã dùng CHECK / UNIQUE /
-- khóa ngoại trong myCinemaDB.sql (RB6, RB9, RB10, RB28). File này cài phần còn lại:
--
--   Bảng         Thời điểm            Ràng buộc
--   VE           BEFORE INSERT        2, 3, 11, 13, 14, 22, 23, 24, 25, 26
--   VE           BEFORE UPDATE        4 (vé đã thanh toán), rồi kiểm tra lại như INSERT
--   VE           BEFORE DELETE        4
--   HOA_DON      BEFORE INSERT/UPDATE 5; khi đổi thời gian / phương thức / nhân viên /
--                                     khách hàng thì kiểm tra lại 3, 11, 14, 23, 26
--   TRUC         BEFORE INSERT/UPDATE 7 (và 15 khi UPDATE)
--   TRUC         BEFORE DELETE        15
--   CA_LAM_VIEC  BEFORE UPDATE        7
--   KHACH_HANG_TAI_KHOAN, NHAN_VIEN  BEFORE INSERT/UPDATE  12
--   SUAT_CHIEU   BEFORE INSERT        18, 19
--   SUAT_CHIEU   BEFORE UPDATE        21, 18, 19
--   SUAT_CHIEU   BEFORE DELETE        21
--   PHIM         BEFORE UPDATE        18, 19 (đổi thời lượng / ngày khởi chiếu)
--
-- Không làm trigger:
--   RB1   : trigger riêng của câu 2.2.1 (Trigger_2.2.1.sql).
--   RB20  : là quy định cho thao tác thêm / đổi lịch, kiểm tra trong thủ tục 2.1
--           (sp_ThemSuatChieu, sp_SuaSuatChieu). Làm trigger sẽ chặn cả việc nạp
--           dữ liệu các suất đã chiếu.
--   RB27, RB28: trigger tính tiền của câu 2.2.2 (trigger_tong_tien.sql) + CHECK.
--   RB6 (phần cộng điểm), RB8, RB16, RB17: quy định nghiệp vụ mô tả, CSDL không lưu
--           lịch sử điểm / giao dịch nên không có dữ liệu để kiểm tra.
--
-- "Vé đã mua" (RB4) = vé thuộc hóa đơn đã thanh toán, tức thời gian thanh toán
-- của hóa đơn <= thời điểm hiện tại. Vé trong hóa đơn chưa thanh toán (đang giữ
-- ghế, RB14) vẫn được đổi ghế / trả ghế.
--
-- Thứ tự nạp: sau myCinemaDB.sql và trigger_tong_tien.sql, TRƯỚC insert_data.sql
-- (để toàn bộ dữ liệu mẫu cũng đi qua các kiểm tra này).
-- =====================================================================
SET NAMES utf8mb4;
USE myCinemaDB;

DROP PROCEDURE IF EXISTS sp_RB_KiemTraVe;
DROP TRIGGER IF EXISTS trg_RB_VE_BI;
DROP TRIGGER IF EXISTS trg_RB_VE_BU;
DROP TRIGGER IF EXISTS trg_RB_VE_BD;
DROP TRIGGER IF EXISTS trg_RB_HOA_DON_BI;
DROP TRIGGER IF EXISTS trg_RB_HOA_DON_BU;
DROP TRIGGER IF EXISTS trg_RB_TRUC_BI;
DROP TRIGGER IF EXISTS trg_RB_TRUC_BU;
DROP TRIGGER IF EXISTS trg_RB_TRUC_BD;
DROP TRIGGER IF EXISTS trg_RB_CA_LAM_VIEC_BU;
DROP TRIGGER IF EXISTS trg_RB_KHTK_BI;
DROP TRIGGER IF EXISTS trg_RB_KHTK_BU;
DROP TRIGGER IF EXISTS trg_RB_NHAN_VIEN_BI;
DROP TRIGGER IF EXISTS trg_RB_NHAN_VIEN_BU;
DROP TRIGGER IF EXISTS trg_RB_SUAT_CHIEU_BI;
DROP TRIGGER IF EXISTS trg_RB_SUAT_CHIEU_BU;
DROP TRIGGER IF EXISTS trg_RB_SUAT_CHIEU_BD;
DROP TRIGGER IF EXISTS trg_RB_PHIM_BU;

DELIMITER $$

-- ---------------------------------------------------------------------
-- Kiểm tra một vé (dùng chung cho INSERT và UPDATE trên VE)
-- ---------------------------------------------------------------------
CREATE PROCEDURE sp_RB_KiemTraVe(
    IN p_MaVe        VARCHAR(10),
    IN p_MaHoaDon    VARCHAR(10),
    IN p_MaSuatChieu VARCHAR(10),
    IN p_MaRap       VARCHAR(10),
    IN p_MaPhong     VARCHAR(10),
    IN p_MaGhe       VARCHAR(10),
    IN p_HinhThuc    VARCHAR(20),
    IN p_ThoiGianDat DATETIME,
    IN p_DinhDang    VARCHAR(10),
    IN p_LoaiGhe     VARCHAR(10),
    IN p_GiaVe       DECIMAL(12,2),
    IN p_KiemTraGia  BOOLEAN          -- RB13: chỉ so giá khi vé mới / đổi ghế, định dạng, giá
)
BEGIN
    DECLARE v_msg        VARCHAR(255);
    DECLARE v_ngay       DATE;
    DECLARE v_batDau     DATETIME;
    DECLARE v_dinhDangSC VARCHAR(10);
    DECLARE v_maPhim     VARCHAR(10);
    DECLARE v_loaiGhe    VARCHAR(10);
    DECLARE v_donGia     DECIMAL(12,2);
    DECLARE v_thanhToan  DATETIME;
    DECLARE v_phuongThuc VARCHAR(30);
    DECLARE v_maNV       VARCHAR(10);
    DECLARE v_maKH       VARCHAR(10);
    DECLARE v_ngaySinh   DATE;
    DECLARE v_nhanTuoi   VARCHAR(5);
    DECLARE v_tuoiToiThieu INT;

    SELECT NgayChieu, TIMESTAMP(NgayChieu, GioBatDau), DinhDang, MaPhim
      INTO v_ngay, v_batDau, v_dinhDangSC, v_maPhim
      FROM SUAT_CHIEU WHERE MaSuatChieu = p_MaSuatChieu;
    SELECT ThoiGian, PhuongThucThanhToan, MaNhanVien, MaKhachHang
      INTO v_thanhToan, v_phuongThuc, v_maNV, v_maKH
      FROM HOA_DON WHERE MaHoaDon = p_MaHoaDon;
    SET v_loaiGhe = (SELECT LoaiGhe FROM GHE
                      WHERE MaRap = p_MaRap AND MaPhong = p_MaPhong AND MaGhe = p_MaGhe);

    -- RB13: định dạng và loại ghế của mức giá phải khớp suất chiếu và ghế; giá = đơn giá hiện hành
    IF v_dinhDangSC IS NOT NULL AND p_DinhDang <> v_dinhDangSC THEN
        SET v_msg = CONCAT('Định dạng của vé (', p_DinhDang, ') phải trùng định dạng chiếu của suất ',
                           p_MaSuatChieu, ' (', v_dinhDangSC, ').');
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_msg;
    END IF;
    IF v_loaiGhe IS NOT NULL AND p_LoaiGhe <> v_loaiGhe THEN
        SET v_msg = CONCAT('Loại ghế của vé (', p_LoaiGhe, ') phải trùng loại của ghế ', p_MaGhe,
                           ' (', v_loaiGhe, ').');
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_msg;
    END IF;
    IF p_KiemTraGia THEN
        SET v_donGia = (SELECT DonGia FROM BANG_GIA_VE WHERE DinhDang = p_DinhDang AND LoaiGhe = p_LoaiGhe);
        IF v_donGia IS NOT NULL AND p_GiaVe <> v_donGia THEN
            SET v_msg = CONCAT('Giá vé phải bằng đơn giá hiện hành của mức giá ', p_DinhDang, ' - ',
                               p_LoaiGhe, ' (', REPLACE(FORMAT(v_donGia, 0), ',', '.'), ' đ).');
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_msg;
        END IF;
    END IF;

    -- RB24: không đặt sớm hơn 14 ngày trước ngày chiếu
    IF v_ngay IS NOT NULL AND p_ThoiGianDat < TIMESTAMP(v_ngay) - INTERVAL 14 DAY THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Chỉ được đặt vé trong vòng 14 ngày trước ngày chiếu.';
    END IF;

    -- RB2: vé trực tuyến không bán quá 15 phút sau giờ bắt đầu suất chiếu
    IF p_HinhThuc = 'Trực tuyến' AND v_batDau IS NOT NULL
       AND p_ThoiGianDat > v_batDau + INTERVAL 15 MINUTE THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Đã quá thời hạn bán vé trực tuyến (15 phút sau giờ bắt đầu suất chiếu).';
    END IF;

    -- RB14: thanh toán không sớm hơn giờ đặt vé và không trễ quá 10 phút giữ ghế
    IF v_thanhToan IS NOT NULL AND v_thanhToan < p_ThoiGianDat THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Thời gian thanh toán của hóa đơn không được sớm hơn thời gian đặt vé.';
    END IF;
    IF v_thanhToan IS NOT NULL AND v_thanhToan > p_ThoiGianDat + INTERVAL 10 MINUTE THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Hóa đơn phải được thanh toán trong vòng 10 phút kể từ khi đặt vé (thời gian giữ ghế).';
    END IF;

    -- RB22, RB25: các vé cùng hóa đơn phải cùng suất chiếu và cùng hình thức mua
    IF EXISTS (SELECT 1 FROM VE WHERE MaHoaDon = p_MaHoaDon AND MaVe <> p_MaVe
                                  AND MaSuatChieu <> p_MaSuatChieu) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Các vé trong cùng một hóa đơn phải thuộc cùng một suất chiếu.';
    END IF;
    IF EXISTS (SELECT 1 FROM VE WHERE MaHoaDon = p_MaHoaDon AND MaVe <> p_MaVe
                                  AND HinhThucMua <> p_HinhThuc) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Các vé trong cùng một hóa đơn phải có cùng hình thức mua.';
    END IF;

    IF p_HinhThuc = 'Trực tuyến' THEN
        -- RB23
        IF v_phuongThuc = 'Tiền mặt' THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Vé mua trực tuyến không được thanh toán bằng tiền mặt.';
        END IF;
        -- RB26
        IF v_maNV IS NOT NULL THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Hóa đơn của vé mua trực tuyến do hệ thống ghi nhận, không có nhân viên lập.';
        END IF;
        -- RB11
        IF NOT EXISTS (SELECT 1 FROM KHACH_HANG_TAI_KHOAN WHERE MaKhachHang = v_maKH) THEN
            SET v_msg = CONCAT('Khách hàng ', IFNULL(v_maKH, '?'),
                               ' chưa có tài khoản nên không được đặt vé trực tuyến.');
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_msg;
        END IF;
    END IF;

    -- RB3: khách phải đủ tuổi theo nhãn của phim (tính tại thời điểm thanh toán)
    SET v_ngaySinh = (SELECT NgaySinh FROM KHACH_HANG WHERE MaKhachHang = v_maKH);
    SET v_nhanTuoi = (SELECT GioiHanDoTuoi FROM PHIM WHERE MaPhim = v_maPhim);
    SET v_tuoiToiThieu = CASE v_nhanTuoi WHEN 'T13' THEN 13 WHEN 'T16' THEN 16 WHEN 'T18' THEN 18 ELSE 0 END;
    IF v_ngaySinh IS NOT NULL AND v_tuoiToiThieu > 0
       AND TIMESTAMPDIFF(YEAR, v_ngaySinh, IFNULL(v_thanhToan, p_ThoiGianDat)) < v_tuoiToiThieu THEN
        SET v_msg = CONCAT('Khách hàng chưa đủ ', v_tuoiToiThieu, ' tuổi để xem phim nhãn ', v_nhanTuoi, '.');
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_msg;
    END IF;
END$$

-- ---------------------------------------------------------------------
-- VE
-- ---------------------------------------------------------------------
CREATE TRIGGER trg_RB_VE_BI BEFORE INSERT ON VE FOR EACH ROW
BEGIN
    CALL sp_RB_KiemTraVe(NEW.MaVe, NEW.MaHoaDon, NEW.MaSuatChieu, NEW.MaRap, NEW.MaPhong, NEW.MaGhe,
                         NEW.HinhThucMua, NEW.ThoiGianDat, NEW.DinhDang, NEW.LoaiGhe, NEW.GiaVe, TRUE);
END$$

CREATE TRIGGER trg_RB_VE_BU BEFORE UPDATE ON VE FOR EACH ROW
BEGIN
    -- RB4: vé của hóa đơn đã thanh toán không được đổi
    IF (SELECT ThoiGian FROM HOA_DON WHERE MaHoaDon = OLD.MaHoaDon) <= NOW() THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Vé đã thanh toán không được đổi sang ghế hoặc suất chiếu khác.';
    END IF;
    CALL sp_RB_KiemTraVe(NEW.MaVe, NEW.MaHoaDon, NEW.MaSuatChieu, NEW.MaRap, NEW.MaPhong, NEW.MaGhe,
                         NEW.HinhThucMua, NEW.ThoiGianDat, NEW.DinhDang, NEW.LoaiGhe, NEW.GiaVe,
                         NOT (NEW.MaGhe <=> OLD.MaGhe AND NEW.DinhDang <=> OLD.DinhDang
                              AND NEW.LoaiGhe <=> OLD.LoaiGhe AND NEW.GiaVe <=> OLD.GiaVe));
END$$

CREATE TRIGGER trg_RB_VE_BD BEFORE DELETE ON VE FOR EACH ROW
BEGIN
    -- RB4: vé của hóa đơn đã thanh toán không được hoàn trả
    IF (SELECT ThoiGian FROM HOA_DON WHERE MaHoaDon = OLD.MaHoaDon) <= NOW() THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Vé đã thanh toán không được hoàn trả.';
    END IF;
END$$

-- ---------------------------------------------------------------------
-- HOA_DON
-- ---------------------------------------------------------------------
CREATE TRIGGER trg_RB_HOA_DON_BI BEFORE INSERT ON HOA_DON FOR EACH ROW
BEGIN
    -- RB5
    IF NEW.MaKhuyenMai IS NOT NULL AND NOT EXISTS (
           SELECT 1 FROM KHUYEN_MAI WHERE MaKhuyenMai = NEW.MaKhuyenMai
              AND DATE(NEW.ThoiGian) BETWEEN NgayBatDau AND NgayKetThuc) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Mã khuyến mãi không còn hiệu lực tại thời điểm thanh toán.';
    END IF;
END$$

CREATE TRIGGER trg_RB_HOA_DON_BU BEFORE UPDATE ON HOA_DON FOR EACH ROW
BEGIN
    -- RB5
    IF NEW.MaKhuyenMai IS NOT NULL
       AND NOT (NEW.MaKhuyenMai <=> OLD.MaKhuyenMai AND NEW.ThoiGian <=> OLD.ThoiGian)
       AND NOT EXISTS (SELECT 1 FROM KHUYEN_MAI WHERE MaKhuyenMai = NEW.MaKhuyenMai
                          AND DATE(NEW.ThoiGian) BETWEEN NgayBatDau AND NgayKetThuc) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Mã khuyến mãi không còn hiệu lực tại thời điểm thanh toán.';
    END IF;
    -- RB14: đổi thời gian thanh toán
    IF NOT (NEW.ThoiGian <=> OLD.ThoiGian) AND EXISTS (
           SELECT 1 FROM VE WHERE MaHoaDon = NEW.MaHoaDon
              AND (NEW.ThoiGian < ThoiGianDat OR NEW.ThoiGian > ThoiGianDat + INTERVAL 10 MINUTE)) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Thời gian thanh toán phải trong vòng 10 phút kể từ thời gian đặt vé.';
    END IF;
    -- RB23, RB26: đổi phương thức thanh toán / nhân viên lập của hóa đơn có vé trực tuyến
    IF EXISTS (SELECT 1 FROM VE WHERE MaHoaDon = NEW.MaHoaDon AND HinhThucMua = 'Trực tuyến') THEN
        IF NEW.PhuongThucThanhToan = 'Tiền mặt' THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Vé mua trực tuyến không được thanh toán bằng tiền mặt.';
        END IF;
        IF NEW.MaNhanVien IS NOT NULL THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Hóa đơn của vé mua trực tuyến do hệ thống ghi nhận, không có nhân viên lập.';
        END IF;
        -- RB11
        IF NOT (NEW.MaKhachHang <=> OLD.MaKhachHang)
           AND NOT EXISTS (SELECT 1 FROM KHACH_HANG_TAI_KHOAN WHERE MaKhachHang = NEW.MaKhachHang) THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Khách hàng chưa có tài khoản nên không được đặt vé trực tuyến.';
        END IF;
    END IF;
    -- RB3: đổi khách hàng của hóa đơn đã có vé
    IF NOT (NEW.MaKhachHang <=> OLD.MaKhachHang) AND EXISTS (
           SELECT 1 FROM VE v
             JOIN SUAT_CHIEU s ON s.MaSuatChieu = v.MaSuatChieu
             JOIN PHIM p       ON p.MaPhim = s.MaPhim
             JOIN KHACH_HANG k ON k.MaKhachHang = NEW.MaKhachHang
            WHERE v.MaHoaDon = NEW.MaHoaDon AND k.NgaySinh IS NOT NULL
              AND TIMESTAMPDIFF(YEAR, k.NgaySinh, NEW.ThoiGian) <
                  CASE p.GioiHanDoTuoi WHEN 'T13' THEN 13 WHEN 'T16' THEN 16 WHEN 'T18' THEN 18 ELSE 0 END) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Khách hàng chưa đủ tuổi theo nhãn của phim trong hóa đơn.';
    END IF;
END$$

-- ---------------------------------------------------------------------
-- TRUC, CA_LAM_VIEC (RB7, RB15)
-- ---------------------------------------------------------------------
CREATE TRIGGER trg_RB_TRUC_BI BEFORE INSERT ON TRUC FOR EACH ROW
BEGIN
    -- RB7: không xếp 2 ca có khoảng thời gian trùng nhau trong cùng ngày
    IF EXISTS (
        SELECT 1 FROM TRUC t
          JOIN CA_LAM_VIEC c  ON c.MaCa = t.MaCa
          JOIN CA_LAM_VIEC cm ON cm.MaCa = NEW.MaCa
         WHERE t.MaNhanVien = NEW.MaNhanVien AND t.NgayLamViec = NEW.NgayLamViec AND t.MaCa <> NEW.MaCa
           AND TIME_TO_SEC(cm.GioBatDau) < TIME_TO_SEC(c.GioKetThuc)  + IF(c.GioKetThuc  <= c.GioBatDau,  86400, 0)
           AND TIME_TO_SEC(c.GioBatDau)  < TIME_TO_SEC(cm.GioKetThuc) + IF(cm.GioKetThuc <= cm.GioBatDau, 86400, 0)) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Nhân viên đã có ca làm việc trùng giờ trong ngày này.';
    END IF;
END$$

CREATE TRIGGER trg_RB_TRUC_BU BEFORE UPDATE ON TRUC FOR EACH ROW
BEGIN
    -- RB15: không để nhân viên / ca mất bản ghi phân ca cuối cùng
    IF NOT (NEW.MaNhanVien <=> OLD.MaNhanVien) AND NOT EXISTS (
           SELECT 1 FROM TRUC WHERE MaNhanVien = OLD.MaNhanVien
              AND NOT (MaCa = OLD.MaCa AND NgayLamViec = OLD.NgayLamViec)) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Không được bỏ bản ghi phân ca cuối cùng của nhân viên vận hành.';
    END IF;
    IF NOT (NEW.MaCa <=> OLD.MaCa) AND NOT EXISTS (
           SELECT 1 FROM TRUC WHERE MaCa = OLD.MaCa
              AND NOT (MaNhanVien = OLD.MaNhanVien AND NgayLamViec = OLD.NgayLamViec)) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Không được bỏ bản ghi phân ca cuối cùng của ca làm việc.';
    END IF;
    -- RB7
    IF EXISTS (
        SELECT 1 FROM TRUC t
          JOIN CA_LAM_VIEC c  ON c.MaCa = t.MaCa
          JOIN CA_LAM_VIEC cm ON cm.MaCa = NEW.MaCa
         WHERE t.MaNhanVien = NEW.MaNhanVien AND t.NgayLamViec = NEW.NgayLamViec AND t.MaCa <> NEW.MaCa
           AND NOT (t.MaCa = OLD.MaCa AND t.MaNhanVien = OLD.MaNhanVien AND t.NgayLamViec = OLD.NgayLamViec)
           AND TIME_TO_SEC(cm.GioBatDau) < TIME_TO_SEC(c.GioKetThuc)  + IF(c.GioKetThuc  <= c.GioBatDau,  86400, 0)
           AND TIME_TO_SEC(c.GioBatDau)  < TIME_TO_SEC(cm.GioKetThuc) + IF(cm.GioKetThuc <= cm.GioBatDau, 86400, 0)) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Nhân viên đã có ca làm việc trùng giờ trong ngày này.';
    END IF;
END$$

CREATE TRIGGER trg_RB_TRUC_BD BEFORE DELETE ON TRUC FOR EACH ROW
BEGIN
    -- RB15
    IF NOT EXISTS (SELECT 1 FROM TRUC WHERE MaNhanVien = OLD.MaNhanVien
                      AND NOT (MaCa = OLD.MaCa AND NgayLamViec = OLD.NgayLamViec)) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Không được xóa bản ghi phân ca cuối cùng của nhân viên vận hành.';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM TRUC WHERE MaCa = OLD.MaCa
                      AND NOT (MaNhanVien = OLD.MaNhanVien AND NgayLamViec = OLD.NgayLamViec)) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Không được xóa bản ghi phân ca cuối cùng của ca làm việc.';
    END IF;
END$$

CREATE TRIGGER trg_RB_CA_LAM_VIEC_BU BEFORE UPDATE ON CA_LAM_VIEC FOR EACH ROW
BEGIN
    -- RB7: đổi giờ của ca không được làm trùng với ca khác của cùng nhân viên trong ngày
    IF NOT (NEW.GioBatDau <=> OLD.GioBatDau AND NEW.GioKetThuc <=> OLD.GioKetThuc) AND EXISTS (
        SELECT 1 FROM TRUC a
          JOIN TRUC b        ON b.MaNhanVien = a.MaNhanVien AND b.NgayLamViec = a.NgayLamViec AND b.MaCa <> a.MaCa
          JOIN CA_LAM_VIEC c ON c.MaCa = b.MaCa
         WHERE a.MaCa = NEW.MaCa
           AND TIME_TO_SEC(NEW.GioBatDau) < TIME_TO_SEC(c.GioKetThuc)  + IF(c.GioKetThuc <= c.GioBatDau, 86400, 0)
           AND TIME_TO_SEC(c.GioBatDau)   < TIME_TO_SEC(NEW.GioKetThuc) + IF(NEW.GioKetThuc <= NEW.GioBatDau, 86400, 0)) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Giờ mới của ca làm trùng với ca khác của nhân viên đã được phân công.';
    END IF;
END$$

-- ---------------------------------------------------------------------
-- RB12: tài khoản không vừa của khách hàng vừa của nhân viên
-- ---------------------------------------------------------------------
CREATE TRIGGER trg_RB_KHTK_BI BEFORE INSERT ON KHACH_HANG_TAI_KHOAN FOR EACH ROW
BEGIN
    IF EXISTS (SELECT 1 FROM NHAN_VIEN WHERE MaTaiKhoan = NEW.MaTaiKhoan) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Tài khoản này đã thuộc về một nhân viên, không thể gắn cho khách hàng.';
    END IF;
END$$

CREATE TRIGGER trg_RB_KHTK_BU BEFORE UPDATE ON KHACH_HANG_TAI_KHOAN FOR EACH ROW
BEGIN
    IF EXISTS (SELECT 1 FROM NHAN_VIEN WHERE MaTaiKhoan = NEW.MaTaiKhoan) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Tài khoản này đã thuộc về một nhân viên, không thể gắn cho khách hàng.';
    END IF;
END$$

CREATE TRIGGER trg_RB_NHAN_VIEN_BI BEFORE INSERT ON NHAN_VIEN FOR EACH ROW
BEGIN
    IF EXISTS (SELECT 1 FROM KHACH_HANG_TAI_KHOAN WHERE MaTaiKhoan = NEW.MaTaiKhoan) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Tài khoản này đã thuộc về một khách hàng, không thể gắn cho nhân viên.';
    END IF;
END$$

CREATE TRIGGER trg_RB_NHAN_VIEN_BU BEFORE UPDATE ON NHAN_VIEN FOR EACH ROW
BEGIN
    IF NOT (NEW.MaTaiKhoan <=> OLD.MaTaiKhoan)
       AND EXISTS (SELECT 1 FROM KHACH_HANG_TAI_KHOAN WHERE MaTaiKhoan = NEW.MaTaiKhoan) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Tài khoản này đã thuộc về một khách hàng, không thể gắn cho nhân viên.';
    END IF;
END$$

-- ---------------------------------------------------------------------
-- SUAT_CHIEU (RB18, RB19, RB21) và PHIM
-- ---------------------------------------------------------------------
CREATE TRIGGER trg_RB_SUAT_CHIEU_BI BEFORE INSERT ON SUAT_CHIEU FOR EACH ROW
BEGIN
    DECLARE v_thoiLuong INT;
    DECLARE v_khoiChieu DATE;
    SELECT ThoiLuong, NgayKhoiChieu INTO v_thoiLuong, v_khoiChieu FROM PHIM WHERE MaPhim = NEW.MaPhim;
    -- RB18 (suất qua nửa đêm: giờ kết thúc < giờ bắt đầu)
    IF (TIME_TO_SEC(NEW.GioKetThuc) - TIME_TO_SEC(NEW.GioBatDau)
        + IF(NEW.GioKetThuc <= NEW.GioBatDau, 86400, 0)) / 60 < v_thoiLuong THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Khung giờ suất chiếu ngắn hơn thời lượng phim.';
    END IF;
    -- RB19
    IF v_khoiChieu IS NOT NULL AND NEW.NgayChieu < v_khoiChieu THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Ngày chiếu không được trước ngày khởi chiếu của phim.';
    END IF;
END$$

CREATE TRIGGER trg_RB_SUAT_CHIEU_BU BEFORE UPDATE ON SUAT_CHIEU FOR EACH ROW
BEGIN
    DECLARE v_thoiLuong INT;
    DECLARE v_khoiChieu DATE;
    -- RB21: suất đã phát hành vé chỉ được đổi mã quản trị viên quản lý
    IF EXISTS (SELECT 1 FROM VE WHERE MaSuatChieu = OLD.MaSuatChieu)
       AND NOT (NEW.MaSuatChieu <=> OLD.MaSuatChieu AND NEW.NgayChieu <=> OLD.NgayChieu
                AND NEW.GioBatDau <=> OLD.GioBatDau AND NEW.GioKetThuc <=> OLD.GioKetThuc
                AND NEW.DinhDang <=> OLD.DinhDang AND NEW.HinhThucNgonNgu <=> OLD.HinhThucNgonNgu
                AND NEW.MaPhim <=> OLD.MaPhim AND NEW.MaRap <=> OLD.MaRap AND NEW.MaPhong <=> OLD.MaPhong) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Suất đã có vé. Chỉ được cập nhật mã quản lý.';
    END IF;
    SELECT ThoiLuong, NgayKhoiChieu INTO v_thoiLuong, v_khoiChieu FROM PHIM WHERE MaPhim = NEW.MaPhim;
    -- RB18
    IF (TIME_TO_SEC(NEW.GioKetThuc) - TIME_TO_SEC(NEW.GioBatDau)
        + IF(NEW.GioKetThuc <= NEW.GioBatDau, 86400, 0)) / 60 < v_thoiLuong THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Khung giờ suất chiếu ngắn hơn thời lượng phim.';
    END IF;
    -- RB19
    IF v_khoiChieu IS NOT NULL AND NEW.NgayChieu < v_khoiChieu THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Ngày chiếu không được trước ngày khởi chiếu của phim.';
    END IF;
END$$

CREATE TRIGGER trg_RB_SUAT_CHIEU_BD BEFORE DELETE ON SUAT_CHIEU FOR EACH ROW
BEGIN
    -- RB21
    IF EXISTS (SELECT 1 FROM VE WHERE MaSuatChieu = OLD.MaSuatChieu) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Không thể xóa suất chiếu đã phát hành vé.';
    END IF;
END$$

CREATE TRIGGER trg_RB_PHIM_BU BEFORE UPDATE ON PHIM FOR EACH ROW
BEGIN
    -- RB18: tăng thời lượng không được làm suất nào ngắn hơn phim
    IF NOT (NEW.ThoiLuong <=> OLD.ThoiLuong) AND EXISTS (
           SELECT 1 FROM SUAT_CHIEU WHERE MaPhim = NEW.MaPhim
              AND (TIME_TO_SEC(GioKetThuc) - TIME_TO_SEC(GioBatDau)
                   + IF(GioKetThuc <= GioBatDau, 86400, 0)) / 60 < NEW.ThoiLuong) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Thời lượng mới dài hơn khung giờ của một suất chiếu đã xếp cho phim này.';
    END IF;
    -- RB19: lùi ngày khởi chiếu không được để suất nào chiếu sớm hơn
    IF NEW.NgayKhoiChieu IS NOT NULL AND NOT (NEW.NgayKhoiChieu <=> OLD.NgayKhoiChieu) AND EXISTS (
           SELECT 1 FROM SUAT_CHIEU WHERE MaPhim = NEW.MaPhim AND NgayChieu < NEW.NgayKhoiChieu) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Đã có suất chiếu của phim này trước ngày khởi chiếu mới.';
    END IF;
END$$

DELIMITER ;
