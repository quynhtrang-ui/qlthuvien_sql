--Câu 1: Thiết kế CSDL
--1. Tạo các bảng với các ràng buộc khóa chính, khóa ngoại phù hợp.

CREATE DATABASE QLTV

USE QLTV
GO

CREATE TABLE SACH (
    MaS varchar(5) NOT NULL,
    TenS nvarchar(100),
    TacGia nvarchar(50),
    Namxb date,
    Nhaxb nvarchar(50),
    Sotrang numeric,
    GiaTien money,
    SLtonkho numeric
    CONSTRAINT pk_sach PRIMARY KEY  CLUSTERED (MaS))

CREATE TABLE DOCGIA (
    MaDG varchar(5) NOT NULL,
    HoTen nvarchar(50),
    NgaySinh date,
    GioiTinh bit,
    DiaChi nvarchar(50),
    SoDT varchar(20),
    Email varchar(50)
    CONSTRAINT pk_dg PRIMARY KEY  CLUSTERED (MaDG))

CREATE TABLE MUONSACH (
    MaMuon varchar(5) NOT NULL,
    MaDG varchar(5),
    MaS varchar(5),
    NgayMuon date,
    NgayTra date,
    NgayTraThuc date, 
    TrangThai bit 
    CONSTRAINT pk_muon PRIMARY KEY (MaMuon),
	CONSTRAINT fk_01 FOREIGN KEY (MaDG) REFERENCES DOCGIA(MaDG),
	CONSTRAINT fk_02 FOREIGN KEY (MaS) REFERENCES SACH(MaS))

--2. Nhập dữ liệu vào các bảng
INSERT INTO SACH VALUES ('S001',N'Sóng ở đáy sông',N'Lê Lựu','2021',N'Công ty CP Sbooks',292,60000,59)
INSERT INTO SACH VALUES ('S002',N'Đắc nhân tâm','Dale Carnegie','2023',N'Nhà xuất bản văn học',368,65000,248)
INSERT INTO SACH VALUES ('S003',N'Thép đã tôi thế đấy','Nikolai A.Ostrovsky','2022',N'Nhà xuấy bản văn học',592,104000,87)
INSERT INTO SACH VALUES ('S004',N'Người đua diều','Khaled Hosseini','2023',N'Công ty CP Sbooks',460,110000,96)
INSERT INTO SACH VALUES ('S005',N'Đêm trắng','Fyodor Dostoyevsky','2021',N'Hồng Đức',198,55000,113)

INSERT INTO DOCGIA VALUES ('DG001',N'Lê Thị A','1998-02-19','True',N'Hà Nội','0987665555','lethia@gmial.com')
INSERT INTO DOCGIA VALUES ('DG002',N'Nguyễn Văn B','2000-11-05','False',N'Hà Nam','0918590387','bvannguyen@gmail.com')
INSERT INTO DOCGIA VALUES ('DG003',N'Trần Văn Hoàng','2001-08-19','False',N'Vĩnh Thạnh','0987658785','vanhoang2@gmail.com')
INSERT INTO DOCGIA VALUES ('DG004',N'Trần Thị Hoa','1999-04-05','True',N'Hoài Nhơn','0987646285','thihoatran@gmail.com')
INSERT INTO DOCGIA VALUES ('DG005',N'Nguyễn Văn Huy','2001-03-15','False',N'Phú Mỹ','0982165464','vanhuynguyen@gmial.com')

INSERT INTO MUONSACH VALUES ('MS001','DG002','S005','2024-05-14','2024-05-25','2024-05-30','True')
INSERT INTO MUONSACH VALUES ('MS002','DG005','S002','2024-07-03','2024-07-15','2024-07-20','False')
INSERT INTO MUONSACH VALUES ('MS003','DG003','S004','2024-04-19','2024-04-28','2024-05-10','True')
INSERT INTO MUONSACH VALUES ('MS004','DG001','S003','2024-11-23','2024-11-30','2024-12-07','False')
INSERT INTO MUONSACH VALUES ('MS005','DG004','S001','2024-09-07','2024-09-20','2024-10-15','True')

--Câu 2:
--1. Liệt kê các sách được xuất bản sau năm 2010, xếp theo năm xuất bản giảm dần
SELECT MaS,TenS, Namxb, Nhaxb
FROM SACH
WHERE year(Namxb) > '2010'
Order by Namxb DESC 

--2. Tìm 5 cuốn sách có số lượng mượn nhiều nhất
SELECT DISTINCT TOP 5 MaS, TenS, count(*) AS SLMuon
FROM SACH 
GROUP BY MaS, TenS
ORDER BY SLMuon DESC

--3. Cập nhật giá tiền tăng 10% cho tất cả sách của nhà xuất bản'kim đồng'
UPDATE SACH
SET price = price * 1.10
WHERE Nhaxb = 'Kim Đồng'

--4. Xóa tất cả các độc giả không có lịch sử mượn sách trong 2 năm gần đây
DELETE FROM DOCGIA
WHERE MaDG NOT IN (
    SELECT DISTINCT MaDG                           
    FROM MUONSACH                                        
    WHERE NgayMuon >= DATEADD(YEAR, -2, GETDATE()))

--Câu 3:
USE QLTV
GO

CREATE PROCEDURE sp_Muonsach
    @MaDocGia varchar(5),
    @MaSach varchar(5)
AS BEGIN
    BEGIN TRANSACTION;
    -- Kiểm tra độc giả có tồn tại không
    IF NOT EXISTS (SELECT 1 FROM DOCGIA WHERE MaDG = @MaDocGia)
    BEGIN
        PRINT N'Độc giả không tồn tại.';
        ROLLBACK TRANSACTION;
        RETURN
    END
    -- Kiểm tra sách có còn trong kho không
    IF NOT EXISTS (SELECT 1 FROM SACH WHERE MaS = @MaSach AND SLtonkho > 0)
    BEGIN
        PRINT N'Sách không còn trong kho.';
        ROLLBACK TRANSACTION;
        RETURN
    END
    -- Thêm bản ghi mượn sách
    INSERT INTO MUONSACH (MaDG, MaS, NgayMuon, NgayTra) VALUES (
        @MaDocGia,
        @MaSach,
        GETDATE(), 
        DATEADD(DAY, 14, GETDATE()))
    -- Giảm số lượng tồn kho của sách đi 1
    UPDATE SACH
    SET SLtonkho = SLtonkho - 1
    WHERE MaS = @MaSach;

    COMMIT TRANSACTION;
    PRINT N'Mượn sách thành công.';
END

EXEC sp_Muonsach 'DG001', 'S001'
EXEC sp_Muonsach 'DG002', 'S006'

--Câu 4: 
USE QLTV
GO

CREATE FUNCTION fn_Demsoluotmuon (@Madocgia varchar(5), @Nam int)
RETURNS INT
AS BEGIN
    DECLARE @SoLuotMuon INT;
    -- Đếm số lượt mượn sách của độc giả trong năm cần thống kê
    SELECT @SoLuotMuon = COUNT(*)
    FROM MUONSACH
    WHERE MaDG = @Madocgia
    AND YEAR(NgayMuon) = @Nam; 
    -- Trả về số lượt mượn
    RETURN @SoLuotMuon;
END
----THỬ NGHIỆM--
SELECT dbo.fn_Demsoluotmuon('DG001', 2024)


