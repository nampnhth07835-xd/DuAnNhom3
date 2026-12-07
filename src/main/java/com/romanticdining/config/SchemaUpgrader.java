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
            // Admin bat / tat hieu luc ma giam gia (thay cho xoa)
            "IF COL_LENGTH('dbo.coupons', 'is_active') IS NULL ALTER TABLE dbo.[coupons] ADD [is_active] BIT NOT NULL CONSTRAINT [DF_coupons_is_active] DEFAULT 1",
            "IF COL_LENGTH('dbo.coupons', 'source_complaint_id') IS NULL ALTER TABLE dbo.[coupons] ADD [source_complaint_id] INT NULL",
            // Ma giam gia da ap cho don -> hoan lai luot dung khi don bi huy / tu huy do qua han coc
            "IF COL_LENGTH('dbo.bookings', 'applied_coupon_code') IS NULL ALTER TABLE dbo.[bookings] ADD [applied_coupon_code] VARCHAR(50) NULL",
            // Ghi nhan khach dua tien mat & tien thoi lai tren tung giao dich
            "IF COL_LENGTH('dbo.booking_payments', 'cash_received') IS NULL ALTER TABLE dbo.[booking_payments] ADD [cash_received] DECIMAL(18,2) NULL",
            "IF COL_LENGTH('dbo.booking_payments', 'change_amount') IS NULL ALTER TABLE dbo.[booking_payments] ADD [change_amount] DECIMAL(18,2) NULL",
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
            "IF COL_LENGTH('dbo.system_parameters', 'updated_at') IS NULL ALTER TABLE dbo.[system_parameters] ADD [updated_at] DATETIME2 NULL"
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
