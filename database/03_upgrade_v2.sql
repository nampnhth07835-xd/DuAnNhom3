-- ============================================================================
-- ROMANTIC DINING STORE — V2 UPGRADE MIGRATION (IDEMPOTENT)
-- 1. Hop nhat vai tro nhan vien ve STAFF (xoa RECEPTIONIST, SERVICE_STAFF, DECOR_STAFF, CHEF, CASHIER, EVENT_COORDINATOR)
-- 2. Cho phep bookings.slot_id NULL de ho tro dat gio tu do + them service_completed
-- 3. Bo sung constraint thanh toan cho phep QR + CASH
-- 4. Khoi phuc / gan coupons boi hoan theo assigned_user_id + source_complaint_id
-- 5. Dong bo du lieu start_time, end_time, table_type va du lieu mau Tang 2 cho so do 2D SVG
-- ============================================================================
USE [RomanticDiningStore];
GO

-- 1. Dam bao role STAFF ton tai va chuyen toan bo nhan vien cu sang STAFF
IF NOT EXISTS (SELECT 1 FROM dbo.[roles] WHERE [role_code] = 'STAFF')
BEGIN
    INSERT INTO dbo.[roles] ([role_code], [role_name], [description])
    VALUES ('STAFF', N'Nhân viên', N'Nhân viên lễ tân check-in tại quầy, phục vụ bàn, sự kiện và thu ngân');
END
GO

DECLARE @staffRoleId INT = (SELECT TOP 1 [role_id] FROM dbo.[roles] WHERE [role_code] = 'STAFF');
DECLARE @adminRoleId INT = (SELECT TOP 1 [role_id] FROM dbo.[roles] WHERE [role_code] = 'ADMIN');

-- Chuyen cac user thuoc nhom vai tro nhan vien cu sang STAFF (neu chua co ADMIN hoac STAFF)
INSERT INTO dbo.[user_roles] ([user_id], [role_id])
SELECT DISTINCT ur.[user_id], @staffRoleId
FROM dbo.[user_roles] ur
INNER JOIN dbo.[roles] r ON ur.[role_id] = r.[role_id]
WHERE r.[role_code] IN ('RECEPTIONIST', 'SERVICE_STAFF', 'DECOR_STAFF', 'CHEF', 'CASHIER', 'EVENT_COORDINATOR')
  AND NOT EXISTS (
      SELECT 1 FROM dbo.[user_roles] ur2
      WHERE ur2.[user_id] = ur.[user_id]
        AND ur2.[role_id] IN (@staffRoleId, @adminRoleId)
  );

-- Xoa lien ket va vai tro cu da gop
DELETE ur
FROM dbo.[user_roles] ur
INNER JOIN dbo.[roles] r ON ur.[role_id] = r.[role_id]
WHERE r.[role_code] IN ('RECEPTIONIST', 'SERVICE_STAFF', 'DECOR_STAFF', 'CHEF', 'CASHIER', 'EVENT_COORDINATOR');

DELETE FROM dbo.[roles]
WHERE [role_code] IN ('RECEPTIONIST', 'SERVICE_STAFF', 'DECOR_STAFF', 'CHEF', 'CASHIER', 'EVENT_COORDINATOR');
GO

-- 2. Cap nhat bang bookings: slot_id NULL cho khung gio tu do + service_completed + backfill gio cu
IF EXISTS (
    SELECT 1 FROM sys.columns
    WHERE object_id = OBJECT_ID('dbo.bookings') AND name = 'slot_id' AND is_nullable = 0
)
BEGIN
    ALTER TABLE dbo.[bookings] ALTER COLUMN [slot_id] INT NULL;
END
GO

IF COL_LENGTH('dbo.bookings', 'service_completed') IS NULL
BEGIN
    ALTER TABLE dbo.[bookings] ADD [service_completed] BIT NOT NULL CONSTRAINT DF_rds_bookings_svc_done DEFAULT 0;
END
GO

IF COL_LENGTH('dbo.bookings', 'service_completed_at') IS NULL
BEGIN
    ALTER TABLE dbo.[bookings] ADD [service_completed_at] DATETIME2 NULL;
END
GO

UPDATE b
SET b.[start_time] = ISNULL(b.[start_time], ts.[start_time]),
    b.[end_time] = ISNULL(b.[end_time], ts.[end_time])
FROM dbo.[bookings] b
INNER JOIN dbo.[time_slots] ts ON b.[slot_id] = ts.[slot_id]
WHERE b.[start_time] IS NULL OR b.[end_time] IS NULL;
GO

-- 3. Mo rong CHECK constraint cho booking_payments.payment_method de ho tro QR + CASH + legacy
DECLARE @pmCheckSql NVARCHAR(MAX) = N'';
SELECT @pmCheckSql = @pmCheckSql + N'ALTER TABLE dbo.[booking_payments] DROP CONSTRAINT [' + cc.name + N'];' + CHAR(10)
FROM sys.check_constraints cc
INNER JOIN sys.columns c ON cc.parent_object_id = c.object_id AND cc.parent_column_id = c.column_id
WHERE cc.parent_object_id = OBJECT_ID('dbo.booking_payments') AND c.name = 'payment_method';

IF LEN(@pmCheckSql) > 0
    EXEC sp_executesql @pmCheckSql;
GO

IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = 'CK_booking_payments_method_v2')
BEGIN
    ALTER TABLE dbo.[booking_payments] WITH CHECK ADD CONSTRAINT CK_booking_payments_method_v2
        CHECK ([payment_method] IN ('CASH', 'QR', 'VNPAY', 'MOMO', 'ZALOPAY', 'CREDIT_CARD'));
END
GO

