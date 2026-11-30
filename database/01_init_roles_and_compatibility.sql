USE [RomanticDiningStore];
GO

IF NOT EXISTS (SELECT 1 FROM [roles] WHERE [role_code] = 'CUSTOMER')
    INSERT INTO [roles] ([role_code], [role_name], [description])
    VALUES ('CUSTOMER', N'Khách hàng', N'Khách hàng đặt bàn và sử dụng dịch vụ hẹn hò');

IF NOT EXISTS (SELECT 1 FROM [roles] WHERE [role_code] = 'CASHIER')
    INSERT INTO [roles] ([role_code], [role_name], [description])
    VALUES ('CASHIER', N'Thu ngân', N'Quản lý thanh toán, hóa đơn và hoàn cọc');

IF NOT EXISTS (SELECT 1 FROM [roles] WHERE [role_code] = 'EVENT_COORDINATOR')
    INSERT INTO [roles] ([role_code], [role_name], [description])
    VALUES ('EVENT_COORDINATOR', N'Điều phối sự kiện', N'Điều phối nhân sự, kịch bản bất ngờ và tiến độ chuẩn bị');
GO

IF NOT EXISTS (SELECT 1 FROM [users] WHERE [email] = N'customer@romantic.example')
BEGIN
    BEGIN TRANSACTION;
    INSERT INTO [users] ([email], [phone_number], [password_hash], [full_name], [dob], [status])
    VALUES (N'customer@romantic.example', '0909888777', N'hash_demo_customer', N'Nguyễn Minh Anh', '1999-02-14', 'ACTIVE');

    DECLARE @cust_id INT = SCOPE_IDENTITY();
    INSERT INTO [user_roles] ([user_id], [role_id])
    SELECT @cust_id, [role_id] FROM [roles] WHERE [role_code] = 'CUSTOMER';

    INSERT INTO [couple_anniversaries] ([user_id], [partner_name], [partner_dob], [anniversary_type], [anniversary_date], [notes])
    VALUES (@cust_id, N'Lê Gia Bảo', '1998-08-20', N'DATING_DATE', '2023-02-14', N'Kỷ niệm ngày yêu nhau');

    INSERT INTO [partner_preferences] ([user_id], [favorite_flower], [favorite_color], [favorite_music_genre], [favorite_cuisine], [allergies])
    VALUES (@cust_id, N'Hoa hồng đỏ', N'Đỏ rượu & Vàng champagne', N'Acoustic', N'Pháp', N'Không hải sản sống');
    COMMIT TRANSACTION;
END
GO
