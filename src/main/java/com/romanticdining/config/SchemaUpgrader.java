package com.romanticdining.config;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import java.sql.Connection;
import java.sql.SQLException;
import java.sql.Statement;

/**
 * Tu dong bo sung cac cot CSDL can cho luong dat ban moi khi khoi dong ung dung
 * (giong file database/04_booking_flow_upgrade.sql). Chay nhieu lan van an toan.
 */
public final class SchemaUpgrader {

    private static final Logger LOGGER = LoggerFactory.getLogger(SchemaUpgrader.class);

    private static final String[] STATEMENTS = {
            // Xoa mem khung gio da tung co don (giu lich su don cu, an khoi danh sach chon gio)
            "IF COL_LENGTH('dbo.time_slots', 'is_deleted') IS NULL ALTER TABLE dbo.[time_slots] ADD [is_deleted] BIT NOT NULL CONSTRAINT [DF_time_slots_is_deleted] DEFAULT 0",
            "IF COL_LENGTH('dbo.couple_combos', 'is_deleted') IS NULL ALTER TABLE dbo.[couple_combos] ADD [is_deleted] BIT NOT NULL CONSTRAINT [DF_couple_combos_is_deleted] DEFAULT 0",
            // Lich dong / mo tung khung gio theo ngay (Admin > Khung gio > lich phuc vu). Thieu bang nay thi luu lich bi loi.
            """
            IF OBJECT_ID('dbo.slot_date_schedules', 'U') IS NULL
            CREATE TABLE dbo.[slot_date_schedules] (
                [schedule_id] INT IDENTITY(1,1) PRIMARY KEY,
                [restaurant_id] INT NOT NULL,
                [slot_id] INT NOT NULL,
                [schedule_date] DATE NOT NULL,
                [is_open] BIT NOT NULL CONSTRAINT [DF_slot_date_schedules_open] DEFAULT 1,
                CONSTRAINT [UQ_slot_date_schedules] UNIQUE ([restaurant_id], [slot_id], [schedule_date])
            )
            """,
            // Ban sao anh / video tai len: o dia chi nam tren may chay Tomcat, CSDL thi dung chung -> may khac / ban deploy moi van doc duoc
            """
            IF OBJECT_ID('dbo.uploaded_files', 'U') IS NULL
            CREATE TABLE dbo.[uploaded_files] (
                [file_path] NVARCHAR(300) NOT NULL PRIMARY KEY,
                [content_type] NVARCHAR(100) NULL,
                [data] VARBINARY(MAX) NOT NULL,
                [created_at] DATETIME2 NOT NULL CONSTRAINT [DF_uploaded_files_created] DEFAULT SYSDATETIME()
            )
            """,
            // Gio den khach tu chon (khong co dinh theo ca) + gio ket thuc du kien
            "IF COL_LENGTH('dbo.bookings', 'start_time') IS NULL ALTER TABLE dbo.[bookings] ADD [start_time] TIME NULL",
            "IF COL_LENGTH('dbo.bookings', 'end_time') IS NULL ALTER TABLE dbo.[bookings] ADD [end_time] TIME NULL",
            // Han chuyen khoan tien coc (10 phut), qua han he thong tu huy don va tra ban
            "IF COL_LENGTH('dbo.bookings', 'payment_deadline') IS NULL ALTER TABLE dbo.[bookings] ADD [payment_deadline] DATETIME2 NULL",
            // Thoi gian dung bua thuc te: gio khach ngoi vao ban / roi ban + phu phi ngoi qua gio da dat (da cong vao phu thu ban)
            "IF COL_LENGTH('dbo.bookings', 'checked_in_at') IS NULL ALTER TABLE dbo.[bookings] ADD [checked_in_at] DATETIME2 NULL",
            "IF COL_LENGTH('dbo.bookings', 'checked_out_at') IS NULL ALTER TABLE dbo.[bookings] ADD [checked_out_at] DATETIME2 NULL",
            "IF COL_LENGTH('dbo.bookings', 'overtime_extra_fee') IS NULL ALTER TABLE dbo.[bookings] ADD [overtime_extra_fee] DECIMAL(18,2) NOT NULL CONSTRAINT [DF_bookings_overtime_extra_fee] DEFAULT 0",
            // Kenh dat ban: ONLINE (khach tu dat), WALK_IN (dat nhanh tai quay), ADMIN (quan ly dat ho)
            "IF COL_LENGTH('dbo.bookings', 'booking_channel') IS NULL ALTER TABLE dbo.[bookings] ADD [booking_channel] VARCHAR(20) NULL",
            // Voucher rieng cua khach (voucher boi thuong khieu nai)
            "IF COL_LENGTH('dbo.coupons', 'assigned_user_id') IS NULL ALTER TABLE dbo.[coupons] ADD [assigned_user_id] INT NULL",
            // Muc giam toi da cho ma giam theo % (NULL = khong gioi han)
            "IF COL_LENGTH('dbo.coupons', 'max_discount_amount') IS NULL ALTER TABLE dbo.[coupons] ADD [max_discount_amount] DECIMAL(18,2) NULL",
            // Admin bat / tat hieu luc ma giam gia (thay cho xoa)
            "IF COL_LENGTH('dbo.coupons', 'is_active') IS NULL ALTER TABLE dbo.[coupons] ADD [is_active] BIT NOT NULL CONSTRAINT [DF_coupons_is_active] DEFAULT 1",
            "IF COL_LENGTH('dbo.coupons', 'source_complaint_id') IS NULL ALTER TABLE dbo.[coupons] ADD [source_complaint_id] INT NULL",
            // Pham vi ap dung ma: NULL = tru vao tong hoa don (cot giu lai, khong xoa)
            "IF COL_LENGTH('dbo.coupons', 'applies_to') IS NULL ALTER TABLE dbo.[coupons] ADD [applies_to] VARCHAR(20) NULL",
            // Da bo kieu phieu "chi tru tien trang tri": phieu cu chuyen ve tru vao tong hoa don nhu voucher thuong
            "IF COL_LENGTH('dbo.coupons', 'applies_to') IS NOT NULL "
                    + "EXEC('UPDATE dbo.[coupons] SET [applies_to] = NULL WHERE [applies_to] = ''DECOR''')",
            // So lan toi da MOI TAI KHOAN duoc dung 1 ma (mac dinh 1)
            "IF COL_LENGTH('dbo.coupons', 'per_user_limit') IS NULL ALTER TABLE dbo.[coupons] ADD [per_user_limit] INT NOT NULL CONSTRAINT [DF_coupons_per_user_limit] DEFAULT 1",
            // Ma giam gia da ap cho don -> hoan lai luot dung khi don bi huy / tu huy do qua han coc
            "IF COL_LENGTH('dbo.bookings', 'applied_coupon_code') IS NULL ALTER TABLE dbo.[bookings] ADD [applied_coupon_code] VARCHAR(50) NULL",
            // Loai huy don (booking_status van la CANCELLED): CUSTOMER khach huy | RESTAURANT nha hang huy |
            // NO_SHOW khach khong den | DEPOSIT_EXPIRED het han dat coc | MERGED da gop vao don khac
            "IF COL_LENGTH('dbo.bookings', 'cancel_type') IS NULL ALTER TABLE dbo.[bookings] ADD [cancel_type] VARCHAR(30) NULL",
            "IF COL_LENGTH('dbo.bookings', 'cancelled_at') IS NULL ALTER TABLE dbo.[bookings] ADD [cancelled_at] DATETIME2 NULL",
            // Phan cong nhan su ket thuc khi don hoan tat (thanh toan du + dich vu xong)
            "IF COL_LENGTH('dbo.event_staff_assignments', 'completed_at') IS NULL ALTER TABLE dbo.[event_staff_assignments] ADD [completed_at] DATETIME2 NULL",
            """
            UPDATE a SET a.[completed_at] = COALESCE(b.[checked_out_at], SYSDATETIME())
            FROM dbo.[event_staff_assignments] a INNER JOIN dbo.[bookings] b ON b.[booking_id] = a.[booking_id]
            WHERE a.[completed_at] IS NULL AND b.[booking_status] = 'COMPLETED'
            """,
            // Don da huy truoc khi co cot cancel_type: suy ra loai tu nhat ky / phieu hoan (chay lai nhieu lan khong sao)
            """
            UPDATE b SET b.[cancel_type] = CASE
                    WHEN b.[merged_into_booking_id] IS NOT NULL THEN 'MERGED'
                    WHEN EXISTS (SELECT 1 FROM dbo.[event_progress_logs] l WHERE l.[booking_id] = b.[booking_id] AND l.[status_step] = N'NO_SHOW') THEN 'NO_SHOW'
                    WHEN EXISTS (SELECT 1 FROM dbo.[event_progress_logs] l WHERE l.[booking_id] = b.[booking_id] AND l.[note] LIKE N'%quá hạn chuyển khoản%') THEN 'DEPOSIT_EXPIRED'
                    WHEN EXISTS (SELECT 1 FROM dbo.[booking_refunds] r WHERE r.[booking_id] = b.[booking_id] AND r.[cancellation_reason] LIKE N'\\[Nhà hàng hủy%' ESCAPE '\\') THEN 'RESTAURANT'
                    ELSE 'CUSTOMER' END,
                b.[cancelled_at] = COALESCE(b.[cancelled_at],
                    (SELECT MAX(l.[logged_at]) FROM dbo.[event_progress_logs] l WHERE l.[booking_id] = b.[booking_id] AND l.[status_step] IN (N'CANCELLED', N'NO_SHOW')))
            FROM dbo.[bookings] b
            WHERE b.[booking_status] = 'CANCELLED' AND b.[cancel_type] IS NULL
            """,
            // Ghi nhan khach dua tien mat & tien thoi lai tren tung giao dich + nhan vien thu tien
            "IF COL_LENGTH('dbo.booking_payments', 'cash_received') IS NULL ALTER TABLE dbo.[booking_payments] ADD [cash_received] DECIMAL(18,2) NULL",
            "IF COL_LENGTH('dbo.booking_payments', 'change_amount') IS NULL ALTER TABLE dbo.[booking_payments] ADD [change_amount] DECIMAL(18,2) NULL",
            "IF COL_LENGTH('dbo.booking_payments', 'collected_by_staff_id') IS NULL ALTER TABLE dbo.[booking_payments] ADD [collected_by_staff_id] INT NULL",
            // So do nhieu tang: moi khu vuc / tuong thuoc 1 tang
            "IF COL_LENGTH('dbo.restaurant_areas', 'floor_number') IS NULL ALTER TABLE dbo.[restaurant_areas] ADD [floor_number] INT NOT NULL CONSTRAINT DF_rds_area_floor DEFAULT 1",
            "IF COL_LENGTH('dbo.restaurant_areas', 'floor_name') IS NULL ALTER TABLE dbo.[restaurant_areas] ADD [floor_name] NVARCHAR(50) NULL",
            "IF OBJECT_ID('dbo.floor_plan_walls', 'U') IS NOT NULL AND COL_LENGTH('dbo.floor_plan_walls', 'floor_number') IS NULL ALTER TABLE dbo.[floor_plan_walls] ADD [floor_number] INT NOT NULL CONSTRAINT DF_rds_wall_floor DEFAULT 1",
            // Gop / tach ban
            "IF COL_LENGTH('dbo.bookings', 'merged_into_booking_id') IS NULL ALTER TABLE dbo.[bookings] ADD [merged_into_booking_id] INT NULL",
            "IF COL_LENGTH('dbo.bookings', 'split_from_booking_id') IS NULL ALTER TABLE dbo.[bookings] ADD [split_from_booking_id] INT NULL",
            """
            IF OBJECT_ID('dbo.booking_extra_tables', 'U') IS NULL
            CREATE TABLE dbo.[booking_extra_tables] (
                [id] INT IDENTITY(1,1) PRIMARY KEY,
                [booking_id] INT NOT NULL,
                [table_id] INT NOT NULL,
                [surcharge] DECIMAL(18,2) NOT NULL DEFAULT 0,
                [source_booking_id] INT NULL,
                [added_at] DATETIME2 NOT NULL DEFAULT SYSDATETIME()
            )
            """,
            // Tham so he thong (Admin chinh sua tai /admin/parameters)
            """
            IF OBJECT_ID('dbo.system_parameters', 'U') IS NULL
            CREATE TABLE dbo.[system_parameters] (
                [param_key] VARCHAR(80) NOT NULL PRIMARY KEY,
                [param_value] NVARCHAR(500) NULL,
                [param_group] NVARCHAR(100) NULL,
                [label] NVARCHAR(255) NULL,
                [value_type] VARCHAR(20) NOT NULL DEFAULT 'STRING',
                [updated_at] DATETIME2 NULL
            )
            """,
            "IF COL_LENGTH('dbo.system_parameters', 'updated_at') IS NULL ALTER TABLE dbo.[system_parameters] ADD [updated_at] DATETIME2 NULL",
            // ---- Module "son" (Hibernate): banh thiet ke rieng & phan hoi danh gia ----
            "IF COL_LENGTH('dbo.booking_cake_orders', 'cake_color') IS NULL ALTER TABLE dbo.[booking_cake_orders] ADD [cake_color] NVARCHAR(50) NULL",
            "IF COL_LENGTH('dbo.booking_cake_orders', 'serving_time') IS NULL ALTER TABLE dbo.[booking_cake_orders] ADD [serving_time] TIME NULL",
            "IF COL_LENGTH('dbo.booking_cake_orders', 'custom_flavor') IS NULL ALTER TABLE dbo.[booking_cake_orders] ADD [custom_flavor] NVARCHAR(50) NULL",
            "IF COL_LENGTH('dbo.booking_cake_orders', 'custom_size') IS NULL ALTER TABLE dbo.[booking_cake_orders] ADD [custom_size] NVARCHAR(50) NULL",
            "IF COL_LENGTH('dbo.booking_cake_orders', 'design_confirmed') IS NULL ALTER TABLE dbo.[booking_cake_orders] ADD [design_confirmed] BIT NOT NULL CONSTRAINT [DF_booking_cake_orders_design_confirmed] DEFAULT 0",
            "IF COL_LENGTH('dbo.booking_reviews', 'is_responded') IS NULL ALTER TABLE dbo.[booking_reviews] ADD [is_responded] BIT NOT NULL CONSTRAINT [DF_booking_reviews_is_responded] DEFAULT 0",
            "IF COL_LENGTH('dbo.booking_reviews', 'review_response') IS NULL ALTER TABLE dbo.[booking_reviews] ADD [review_response] NVARCHAR(MAX) NULL",
            "IF COL_LENGTH('dbo.booking_reviews', 'responded_at') IS NULL ALTER TABLE dbo.[booking_reviews] ADD [responded_at] DATETIME2 NULL",
            // ---- Dong bo "Da len" tai ban voi cac trang dich vu: loai dich vu cua hang muc & trang thai xac nhan qua tang ----
            "IF COL_LENGTH('dbo.event_prep_checklists', 'service_type') IS NULL ALTER TABLE dbo.[event_prep_checklists] ADD [service_type] VARCHAR(20) NULL",
            "IF COL_LENGTH('dbo.booking_gift_orders', 'is_confirmed') IS NULL ALTER TABLE dbo.[booking_gift_orders] ADD [is_confirmed] BIT NOT NULL CONSTRAINT [DF_booking_gift_orders_is_confirmed] DEFAULT 0",
            "IF COL_LENGTH('dbo.booking_gift_orders', 'confirmed_at') IS NULL ALTER TABLE dbo.[booking_gift_orders] ADD [confirmed_at] DATETIME2 NULL",
            // Hang muc cu (truoc khi co cot service_type): gan loai dich vu theo ten do he thong tu sinh (chay lai nhieu lan khong sao)
            """
            UPDATE dbo.[event_prep_checklists]
            SET [service_type] = CASE
                    WHEN [item_name] LIKE N'Hoàn tất trang trí%' THEN 'DECOR'
                    WHEN [item_name] LIKE N'Bếp xác nhận thực đơn%' THEN 'MENU'
                    WHEN [item_name] LIKE N'Kiểm tra âm thanh%' THEN 'SURPRISE'
                    WHEN [item_name] LIKE N'Chuẩn bị hoa tươi%' THEN 'GIFT'
                    WHEN [item_name] LIKE N'Chuẩn bị bánh%' THEN 'CAKE' END
            WHERE [service_type] IS NULL
              AND ([item_name] LIKE N'Hoàn tất trang trí%' OR [item_name] LIKE N'Bếp xác nhận thực đơn%'
                   OR [item_name] LIKE N'Kiểm tra âm thanh%' OR [item_name] LIKE N'Chuẩn bị hoa tươi%' OR [item_name] LIKE N'Chuẩn bị bánh%')
            """,
            // Khach tuy chinh banh / qua co san: yeu cau them, co bo hoa, tong mau
            "IF COL_LENGTH('dbo.booking_cake_orders', 'special_request') IS NULL ALTER TABLE dbo.[booking_cake_orders] ADD [special_request] NVARCHAR(500) NULL",
            "IF COL_LENGTH('dbo.booking_gift_orders', 'gift_size') IS NULL ALTER TABLE dbo.[booking_gift_orders] ADD [gift_size] NVARCHAR(30) NULL",
            "IF COL_LENGTH('dbo.booking_gift_orders', 'color_tone') IS NULL ALTER TABLE dbo.[booking_gift_orders] ADD [color_tone] NVARCHAR(50) NULL",
            "IF COL_LENGTH('dbo.booking_gift_orders', 'special_request') IS NULL ALTER TABLE dbo.[booking_gift_orders] ADD [special_request] NVARCHAR(500) NULL",
            "IF COL_LENGTH('dbo.bookings', 'link_type') IS NULL ALTER TABLE dbo.[bookings] ADD [link_type] VARCHAR(20) NULL",
            // Quan ly khong gian moi (thay so do 2D SVG): anh khu vuc, trang thai dang don ban, gio check-in thuc te
            "IF COL_LENGTH('dbo.restaurant_areas', 'cover_image_url') IS NULL ALTER TABLE dbo.[restaurant_areas] ADD [cover_image_url] NVARCHAR(500) NULL",
            "IF COL_LENGTH('dbo.tables', 'cleaning_until') IS NULL ALTER TABLE dbo.[tables] ADD [cleaning_until] DATETIME2 NULL",
            "IF COL_LENGTH('dbo.bookings', 'actual_checkin_at') IS NULL ALTER TABLE dbo.[bookings] ADD [actual_checkin_at] DATETIME2 NULL",
            // ---- Phase A: QR tai ban + chuong thong bao cho nhan vien ----
            // Ma QR rieng cua luot ngoi: sinh khi don chuyen ARRIVED, chi hop le khi don con ARRIVED
            "IF COL_LENGTH('dbo.bookings', 'table_qr_token') IS NULL ALTER TABLE dbo.[bookings] ADD [table_qr_token] VARCHAR(64) NULL",
            // Chi muc THUONG (khong loc): chi muc co WHERE bat moi lenh UPDATE bookings phai bat QUOTED_IDENTIFIER,
            // de lam hong cac cong cu / thu tuc cu chay voi QUOTED_IDENTIFIER OFF. Token ngau nhien 160 bit -> khong can UNIQUE.
            """
            IF EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UX_bookings_table_qr_token' AND object_id = OBJECT_ID('dbo.bookings'))
            DROP INDEX [UX_bookings_table_qr_token] ON dbo.[bookings]
            """,
            """
            IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_bookings_table_qr_token' AND object_id = OBJECT_ID('dbo.bookings'))
               AND COL_LENGTH('dbo.bookings', 'table_qr_token') IS NOT NULL
            EXEC('CREATE INDEX [IX_bookings_table_qr_token] ON dbo.[bookings]([table_qr_token])')
            """,
            // Yeu cau khach gui tu QR tai ban: goi them mon (ORDER_ITEM), goi nhan vien (CALL_STAFF), thanh toan (PAYMENT)
            """
            IF OBJECT_ID('dbo.table_qr_requests', 'U') IS NULL
            CREATE TABLE dbo.[table_qr_requests] (
                [request_id] INT IDENTITY(1,1) PRIMARY KEY,
                [booking_id] INT NOT NULL,
                [table_id] INT NULL,
                [request_type] VARCHAR(20) NOT NULL,
                [item_id] INT NULL,
                [quantity] INT NULL,
                [note] NVARCHAR(500) NULL,
                [status] VARCHAR(20) NOT NULL CONSTRAINT [DF_table_qr_requests_status] DEFAULT 'WAIT_CONFIRM',
                [created_at] DATETIME2 NOT NULL CONSTRAINT [DF_table_qr_requests_created] DEFAULT SYSDATETIME(),
                [handled_by] INT NULL,
                [handled_at] DATETIME2 NULL
            )
            """,
            // Thong bao tren chuong (Admin + Nhan vien dung chung)
            """
            IF OBJECT_ID('dbo.staff_notifications', 'U') IS NULL
            CREATE TABLE dbo.[staff_notifications] (
                [notification_id] INT IDENTITY(1,1) PRIMARY KEY,
                [booking_id] INT NULL,
                [table_number] VARCHAR(20) NULL,
                [title] NVARCHAR(200) NOT NULL,
                [message] NVARCHAR(500) NULL,
                [type] VARCHAR(30) NOT NULL,
                [is_read] BIT NOT NULL CONSTRAINT [DF_staff_notifications_read] DEFAULT 0,
                [created_at] DATETIME2 NOT NULL CONSTRAINT [DF_staff_notifications_created] DEFAULT SYSDATETIME()
            )
            """,
            // Duong dan rieng cho thong bao khong gan voi don (VD: tin nhan chat -> /chat?c=..)
            "IF COL_LENGTH('dbo.staff_notifications', 'link_path') IS NULL ALTER TABLE dbo.[staff_notifications] ADD [link_path] NVARCHAR(300) NULL",
            // Thong bao gui rieng cho 1 nhan su cu the (VD: phan cong su kien); NULL = thong bao chung toan quan
            "IF COL_LENGTH('dbo.staff_notifications', 'target_staff_id') IS NULL ALTER TABLE dbo.[staff_notifications] ADD [target_staff_id] INT NULL",
            // Kho voucher khach tu nhap ma luu ve tai khoan
            """
            IF OBJECT_ID('dbo.user_claimed_vouchers', 'U') IS NULL
            CREATE TABLE dbo.[user_claimed_vouchers] (
                [user_id] INT NOT NULL,
                [coupon_id] INT NOT NULL,
                [claimed_at] DATETIME2 NOT NULL CONSTRAINT [DF_user_claimed_vouchers_at] DEFAULT SYSDATETIME(),
                CONSTRAINT [PK_user_claimed_vouchers] PRIMARY KEY ([user_id], [coupon_id])
            )
            """,
            // ---- Phase B: hang cho (waitlist) ----
            """
            IF OBJECT_ID('dbo.waitlist_entries', 'U') IS NULL
            CREATE TABLE dbo.[waitlist_entries] (
                [waitlist_id] INT IDENTITY(1,1) PRIMARY KEY,
                [ticket_code] VARCHAR(10) NOT NULL,
                [customer_name] NVARCHAR(150) NOT NULL,
                [phone_number] VARCHAR(20) NULL,
                [guest_count] INT NOT NULL CONSTRAINT [DF_waitlist_guest] DEFAULT 2,
                [priority_booking_id] INT NULL,
                [is_priority] BIT NOT NULL CONSTRAINT [DF_waitlist_priority] DEFAULT 0,
                [status] VARCHAR(20) NOT NULL CONSTRAINT [DF_waitlist_status] DEFAULT 'WAITING',
                [assigned_table_id] INT NULL,
                [call_count] INT NOT NULL CONSTRAINT [DF_waitlist_calls] DEFAULT 0,
                [note] NVARCHAR(500) NULL,
                [created_at] DATETIME2 NOT NULL CONSTRAINT [DF_waitlist_created] DEFAULT SYSDATETIME(),
                [updated_at] DATETIME2 NULL
            )
            """,
            // Don duoc tao khi xep khach trong hang cho vao ban (walk-in moi hoac don uu tien da dat)
            "IF COL_LENGTH('dbo.waitlist_entries', 'seated_booking_id') IS NULL ALTER TABLE dbo.[waitlist_entries] ADD [seated_booking_id] INT NULL",
            // Khach den quan muon ngoi dung 1 ban dang ban: cho ban do, ban trong thi bao nhan vien (1 lan)
            "IF COL_LENGTH('dbo.waitlist_entries', 'wanted_table_id') IS NULL ALTER TABLE dbo.[waitlist_entries] ADD [wanted_table_id] INT NULL",
            "IF COL_LENGTH('dbo.waitlist_entries', 'wanted_notified_at') IS NULL ALTER TABLE dbo.[waitlist_entries] ADD [wanted_notified_at] DATETIME2 NULL",
            // Ma QR rieng cua phieu cho: khach quet de goi mon truoc trong luc cho ban
            "IF COL_LENGTH('dbo.waitlist_entries', 'order_token') IS NULL ALTER TABLE dbo.[waitlist_entries] ADD [order_token] VARCHAR(40) NULL",
            """
            IF OBJECT_ID('dbo.waitlist_preorder_items', 'U') IS NULL
            CREATE TABLE dbo.[waitlist_preorder_items] (
                [preorder_item_id] INT IDENTITY(1,1) PRIMARY KEY,
                [waitlist_id] INT NOT NULL,
                [item_id] INT NOT NULL,
                [quantity] INT NOT NULL,
                [created_at] DATETIME2 NOT NULL CONSTRAINT [DF_wl_preorder_created] DEFAULT SYSDATETIME()
            )
            """,
            // ---- Phase C: nhac lich truoc gio hen + chat ----
            "IF COL_LENGTH('dbo.bookings', 'reminder_sent_at') IS NULL ALTER TABLE dbo.[bookings] ADD [reminder_sent_at] DATETIME2 NULL",
            // ---- Doi mon trong combo: phu thu chenh lech (moi phan) + mon goc cua combo de kiem tra / doi lai ----
            "IF COL_LENGTH('dbo.booking_menu_item_details', 'swap_surcharge') IS NULL "
                    + "ALTER TABLE dbo.[booking_menu_item_details] ADD [swap_surcharge] DECIMAL(12,2) NOT NULL "
                    + "CONSTRAINT [DF_bmid_swap_surcharge] DEFAULT 0",
            "IF COL_LENGTH('dbo.booking_menu_item_details', 'original_item_id') IS NULL "
                    + "ALTER TABLE dbo.[booking_menu_item_details] ADD [original_item_id] INT NULL",
            // Combo goi them tai ban: mon cua combo ghi nguon COMBO_EXTRA, dong dau lo mang ca gia lo (combo_line_amount)
            "IF COL_LENGTH('dbo.booking_menu_item_details', 'extra_combo_id') IS NULL ALTER TABLE dbo.[booking_menu_item_details] ADD [extra_combo_id] INT NULL",
            "IF COL_LENGTH('dbo.booking_menu_item_details', 'extra_combo_batch') IS NULL ALTER TABLE dbo.[booking_menu_item_details] ADD [extra_combo_batch] INT NULL",
            "IF COL_LENGTH('dbo.booking_menu_item_details', 'combo_line_amount') IS NULL ALTER TABLE dbo.[booking_menu_item_details] ADD [combo_line_amount] DECIMAL(18,2) NULL",
            "IF COL_LENGTH('dbo.booking_menu_item_details', 'option_note') IS NULL "
                    + "ALTER TABLE dbo.[booking_menu_item_details] ADD [option_note] NVARCHAR(200) NULL",
            """
            IF OBJECT_ID('dbo.chat_conversations', 'U') IS NULL
            CREATE TABLE dbo.[chat_conversations] (
                [conversation_id] INT IDENTITY(1,1) PRIMARY KEY,
                [customer_id] INT NULL,
                [guest_token] VARCHAR(64) NULL,
                [guest_name] NVARCHAR(150) NULL,
                [mode] VARCHAR(10) NOT NULL CONSTRAINT [DF_chat_conv_mode] DEFAULT 'BOT',
                [status] VARCHAR(10) NOT NULL CONSTRAINT [DF_chat_conv_status] DEFAULT 'OPEN',
                [updated_at] DATETIME2 NOT NULL CONSTRAINT [DF_chat_conv_updated] DEFAULT SYSDATETIME()
            )
            """,
            """
            IF OBJECT_ID('dbo.chat_messages', 'U') IS NULL
            CREATE TABLE dbo.[chat_messages] (
                [message_id] INT IDENTITY(1,1) PRIMARY KEY,
                [conversation_id] INT NOT NULL,
                [sender_type] VARCHAR(10) NOT NULL,
                [sender_name] NVARCHAR(150) NULL,
                [content] NVARCHAR(2000) NOT NULL,
                [created_at] DATETIME2 NOT NULL CONSTRAINT [DF_chat_msg_created] DEFAULT SYSDATETIME()
            )
            """,
            // Tin nhan cua khach ma nhan vien chua doc (dem tren muc "Tin nhan")
            "IF COL_LENGTH('dbo.chat_conversations', 'staff_unread') IS NULL ALTER TABLE dbo.[chat_conversations] ADD [staff_unread] INT NOT NULL CONSTRAINT [DF_chat_conv_unread] DEFAULT 0",
            // UNIQUE thuong tren users.phone_number chi cho 1 dong NULL -> khach thu 2 dang ky Google (khong co SDT) bi loi trung khoa.
            // Doi sang chi muc duy nhat co loc: SDT van khong trung, nhung nhieu tai khoan duoc bo trong SDT.
            """
            DECLARE @uq SYSNAME = (SELECT TOP 1 kc.[name] FROM sys.key_constraints kc
                JOIN sys.index_columns ic ON ic.[object_id] = kc.[parent_object_id] AND ic.[index_id] = kc.[unique_index_id]
                JOIN sys.columns c ON c.[object_id] = ic.[object_id] AND c.[column_id] = ic.[column_id]
                WHERE kc.[parent_object_id] = OBJECT_ID('dbo.users') AND kc.[type] = 'UQ' AND c.[name] = 'phone_number'
                  AND (SELECT COUNT(*) FROM sys.index_columns x WHERE x.[object_id] = kc.[parent_object_id] AND x.[index_id] = kc.[unique_index_id]) = 1);
            IF @uq IS NOT NULL EXEC('ALTER TABLE dbo.[users] DROP CONSTRAINT [' + @uq + ']');
            IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE [object_id] = OBJECT_ID('dbo.users') AND [name] = 'UX_users_phone_number')
                CREATE UNIQUE INDEX [UX_users_phone_number] ON dbo.[users]([phone_number]) WHERE [phone_number] IS NOT NULL;
            """
    };

    private SchemaUpgrader() {}

    public static void run() {
        try (Connection conn = DBContext.getConnection(); Statement st = conn.createStatement()) {
            for (String sql : STATEMENTS) {
                try {
                    st.execute(sql);
                } catch (SQLException one) {
                    LOGGER.warn("Bo qua buoc nang cap CSDL: {}", one.getMessage());
                }
            }
            new com.romanticdining.dao.SystemParameterDAO().ensureDefaults();
            LOGGER.info("Schema upgrade (booking flow v4: floors, merge/split, parameters) checked.");
        } catch (SQLException ex) {
            LOGGER.warn("Khong the tu dong nang cap CSDL, vui long chay database/04_booking_flow_upgrade.sql: {}", ex.getMessage());
        }
    }
}
