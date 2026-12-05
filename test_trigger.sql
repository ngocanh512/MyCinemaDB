SET NAMES utf8mb4;
USE myCinemaDB;
SET TIMESTAMP = UNIX_TIMESTAMP('2026-12-02 07:00:00');  -- giả lập giờ (README)
START TRANSACTION;

-- Tạo ba hóa đơn, chưa thêm vé/sản phẩm.
-- Thời gian thanh toán sau thời điểm hiện tại (02/12/2026 07:00, xem README "Giả lập giờ")
-- nên đây là các hóa đơn đang giữ ghế, CHƯA thanh toán: theo ràng buộc 4 và 14, vé trong
-- hóa đơn chưa thanh toán mới được đổi ghế (bước 2) hoặc trả ghế (bước 3).
INSERT INTO HOA_DON
    (MaHoaDon, ThoiGian, PhuongThucThanhToan, MaNhanVien, MaKhachHang)
VALUES
    ('HD900', '2026-12-05 11:00:00', 'Ví điện tử', NULL, 'KH003'),
    ('HD901', '2026-12-05 11:00:00', 'Ví điện tử', NULL, 'KH001'),
    ('HD902', '2026-12-04 20:00:00', 'Thẻ ngân hàng', NULL, 'KH002');

-- 1. THÊM VÉ
INSERT INTO VE
    (MaVe, GiaVe, HinhThucMua, ThoiGianDat, DinhDang, LoaiGhe,
     MaSuatChieu, MaRap, MaPhong, MaGhe, MaHoaDon)
VALUES
    ('VE900', 170000, 'Trực tuyến', '2026-12-05 11:00:00',
     'IMAX', 'VIP', 'SC007', 'R01', 'P01', 'A02', 'HD900'),
    ('VE901', 85000, 'Trực tuyến', '2026-12-05 11:00:00',
     '2D', 'VIP', 'SC006', 'R01', 'P01', 'A02', 'HD901'),
    ('VE902', 85000, 'Trực tuyến', '2026-12-04 20:00:00',
     '2D', 'VIP', 'SC2430', 'R01', 'P02', 'B09', 'HD902');

SELECT '1.THEMVE' AS Buoc, MaHoaDon, MaKhuyenMai,
       TongTien + TienGiam AS TongTruocGiam, TienGiam, TongTien
FROM HOA_DON
WHERE MaHoaDon IN ('HD900', 'HD901', 'HD902')
ORDER BY MaHoaDon;

-- 2. SỬA VÉ: đổi VE900 từ ghế VIP sang ghế đôi, đúng giá với định dạng IMAX.
UPDATE VE
SET MaGhe = 'A03',
    LoaiGhe = 'Đôi',
    GiaVe = 155000
WHERE MaVe = 'VE900';

SELECT '2.SUAVE' AS Buoc, MaHoaDon, MaKhuyenMai,
       TongTien + TienGiam AS TongTruocGiam, TienGiam, TongTien
FROM HOA_DON
WHERE MaHoaDon = 'HD900';

-- 3. XÓA VÉ: HD902 rỗng
DELETE FROM VE
WHERE MaVe = 'VE902';

SELECT '3.XOAVE' AS Buoc, MaHoaDon, MaKhuyenMai,
       TongTien + TienGiam AS TongTruocGiam, TienGiam, TongTien
FROM HOA_DON
WHERE MaHoaDon = 'HD902';

-- 4. THÊM SẢN PHẨM: vào 3 hóa đơn
INSERT INTO BAO_GOM (MaHoaDon, MaSanPham, SoLuong, DonGia)
VALUES
    ('HD900', 'SP001', 1, 78000),
    ('HD901', 'SP005', 1, 38000),
    ('HD902', 'SP003', 1, 58000);

SELECT '4.THEMSANPHAM' AS Buoc, MaHoaDon, MaKhuyenMai,
       TongTien + TienGiam AS TongTruocGiam, TienGiam, TongTien
FROM HOA_DON
WHERE MaHoaDon IN ('HD900', 'HD901', 'HD902')
ORDER BY MaHoaDon;

-- 5. SỬA SẢN PHẨM: HD901 mua 2 SP005 thay vì 1.
UPDATE BAO_GOM
SET SoLuong = 2
WHERE MaHoaDon = 'HD901' AND MaSanPham = 'SP005';

SELECT '5.SUASANPHAM' AS Buoc, MaHoaDon, MaKhuyenMai,
       TongTien + TienGiam AS TongTruocGiam, TienGiam, TongTien
FROM HOA_DON
WHERE MaHoaDon = 'HD901';

-- 6. XOASANPHAM: HD900 chỉ còn vé.
DELETE FROM BAO_GOM
WHERE MaHoaDon = 'HD900' AND MaSanPham = 'SP001';

SELECT '6.XOASANPHAM' AS Buoc, MaHoaDon, MaKhuyenMai,
       TongTien + TienGiam AS TongTruocGiam, TienGiam, TongTien
FROM HOA_DON
WHERE MaHoaDon = 'HD900';

ROLLBACK;