-- 4. Dam bao FK coupons.assigned_user_id & backfill voucher boi hoan cho khach hang
IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_coupons_assigned_user')
BEGIN
    ALTER TABLE dbo.[coupons] WITH CHECK ADD CONSTRAINT FK_coupons_assigned_user
        FOREIGN KEY ([assigned_user_id]) REFERENCES dbo.[users]([user_id]);
END
GO

-- Gan lai cac ma da ton tai trung voucher_code
UPDATE c
SET c.[assigned_user_id] = COALESCE(c.[assigned_user_id], comp.[user_id]),
    c.[source_complaint_id] = COALESCE(c.[source_complaint_id], cc.[complaint_id])
FROM dbo.[coupons] c
INNER JOIN dbo.[complaint_compensations] cc ON UPPER(LTRIM(RTRIM(c.[code]))) = UPPER(LTRIM(RTRIM(cc.[voucher_code])))
INNER JOIN dbo.[customer_complaints] comp ON cc.[complaint_id] = comp.[complaint_id]
WHERE cc.[voucher_code] IS NOT NULL AND LTRIM(RTRIM(cc.[voucher_code])) <> '';
GO

-- Tao ban ghi coupon neu complaint_compensations VOUCHER chua co trong [coupons]
INSERT INTO dbo.[coupons] (
    [code], [discount_type], [discount_value], [min_order_value],
    [start_date], [end_date], [usage_limit], [assigned_user_id], [source_complaint_id]
)
SELECT
    UPPER(LTRIM(RTRIM(cc.[voucher_code]))),
    'FIXED',
    CASE WHEN ISNULL(cc.[amount], 0) > 0 THEN cc.[amount] ELSE 100000 END,
    0,
    DATEADD(DAY, -1, GETDATE()),
    DATEADD(DAY, 90, GETDATE()),
    1,
    comp.[user_id],
    cc.[complaint_id]
FROM dbo.[complaint_compensations] cc
INNER JOIN dbo.[customer_complaints] comp ON cc.[complaint_id] = comp.[complaint_id]
WHERE cc.[compensation_type] = 'VOUCHER'
  AND cc.[voucher_code] IS NOT NULL
  AND LTRIM(RTRIM(cc.[voucher_code])) <> ''
  AND NOT EXISTS (
      SELECT 1 FROM dbo.[coupons] c
      WHERE UPPER(LTRIM(RTRIM(c.[code]))) = UPPER(LTRIM(RTRIM(cc.[voucher_code])))
  );
GO

-- 5. Chuan hoa table_type va ho tro so do nhieu tang (Tang 1 & Tang 2 cho nha hang 1)
UPDATE dbo.[tables]
SET [table_type] = CASE
    WHEN [capacity] >= 6 THEN 'SIX_PLUS'
    WHEN [capacity] >= 4 THEN 'FOUR_SEAT'
    ELSE 'TWO_SEAT'
END;
GO

UPDATE dbo.[restaurant_areas]
SET [floor_number] = 2,
    [floor_name] = N'Tầng 2'
WHERE [area_id] = 7 AND [restaurant_id] = 1;
GO

IF EXISTS (SELECT 1 FROM dbo.[restaurant_areas] WHERE [area_id] = 7 AND [restaurant_id] = 1)
   AND NOT EXISTS (SELECT 1 FROM dbo.[tables] WHERE [area_id] = 7 AND [restaurant_id] = 1)
BEGIN
    INSERT INTO dbo.[tables] (
        [area_id], [table_number], [capacity], [is_window_side], [has_city_view],
        [has_curtain_divider], [is_quiet_zone], [surcharge], [status], [restaurant_id],
        [pos_x], [pos_y], [width], [height], [rotation], [shape_type], [view_description],
        [floor_number], [table_type]
    ) VALUES
    (7, 'T201', 4, 1, 1, 1, 1, 250000, N'AVAILABLE', 1, 180, 180, 88, 72, 0, 'RECTANGLE', N'Tầng 2 view thành phố cho 4 người', 2, 'FOUR_SEAT'),
    (7, 'T202', 6, 1, 1, 1, 1, 450000, N'AVAILABLE', 1, 360, 180, 118, 82, 0, 'RECTANGLE', N'Bàn tiệc nhóm 6+ riêng tư Tầng 2', 2, 'SIX_PLUS');
END
GO

-- 6. Bo sung tham so he thong mac dinh con thieu
IF NOT EXISTS (SELECT 1 FROM dbo.[system_parameters] WHERE [param_key] = 'open_time')
    INSERT INTO dbo.[system_parameters] ([param_key], [param_value], [param_group], [label], [value_type])
    VALUES ('open_time', '10:00', N'Đặt bàn & Thời gian', N'Giờ mở cửa nhận đặt bàn (HH:mm)', 'STRING');

IF NOT EXISTS (SELECT 1 FROM dbo.[system_parameters] WHERE [param_key] = 'close_time')
    INSERT INTO dbo.[system_parameters] ([param_key], [param_value], [param_group], [label], [value_type])
    VALUES ('close_time', '23:00', N'Đặt bàn & Thời gian', N'Giờ đóng cửa nhà hàng (HH:mm)', 'STRING');

IF NOT EXISTS (SELECT 1 FROM dbo.[system_parameters] WHERE [param_key] = 'default_stay_hours')
    INSERT INTO dbo.[system_parameters] ([param_key], [param_value], [param_group], [label], [value_type])
    VALUES ('default_stay_hours', '2', N'Đặt bàn & Thời gian', N'Thời lượng giữ bàn mặc định (giờ)', 'NUMBER');
GO

PRINT N'Migration V2 hoan tat thanh cong!';
GO
