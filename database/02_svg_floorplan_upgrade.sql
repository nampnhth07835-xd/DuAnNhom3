-- ============================================================================
-- ROMANTIC DINING STORE — NÂNG CẤP SƠ ĐỒ KHÔNG GIAN 2D SVG (IDEMPOTENT)
-- Chạy trên database [RomanticDiningStore] sau khi đã chạy sqlduaan1.sql
-- ============================================================================
USE [RomanticDiningStore];
GO

-- 1. Hình dáng mặt bằng & đa giác ranh giới trên [restaurants]
IF COL_LENGTH('dbo.restaurants', 'floor_shape_preset') IS NULL
    ALTER TABLE dbo.[restaurants] ADD [floor_shape_preset] VARCHAR(30) NOT NULL CONSTRAINT DF_rds_rest_preset DEFAULT 'RECTANGLE';
IF COL_LENGTH('dbo.restaurants', 'floor_boundary_points') IS NULL
    ALTER TABLE dbo.[restaurants] ADD [floor_boundary_points] NVARCHAR(MAX) NULL;
GO

-- 2. Bảng tường, cửa, cửa sổ, sân khấu trên sơ đồ 2D SVG
IF OBJECT_ID('dbo.floor_plan_walls', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.[floor_plan_walls] (
        [wall_id] INT IDENTITY(1,1) PRIMARY KEY,
        [restaurant_id] INT NOT NULL FOREIGN KEY REFERENCES dbo.[restaurants]([restaurant_id]) ON DELETE CASCADE,
        [wall_type] VARCHAR(30) NOT NULL DEFAULT 'SOLID_WALL', -- SOLID_WALL, DOOR, WINDOW, STAGE
        [label] NVARCHAR(100) NULL,
        [pos_x] INT NOT NULL DEFAULT 100,
        [pos_y] INT NOT NULL DEFAULT 100,
        [width] INT NOT NULL DEFAULT 160,
        [height] INT NOT NULL DEFAULT 12,
        [rotation] INT NOT NULL DEFAULT 0,
        [color] VARCHAR(20) NOT NULL DEFAULT '#7B1E3B'
    );
END
GO

-- 3. Tọa độ, kích thước & màu nền trên [restaurant_areas]
IF COL_LENGTH('dbo.restaurant_areas', 'pos_x') IS NULL
    ALTER TABLE dbo.[restaurant_areas] ADD [pos_x] INT NOT NULL CONSTRAINT DF_rds_area_x DEFAULT 60;
IF COL_LENGTH('dbo.restaurant_areas', 'pos_y') IS NULL
    ALTER TABLE dbo.[restaurant_areas] ADD [pos_y] INT NOT NULL CONSTRAINT DF_rds_area_y DEFAULT 60;
IF COL_LENGTH('dbo.restaurant_areas', 'width') IS NULL
    ALTER TABLE dbo.[restaurant_areas] ADD [width] INT NOT NULL CONSTRAINT DF_rds_area_w DEFAULT 420;
IF COL_LENGTH('dbo.restaurant_areas', 'height') IS NULL
    ALTER TABLE dbo.[restaurant_areas] ADD [height] INT NOT NULL CONSTRAINT DF_rds_area_h DEFAULT 260;
IF COL_LENGTH('dbo.restaurant_areas', 'color_theme') IS NULL
    ALTER TABLE dbo.[restaurant_areas] ADD [color_theme] VARCHAR(20) NOT NULL CONSTRAINT DF_rds_area_color DEFAULT '#FCE4EC';
GO

-- 4. Tọa độ, kích thước, góc xoay, hình dáng & mô tả góc nhìn trên [tables]
IF COL_LENGTH('dbo.tables', 'pos_x') IS NULL
    ALTER TABLE dbo.[tables] ADD [pos_x] INT NOT NULL CONSTRAINT DF_rds_tbl_x DEFAULT 140;
IF COL_LENGTH('dbo.tables', 'pos_y') IS NULL
    ALTER TABLE dbo.[tables] ADD [pos_y] INT NOT NULL CONSTRAINT DF_rds_tbl_y DEFAULT 140;
IF COL_LENGTH('dbo.tables', 'width') IS NULL
    ALTER TABLE dbo.[tables] ADD [width] INT NOT NULL CONSTRAINT DF_rds_tbl_w DEFAULT 72;
IF COL_LENGTH('dbo.tables', 'height') IS NULL
    ALTER TABLE dbo.[tables] ADD [height] INT NOT NULL CONSTRAINT DF_rds_tbl_h DEFAULT 72;
IF COL_LENGTH('dbo.tables', 'rotation') IS NULL
    ALTER TABLE dbo.[tables] ADD [rotation] INT NOT NULL CONSTRAINT DF_rds_tbl_rot DEFAULT 0;
IF COL_LENGTH('dbo.tables', 'shape_type') IS NULL
    ALTER TABLE dbo.[tables] ADD [shape_type] VARCHAR(20) NOT NULL CONSTRAINT DF_rds_tbl_shape DEFAULT 'ROUND';
IF COL_LENGTH('dbo.tables', 'view_description') IS NULL
    ALTER TABLE dbo.[tables] ADD [view_description] NVARCHAR(255) NULL;
GO

-- 5. Khởi tạo ranh giới mặc định & tường/cửa mẫu cho các nhà hàng chưa có dữ liệu SVG
UPDATE dbo.[restaurants]
SET [floor_boundary_points] = N'[[30,30],[1160,30],[1160,660],[30,660]]'
WHERE [floor_boundary_points] IS NULL;

IF NOT EXISTS (SELECT 1 FROM dbo.[floor_plan_walls])
BEGIN
    INSERT INTO dbo.[floor_plan_walls] ([restaurant_id], [wall_type], [label], [pos_x], [pos_y], [width], [height], [rotation], [color])
    SELECT [restaurant_id], 'DOOR', N'Lối vào chính', 540, 646, 120, 14, 0, '#C8A26A'
    FROM dbo.[restaurants];

    INSERT INTO dbo.[floor_plan_walls] ([restaurant_id], [wall_type], [label], [pos_x], [pos_y], [width], [height], [rotation], [color])
    SELECT [restaurant_id], 'WINDOW', N'Cửa kính View Thành phố', 320, 30, 560, 10, 0, '#0284C7'
    FROM dbo.[restaurants];
END
GO

PRINT N'Nâng cấp Sơ đồ không gian 2D SVG trên RomanticDiningStore hoàn tất!';
GO
