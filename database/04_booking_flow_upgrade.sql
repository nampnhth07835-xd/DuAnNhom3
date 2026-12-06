-- =====================================================================
-- 04 - Nang cap luong dat ban (dat online gio tu do, coc 10 phut, dat tai quay)
-- Ung dung cung tu chay cac lenh nay khi khoi dong (SchemaUpgrader), file nay de chay tay neu can.
-- =====================================================================
USE [RomanticDiningStore];
GO

IF COL_LENGTH('dbo.bookings', 'start_time') IS NULL
    ALTER TABLE dbo.[bookings] ADD [start_time] TIME NULL;
GO
IF COL_LENGTH('dbo.bookings', 'end_time') IS NULL
    ALTER TABLE dbo.[bookings] ADD [end_time] TIME NULL;
GO
-- Han chuyen khoan tien coc: qua han ma chua thanh toan thi don tu huy, ban tro ve trang thai trong
IF COL_LENGTH('dbo.bookings', 'payment_deadline') IS NULL
    ALTER TABLE dbo.[bookings] ADD [payment_deadline] DATETIME2 NULL;
GO
-- Kenh dat ban: ONLINE | WALK_IN | ADMIN
IF COL_LENGTH('dbo.bookings', 'booking_channel') IS NULL
    ALTER TABLE dbo.[bookings] ADD [booking_channel] VARCHAR(20) NULL;

-- Ma giam gia da ap cho don (hoan lai luot dung khi don bi huy)
IF COL_LENGTH('dbo.bookings', 'applied_coupon_code') IS NULL
    ALTER TABLE dbo.[bookings] ADD [applied_coupon_code] VARCHAR(50) NULL;
GO

-- Voucher rieng cua khach (voucher boi thuong)
IF COL_LENGTH('dbo.coupons', 'assigned_user_id') IS NULL
    ALTER TABLE dbo.[coupons] ADD [assigned_user_id] INT NULL;
GO
IF COL_LENGTH('dbo.coupons', 'source_complaint_id') IS NULL
    ALTER TABLE dbo.[coupons] ADD [source_complaint_id] INT NULL;
GO
-- Tien mat khach dua & tien thoi lai
IF COL_LENGTH('dbo.booking_payments', 'cash_received') IS NULL
    ALTER TABLE dbo.[booking_payments] ADD [cash_received] DECIMAL(18,2) NULL;
GO
IF COL_LENGTH('dbo.booking_payments', 'change_amount') IS NULL
    ALTER TABLE dbo.[booking_payments] ADD [change_amount] DECIMAL(18,2) NULL;
GO
