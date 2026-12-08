package com.romanticdining.dao;

import com.romanticdining.config.DBContext;
import com.romanticdining.entity.BookingDecorRequest;
import com.romanticdining.entity.BookingDraft;
import com.romanticdining.entity.DecorServiceItem;
import com.romanticdining.entity.DecorStyle;
import com.romanticdining.entity.RomanticTheme;
import com.romanticdining.entity.ThemeGallery;

import java.math.BigDecimal;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.ResultSetMetaData;
import java.sql.SQLException;
import java.sql.Statement;
import java.util.ArrayList;
import java.util.HashSet;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;

/**
 * DAO for separated Romantic Themes & Decor Services subsystems:
 * [romantic_themes], [theme_gallery], [decor_styles], [decor_services],
 * [booking_decor_requests], and [booking_decor_details].
 */
public class ThemeDecorDAO extends BaseDAO {

    private static volatile boolean schemaInitialized = false;

    private void ensureSchemaUpgraded(Connection conn) {
        if (schemaInitialized) return;
        synchronized (ThemeDecorDAO.class) {
            if (schemaInitialized) return;
            String[] ddlAndSeedStatements = {
                // 1. Schema extensions
                "IF COL_LENGTH('dbo.romantic_themes', 'theme_category') IS NULL ALTER TABLE dbo.[romantic_themes] ADD [theme_category] NVARCHAR(50) NULL",
                "IF COL_LENGTH('dbo.romantic_themes', 'default_color_tone') IS NULL ALTER TABLE dbo.[romantic_themes] ADD [default_color_tone] NVARCHAR(100) NULL",
                "IF COL_LENGTH('dbo.theme_gallery', 'caption') IS NULL ALTER TABLE dbo.[theme_gallery] ADD [caption] NVARCHAR(200) NULL",
                "IF COL_LENGTH('dbo.theme_gallery', 'is_primary') IS NULL ALTER TABLE dbo.[theme_gallery] ADD [is_primary] BIT NOT NULL CONSTRAINT DF_rds_tg_primary DEFAULT 0",
                // Drop old restrictive CHECK constraint on decor_services.category if present
                "DECLARE @sql NVARCHAR(MAX) = N''; "
                    + "SELECT @sql = @sql + N'ALTER TABLE dbo.[decor_services] DROP CONSTRAINT [' + cc.name + N'];' "
                    + "FROM sys.check_constraints cc "
                    + "INNER JOIN sys.columns c ON cc.parent_object_id = c.object_id AND cc.parent_column_id = c.column_id "
                    + "WHERE cc.parent_object_id = OBJECT_ID('dbo.decor_services') AND c.name = 'category'; "
                    + "IF LEN(@sql) > 0 EXEC sp_executesql @sql;",
                "IF OBJECT_ID('dbo.decor_styles', 'U') IS NULL CREATE TABLE dbo.[decor_styles] ("
                    + "[style_id] INT IDENTITY(1,1) PRIMARY KEY, "
                    + "[style_code] VARCHAR(50) NOT NULL UNIQUE, "
                    + "[style_name] NVARCHAR(120) NOT NULL, "
                    + "[description] NVARCHAR(500) NULL, "
                    + "[default_color_tone] NVARCHAR(100) NULL, "
                    + "[surcharge_price] DECIMAL(12,2) NOT NULL DEFAULT 0, "
                    + "[preview_image_url] NVARCHAR(500) NULL, "
                    + "[is_active] BIT NOT NULL DEFAULT 1)",
                "IF COL_LENGTH('dbo.booking_decor_requests', 'is_custom_theme') IS NULL ALTER TABLE dbo.[booking_decor_requests] ADD [is_custom_theme] BIT NOT NULL CONSTRAINT DF_rds_bdr_custom DEFAULT 0",
                "IF COL_LENGTH('dbo.booking_decor_requests', 'custom_theme_title') IS NULL ALTER TABLE dbo.[booking_decor_requests] ADD [custom_theme_title] NVARCHAR(150) NULL",
                "IF COL_LENGTH('dbo.booking_decor_requests', 'custom_theme_idea') IS NULL ALTER TABLE dbo.[booking_decor_requests] ADD [custom_theme_idea] NVARCHAR(1000) NULL",
                "IF COL_LENGTH('dbo.booking_decor_requests', 'selected_sample_image_url') IS NULL ALTER TABLE dbo.[booking_decor_requests] ADD [selected_sample_image_url] NVARCHAR(500) NULL",
                "IF COL_LENGTH('dbo.booking_decor_requests', 'decor_style_id') IS NULL ALTER TABLE dbo.[booking_decor_requests] ADD [decor_style_id] INT NULL",
                "IF COL_LENGTH('dbo.booking_decor_requests', 'decor_style_fee') IS NULL ALTER TABLE dbo.[booking_decor_requests] ADD [decor_style_fee] DECIMAL(12,2) NOT NULL CONSTRAINT DF_rds_bdr_stylefee DEFAULT 0",
                "IF COL_LENGTH('dbo.booking_decor_requests', 'customer_confirmed') IS NULL ALTER TABLE dbo.[booking_decor_requests] ADD [customer_confirmed] BIT NOT NULL CONSTRAINT DF_rds_bdr_confirmed DEFAULT 0",

                // 2. Idempotent seed for 7 Romantic Themes
                "IF NOT EXISTS (SELECT 1 FROM dbo.[romantic_themes] WHERE [theme_code] = 'THEME_CLASSIC') "
                    + "INSERT INTO dbo.[romantic_themes] ([theme_code], [theme_name], [description], [base_price], [theme_category], [default_color_tone]) "
                    + "VALUES ('THEME_CLASSIC', N'Phong cách Cổ điển Châu Âu', N'Không gian hoài cổ sang trọng với chân nến đồng, hoa hồng nhung đỏ đậm và khăn bàn linen kem.', 650000, N'CLASSIC', N'Đỏ rượu vang & Kem cổ điển')",
                "IF NOT EXISTS (SELECT 1 FROM dbo.[romantic_themes] WHERE [theme_code] = 'THEME_LUXURY') "
                    + "INSERT INTO dbo.[romantic_themes] ([theme_code], [theme_name], [description], [base_price], [theme_category], [default_color_tone]) "
                    + "VALUES ('THEME_LUXURY', N'Lãng mạn Sang trọng (Luxury)', N'Bàn tiệc cao cấp tông vàng Champagne, pha lê lấp lánh, hoa nhập khẩu và ánh sáng ấm áp tinh tế.', 1200000, N'LUXURY_ROMANTIC', N'Vàng Champagne & Trắng ngọc trai')",
                "IF NOT EXISTS (SELECT 1 FROM dbo.[romantic_themes] WHERE [theme_code] = 'THEME_LOVE_ANNIV') "
                    + "INSERT INTO dbo.[romantic_themes] ([theme_code], [theme_name], [description], [base_price], [theme_category], [default_color_tone]) "
                    + "VALUES ('THEME_LOVE_ANNIV', N'Kỷ niệm Ngày yêu nhau', N'Tái hiện hành trình yêu thương bằng ảnh kỷ niệm, bóng bay tim, nến thơm và thiệp viết tay ngọt ngào.', 750000, N'LOVE_ANNIVERSARY', N'Hồng Pastel & Trắng kem')",
                "IF NOT EXISTS (SELECT 1 FROM dbo.[romantic_themes] WHERE [theme_code] = 'THEME_WEDDING_ANNIV') "
                    + "INSERT INTO dbo.[romantic_themes] ([theme_code], [theme_name], [description], [base_price], [theme_category], [default_color_tone]) "
                    + "VALUES ('THEME_WEDDING_ANNIV', N'Kỷ niệm Ngày cưới', N'Không gian trang nhã với hoa hồng trắng, pha lê ánh vàng và khung ảnh ngày cưới đầy cảm xúc.', 950000, N'WEDDING_ANNIVERSARY', N'Trắng tinh khôi & Vàng đồng')",
                "IF NOT EXISTS (SELECT 1 FROM dbo.[romantic_themes] WHERE [theme_code] = 'THEME_CONFESSION') "
                    + "INSERT INTO dbo.[romantic_themes] ([theme_code], [theme_name], [description], [base_price], [theme_category], [default_color_tone]) "
                    + "VALUES ('THEME_CONFESSION', N'Chủ đề Tỏ tình Lãng mạn', N'Lối đi rải cánh hoa hồng, đèn LED chữ tỏ tình nổi bật và không gian riêng tư cho khoảnh khắc ngỏ lời.', 900000, N'CONFESSION', N'Đỏ hoa hồng & Hồng phấn')",
                "IF NOT EXISTS (SELECT 1 FROM dbo.[romantic_themes] WHERE [theme_code] = 'THEME_VALENTINE') "
                    + "INSERT INTO dbo.[romantic_themes] ([theme_code], [theme_name], [description], [base_price], [theme_category], [default_color_tone]) "
                    + "VALUES ('THEME_VALENTINE', N'Chủ đề Valentine Ngọt ngào', N'Đêm lễ tình nhân rực rỡ với hoa hồng đỏ, nến hình trái tim, đèn dây ấm và socola tình yêu.', 850000, N'VALENTINE', N'Đỏ nhung & Hồng Rose')",
                "IF NOT EXISTS (SELECT 1 FROM dbo.[romantic_themes] WHERE [theme_code] = 'THEME_BIRTHDAY') "
                    + "INSERT INTO dbo.[romantic_themes] ([theme_code], [theme_name], [description], [base_price], [theme_category], [default_color_tone]) "
                    + "VALUES ('THEME_BIRTHDAY', N'Sinh nhật Người yêu', N'Bữa tiệc sinh nhật bất ngờ với bóng bay chữ Happy Birthday, đèn dây lấp lánh, hoa tươi và khung ảnh kỷ niệm.', 800000, N'LOVER_BIRTHDAY', N'Hồng đào & Vàng ánh kim')",

                // Backfill existing romantic_themes rows that have NULL theme_category
                "UPDATE dbo.[romantic_themes] SET [theme_category] = N'VALENTINE', [default_color_tone] = ISNULL([default_color_tone], N'Đỏ hoa hồng') WHERE [theme_category] IS NULL AND ([theme_name] LIKE N'%Valentine%' OR [theme_code] LIKE '%VALENTINE%')",
                "UPDATE dbo.[romantic_themes] SET [theme_category] = N'CONFESSION', [default_color_tone] = ISNULL([default_color_tone], N'Đỏ & Hồng phấn') WHERE [theme_category] IS NULL AND ([theme_name] LIKE N'%Tỏ tình%' OR [theme_name] LIKE N'%Cầu hôn%' OR [theme_code] LIKE '%PROPOSAL%')",
                "UPDATE dbo.[romantic_themes] SET [theme_category] = N'CLASSIC', [default_color_tone] = ISNULL([default_color_tone], N'Đỏ rượu & Kem') WHERE [theme_category] IS NULL AND ([theme_name] LIKE N'%Cổ điển%' OR [theme_code] LIKE '%CLASSIC%')",
                "UPDATE dbo.[romantic_themes] SET [theme_category] = N'WEDDING_ANNIVERSARY', [default_color_tone] = ISNULL([default_color_tone], N'Trắng & Vàng đồng') WHERE [theme_category] IS NULL AND ([theme_name] LIKE N'%cưới%' OR [theme_code] LIKE '%WEDDING%')",
                "UPDATE dbo.[romantic_themes] SET [theme_category] = N'LOVE_ANNIVERSARY', [default_color_tone] = ISNULL([default_color_tone], N'Hồng Pastel') WHERE [theme_category] IS NULL AND ([theme_name] LIKE N'%Kỷ niệm%' OR [theme_code] LIKE '%ANNIV%')",
                "UPDATE dbo.[romantic_themes] SET [theme_category] = N'LOVER_BIRTHDAY', [default_color_tone] = ISNULL([default_color_tone], N'Hồng đào & Vàng kim') WHERE [theme_category] IS NULL AND ([theme_name] LIKE N'%Sinh nhật%' OR [theme_code] LIKE '%BIRTHDAY%')",
                "UPDATE dbo.[romantic_themes] SET [theme_category] = N'LUXURY_ROMANTIC', [default_color_tone] = ISNULL([default_color_tone], N'Vàng Champagne') WHERE [theme_category] IS NULL",

                // 3. Idempotent seed for 5 Decor Styles
                "IF NOT EXISTS (SELECT 1 FROM dbo.[decor_styles] WHERE [style_code] = 'STYLE_CANDLE_CLASSIC') "
                    + "INSERT INTO dbo.[decor_styles] ([style_code], [style_name], [description], [default_color_tone], [surcharge_price], [is_active]) "
                    + "VALUES ('STYLE_CANDLE_CLASSIC', N'Bàn đôi ánh nến cổ điển', N'Bày trí chân nến cao, khăn trải bàn lụa kem và cánh hoa hồng dọc trung tâm bàn.', N'Đỏ rượu & Kem', 150000, 1)",
                "IF NOT EXISTS (SELECT 1 FROM dbo.[decor_styles] WHERE [style_code] = 'STYLE_LUXURY_GOLD') "
                    + "INSERT INTO dbo.[decor_styles] ([style_code], [style_name], [description], [default_color_tone], [surcharge_price], [is_active]) "
                    + "VALUES ('STYLE_LUXURY_GOLD', N'Bàn tiệc sang trọng Vàng Champagne', N'Phụ kiện mạ vàng, ly pha lê, hoa tươi phối tông Champagne và bảng tên khắc nổi.', N'Vàng Champagne & Trắng', 300000, 1)",
                "IF NOT EXISTS (SELECT 1 FROM dbo.[decor_styles] WHERE [style_code] = 'STYLE_PASTEL_MINIMAL') "
                    + "INSERT INTO dbo.[decor_styles] ([style_code], [style_name], [description], [default_color_tone], [surcharge_price], [is_active]) "
                    + "VALUES ('STYLE_PASTEL_MINIMAL', N'Tối giản tinh tế (Pastel Minimal)', N'Đường nét nhẹ nhàng với lọ hoa nhỏ, nến trụ trắng và thiệp đặt bàn phong cách Hàn Quốc.', N'Hồng Pastel & Trắng', 100000, 1)",
                "IF NOT EXISTS (SELECT 1 FROM dbo.[decor_styles] WHERE [style_code] = 'STYLE_ROSE_GARDEN') "
                    + "INSERT INTO dbo.[decor_styles] ([style_code], [style_name], [description], [default_color_tone], [surcharge_price], [is_active]) "
                    + "VALUES ('STYLE_ROSE_GARDEN', N'Vườn hoa hồng lãng mạn', N'Phủ kín dải hoa tươi chạy dọc bàn kết hợp đèn dây đom đóm tạo cảm giác khu vườn riêng tư.', N'Đỏ hoa hồng & Xanh lá', 350000, 1)",
                "IF NOT EXISTS (SELECT 1 FROM dbo.[decor_styles] WHERE [style_code] = 'STYLE_MEMORY_CORNER') "
                    + "INSERT INTO dbo.[decor_styles] ([style_code], [style_name], [description], [default_color_tone], [surcharge_price], [is_active]) "
                    + "VALUES ('STYLE_MEMORY_CORNER', N'Góc kỷ niệm ảnh đôi', N'Kết hợp khung ảnh để bàn, dây đèn kẹp ảnh kỷ niệm và hộp quà nhỏ đặt tại vị trí trung tâm.', N'Vàng ấm & Nâu gỗ', 200000, 1)",

                // 4. Idempotent seed for all 11 Decor Service categories
                "IF NOT EXISTS (SELECT 1 FROM dbo.[decor_services] WHERE [service_code] = 'MEM_PHOTO_LINE') INSERT INTO dbo.[decor_services] ([service_code], [service_name], [category], [unit_price]) VALUES ('MEM_PHOTO_LINE', N'Trang trí dây kẹp 12 ảnh kỷ niệm kèm đèn ấm', N'MEMORY_PHOTO', 220000)",
                "IF NOT EXISTS (SELECT 1 FROM dbo.[decor_services] WHERE [service_code] = 'MEM_PHOTO_BOARD') INSERT INTO dbo.[decor_services] ([service_code], [service_name], [category], [unit_price]) VALUES ('MEM_PHOTO_BOARD', N'Bảng gỗ trưng bày ảnh kỷ niệm hành trình yêu', N'MEMORY_PHOTO', 350000)",
                "IF NOT EXISTS (SELECT 1 FROM dbo.[decor_services] WHERE [service_code] = 'TONE_RED_GOLD') INSERT INTO dbo.[decor_services] ([service_code], [service_name], [category], [unit_price]) VALUES ('TONE_RED_GOLD', N'Gói phối tông màu Đỏ rượu vang - Vàng Gold', N'COLOR_TONE', 280000)",
                "IF NOT EXISTS (SELECT 1 FROM dbo.[decor_services] WHERE [service_code] = 'TONE_PINK_WHITE') INSERT INTO dbo.[decor_services] ([service_code], [service_name], [category], [unit_price]) VALUES ('TONE_PINK_WHITE', N'Gói phối tông màu Hồng Pastel - Trắng kem', N'COLOR_TONE', 250000)",
                "IF NOT EXISTS (SELECT 1 FROM dbo.[decor_services] WHERE [service_code] = 'ROOM_PRIVATE_FULL') INSERT INTO dbo.[decor_services] ([service_code], [service_name], [category], [unit_price]) VALUES ('ROOM_PRIVATE_FULL', N'Trang trí trọn gói phòng riêng VIP (rèm voan + hoa + nến)', N'PRIVATE_ROOM', 850000)",
                "IF NOT EXISTS (SELECT 1 FROM dbo.[decor_services] WHERE [service_code] = 'ROOM_PRIVATE_CURTAIN') INSERT INTO dbo.[decor_services] ([service_code], [service_name], [category], [unit_price]) VALUES ('ROOM_PRIVATE_CURTAIN', N'Rèm lụa & ánh sáng dịu cho phòng riêng', N'PRIVATE_ROOM', 450000)",
                "IF NOT EXISTS (SELECT 1 FROM dbo.[decor_services] WHERE [service_code] = 'WALKWAY_PETAL_CANDLE') INSERT INTO dbo.[decor_services] ([service_code], [service_name], [category], [unit_price]) VALUES ('WALKWAY_PETAL_CANDLE', N'Trang trí lối đi rải cánh hoa hồng & 20 nến trụ', N'WALKWAY', 400000)",
                "IF NOT EXISTS (SELECT 1 FROM dbo.[decor_services] WHERE [service_code] = 'WALKWAY_ARCH') INSERT INTO dbo.[decor_services] ([service_code], [service_name], [category], [unit_price]) VALUES ('WALKWAY_ARCH', N'Lối đi thảm đỏ kèm trụ hoa chào đón', N'WALKWAY', 650000)",
                "IF NOT EXISTS (SELECT 1 FROM dbo.[decor_services] WHERE [service_code] = 'CANDLE_AROMA_SET') INSERT INTO dbo.[decor_services] ([service_code], [service_name], [category], [unit_price]) VALUES ('CANDLE_AROMA_SET', N'Bộ 6 nến thơm tinh dầu cao cấp bày bàn tiệc', N'CANDLE', 180000)",
                "IF NOT EXISTS (SELECT 1 FROM dbo.[decor_services] WHERE [service_code] = 'CANDLE_CRYSTAL') INSERT INTO dbo.[decor_services] ([service_code], [service_name], [category], [unit_price]) VALUES ('CANDLE_CRYSTAL', N'Chân nến pha lê trụ cao lãng mạn', N'CANDLE', 260000)",
                "IF NOT EXISTS (SELECT 1 FROM dbo.[decor_services] WHERE [service_code] = 'FRAME_GOLD_SET') INSERT INTO dbo.[decor_services] ([service_code], [service_name], [category], [unit_price]) VALUES ('FRAME_GOLD_SET', N'Bộ 3 khung ảnh mạ vàng in sẵn ảnh cặp đôi', N'PHOTO_FRAME', 240000)",
                "IF NOT EXISTS (SELECT 1 FROM dbo.[decor_services] WHERE [service_code] = 'FRAME_WOOD_MINI') INSERT INTO dbo.[decor_services] ([service_code], [service_name], [category], [unit_price]) VALUES ('FRAME_WOOD_MINI', N'Khung ảnh gỗ nghệ thuật để bàn có đèn nền', N'PHOTO_FRAME', 190000)",
                "IF NOT EXISTS (SELECT 1 FROM dbo.[decor_services] WHERE [service_code] = 'BALLOON_HEART_SET') INSERT INTO dbo.[decor_services] ([service_code], [service_name], [category], [unit_price]) VALUES ('BALLOON_HEART_SET', N'Chùm 15 bóng bay khí heli hình trái tim thả trần', N'BALLOON', 250000)",
                "IF NOT EXISTS (SELECT 1 FROM dbo.[decor_services] WHERE [service_code] = 'BALLOON_ARCH_MINI') INSERT INTO dbo.[decor_services] ([service_code], [service_name], [category], [unit_price]) VALUES ('BALLOON_ARCH_MINI', N'Cổng bóng bay nghệ thuật phối màu theo chủ đề', N'BALLOON', 480000)",
                "IF NOT EXISTS (SELECT 1 FROM dbo.[decor_services] WHERE [service_code] = 'STR_FAIRY_CURTAIN') INSERT INTO dbo.[decor_services] ([service_code], [service_name], [category], [unit_price]) VALUES ('STR_FAIRY_CURTAIN', N'Mành đèn dây đom đóm vàng ấm phủ nền', N'STRING_LIGHT', 220000)",
                "IF NOT EXISTS (SELECT 1 FROM dbo.[decor_services] WHERE [service_code] = 'STR_TABLE_WARM') INSERT INTO dbo.[decor_services] ([service_code], [service_name], [category], [unit_price]) VALUES ('STR_TABLE_WARM', N'Đèn dây trang trí chạy dọc bàn & cửa sổ', N'STRING_LIGHT', 150000)",
                "IF NOT EXISTS (SELECT 1 FROM dbo.[decor_services] WHERE [service_code] = 'LED_NEON_SIGN') INSERT INTO dbo.[decor_services] ([service_code], [service_name], [category], [unit_price]) VALUES ('LED_NEON_SIGN', N'Đèn LED chữ Neon (Marry Me / Happy Anniversary / Love)', N'LED_LIGHT', 450000)",
                "IF NOT EXISTS (SELECT 1 FROM dbo.[decor_services] WHERE [service_code] = 'LED_AMBIENT_WASH') INSERT INTO dbo.[decor_services] ([service_code], [service_name], [category], [unit_price]) VALUES ('LED_AMBIENT_WASH', N'Bộ đèn LED chiếu màu nghệ thuật theo tông chủ đề', N'LED_LIGHT', 320000)",
                "IF NOT EXISTS (SELECT 1 FROM dbo.[decor_services] WHERE [service_code] = 'FLOWER_ECUADOR_TABLE') INSERT INTO dbo.[decor_services] ([service_code], [service_name], [category], [unit_price]) VALUES ('FLOWER_ECUADOR_TABLE', N'Lọ hoa tươi hồng Ecuador nhập khẩu đặt trung tâm bàn', N'FLOWER', 420000)",
                "IF NOT EXISTS (SELECT 1 FROM dbo.[decor_services] WHERE [service_code] = 'FLOWER_PETAL_HEART') INSERT INTO dbo.[decor_services] ([service_code], [service_name], [category], [unit_price]) VALUES ('FLOWER_PETAL_HEART', N'Cánh hoa hồng tươi xếp trái tim & rải mặt bàn', N'FLOWER', 180000)",
                "IF NOT EXISTS (SELECT 1 FROM dbo.[decor_services] WHERE [service_code] = 'BANNER_LOVE_NAME') INSERT INTO dbo.[decor_services] ([service_code], [service_name], [category], [unit_price]) VALUES ('BANNER_LOVE_NAME', N'Bảng tên / Banner thiết kế in lời chúc theo yêu cầu', N'BANNER', 160000)"
            };
            for (String stmtSql : ddlAndSeedStatements) {
                try (Statement st = conn.createStatement()) {
                    st.execute(stmtSql);
                } catch (SQLException ignored) {
                    // Run each statement independently so one failure never skips subsequent upgrades/seeds
                }
            }
            schemaInitialized = true;
        }
    }

    private Set<String> getColumns(ResultSet rs) throws SQLException {
        ResultSetMetaData meta = rs.getMetaData();
        Set<String> cols = new HashSet<>();
        for (int i = 1; i <= meta.getColumnCount(); i++) {
            cols.add(meta.getColumnLabel(i).toLowerCase());
        }
        return cols;
    }

    // ---------- Romantic Themes & Gallery ----------

    public List<RomanticTheme> findAllThemes(String keyword, String sortBy) throws SQLException {
        return findAllThemes(keyword, null, sortBy);
    }

    public List<RomanticTheme> findAllThemes(String keyword, String themeCategory, String sortBy) throws SQLException {
        try (Connection conn = DBContext.getConnection()) {
            ensureSchemaUpgraded(conn);
            StringBuilder sql = new StringBuilder("SELECT * FROM [romantic_themes] WHERE 1=1 ");
            List<Object> params = new ArrayList<>();
            if (keyword != null && !keyword.isBlank()) {
                sql.append(" AND ([theme_code] LIKE ? OR [theme_name] LIKE ? OR [description] LIKE ?) ");
                String kw = "%" + keyword.trim() + "%";
                params.add(kw);
                params.add(kw);
                params.add(kw);
            }
            if (themeCategory != null && !themeCategory.isBlank()) {
                sql.append(" AND UPPER(LTRIM(RTRIM(ISNULL([theme_category], '')))) = ? ");
                params.add(themeCategory.trim().toUpperCase());
            }
            if ("price_desc".equals(sortBy)) {
                sql.append(" ORDER BY [base_price] DESC, [theme_id] DESC");
            } else if ("price_asc".equals(sortBy)) {
                sql.append(" ORDER BY [base_price] ASC, [theme_id] ASC");
            } else {
                sql.append(" ORDER BY [theme_id] ASC");
            }

            List<RomanticTheme> themes = new ArrayList<>();
            try (PreparedStatement ps = conn.prepareStatement(sql.toString())) {
                for (int i = 0; i < params.size(); i++) {
                    ps.setNString(i + 1, String.valueOf(params.get(i)));
                }
                try (ResultSet rs = ps.executeQuery()) {
                    Set<String> cols = null;
                    while (rs.next()) {
                        if (cols == null) cols = getColumns(rs);
                        themes.add(mapTheme(rs, cols));
                    }
                }
            }
            attachGalleries(conn, themes);
            return themes;
        }
    }

    public RomanticTheme findThemeById(int themeId) throws SQLException {
        String sql = "SELECT * FROM [romantic_themes] WHERE [theme_id] = ?";
        try (Connection conn = DBContext.getConnection()) {
            ensureSchemaUpgraded(conn);
            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                ps.setInt(1, themeId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next()) {
                        RomanticTheme t = mapTheme(rs, getColumns(rs));
                        attachGalleries(conn, List.of(t));
                        return t;
                    }
                }
            }
        }
        return null;
    }

    private RomanticTheme mapTheme(ResultSet rs, Set<String> cols) throws SQLException {
        RomanticTheme t = new RomanticTheme();
        t.setThemeId(rs.getInt("theme_id"));
        t.setThemeCode(rs.getString("theme_code"));
        t.setThemeName(rs.getNString("theme_name"));
        t.setDescription(rs.getNString("description"));
        t.setBasePrice(getBigDecimalOrZero(rs, "base_price"));
        if (cols.contains("theme_category")) {
            t.setThemeCategory(rs.getNString("theme_category"));
        }
        if (cols.contains("default_color_tone")) {
            t.setDefaultColorTone(rs.getNString("default_color_tone"));
        }
        return t;
    }

    public List<String> findDistinctColorTones() throws SQLException {
        List<String> tones = new ArrayList<>();
        try (Connection conn = DBContext.getConnection()) {
            ensureSchemaUpgraded(conn);
            String sql = """
                    SELECT DISTINCT tone FROM (
                        SELECT [color_tone] AS tone FROM [theme_gallery] WHERE [color_tone] IS NOT NULL AND LTRIM(RTRIM([color_tone])) <> ''
                        UNION
                        SELECT [default_color_tone] AS tone FROM [romantic_themes] WHERE [default_color_tone] IS NOT NULL AND LTRIM(RTRIM([default_color_tone])) <> ''
                        UNION
                        SELECT [default_color_tone] AS tone FROM [decor_styles] WHERE [default_color_tone] IS NOT NULL AND LTRIM(RTRIM([default_color_tone])) <> ''
                    ) x ORDER BY tone
                    """;
            try (PreparedStatement ps = conn.prepareStatement(sql);
                 ResultSet rs = ps.executeQuery()) {
                while (rs.next()) tones.add(rs.getNString(1));
            }
        }
        return tones;
    }

    public int saveTheme(RomanticTheme theme, int actorStaffId) throws SQLException {
        return DBContext.executeInTransaction(conn -> {
            ensureSchemaUpgraded(conn);
            if (theme.getThemeId() > 0) {
                String sql = """
                        UPDATE [romantic_themes]
                        SET [theme_code] = ?, [theme_name] = ?, [description] = ?, [base_price] = ?,
                            [theme_category] = ?, [default_color_tone] = ?
                        WHERE [theme_id] = ?
                        """;
                try (PreparedStatement ps = conn.prepareStatement(sql)) {
                    ps.setString(1, theme.getThemeCode());
                    ps.setNString(2, theme.getThemeName());
                    setNullableNString(ps, 3, theme.getDescription());
                    ps.setBigDecimal(4, theme.getBasePrice());
                    setNullableNString(ps, 5, theme.getThemeCategory());
                    setNullableNString(ps, 6, theme.getDefaultColorTone());
                    ps.setInt(7, theme.getThemeId());
                    ps.executeUpdate();
                }
                logStaffAudit(conn, actorStaffId, "UPDATE", "romantic_themes", theme.getThemeId(),
                        "Cập nhật chủ đề #" + theme.getThemeId() + " (" + theme.getThemeName() + ")");
                return theme.getThemeId();
            } else {
                String sql = """
                        INSERT INTO [romantic_themes] ([theme_code], [theme_name], [description], [base_price], [theme_category], [default_color_tone])
                        VALUES (?, ?, ?, ?, ?, ?)
                        """;
                int newId;
                try (PreparedStatement ps = conn.prepareStatement(sql, Statement.RETURN_GENERATED_KEYS)) {
                    ps.setString(1, theme.getThemeCode());
                    ps.setNString(2, theme.getThemeName());
                    setNullableNString(ps, 3, theme.getDescription());
                    ps.setBigDecimal(4, theme.getBasePrice());
                    setNullableNString(ps, 5, theme.getThemeCategory());
                    setNullableNString(ps, 6, theme.getDefaultColorTone());
                    ps.executeUpdate();
                    try (ResultSet keys = ps.getGeneratedKeys()) {
                        if (!keys.next()) throw new SQLException("Failed creating romantic theme.");
                        newId = keys.getInt(1);
                    }
                }
                logStaffAudit(conn, actorStaffId, "CREATE", "romantic_themes", newId,
                        "Thêm chủ đề hẹn hò: " + theme.getThemeName());
                return newId;
            }
        });
    }

    public boolean deleteTheme(int themeId, int actorStaffId) throws SQLException {
        return DBContext.executeInTransaction(conn -> {
            try (PreparedStatement ps = conn.prepareStatement(
                    "SELECT TOP 1 1 FROM [booking_decor_requests] WHERE [theme_id] = ?")) {
                ps.setInt(1, themeId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next()) return false;
                }
            }
            try (PreparedStatement ps = conn.prepareStatement("DELETE FROM [theme_gallery] WHERE [theme_id] = ?")) {
                ps.setInt(1, themeId);
                ps.executeUpdate();
            }
            try (PreparedStatement ps = conn.prepareStatement("DELETE FROM [romantic_themes] WHERE [theme_id] = ?")) {
                ps.setInt(1, themeId);
                ps.executeUpdate();
            }
            logStaffAudit(conn, actorStaffId, "DELETE", "romantic_themes", themeId, "Xóa chủ đề #" + themeId);
            return true;
        });
    }

    public List<ThemeGallery> findAllGalleryImages(Integer themeId) throws SQLException {
        List<ThemeGallery> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection()) {
            ensureSchemaUpgraded(conn);
            StringBuilder sql = new StringBuilder("""
                    SELECT g.*, t.[theme_name]
                    FROM [theme_gallery] g
                    INNER JOIN [romantic_themes] t ON g.[theme_id] = t.[theme_id]
                    WHERE 1=1
                    """);
            if (themeId != null && themeId > 0) {
                sql.append(" AND g.[theme_id] = ? ");
            }
            sql.append(" ORDER BY g.[theme_id] ASC, g.[is_primary] DESC, g.[gallery_id] ASC");
            try (PreparedStatement ps = conn.prepareStatement(sql.toString())) {
                if (themeId != null && themeId > 0) ps.setInt(1, themeId);
                try (ResultSet rs = ps.executeQuery()) {
                    Set<String> cols = null;
                    while (rs.next()) {
                        if (cols == null) cols = getColumns(rs);
                        ThemeGallery g = mapGallery(rs, cols);
                        if (cols.contains("theme_name")) g.setThemeName(rs.getNString("theme_name"));
                        list.add(g);
                    }
                }
            }
        }
        return list;
    }

    public void addGalleryImage(int themeId, String imageUrl, String colorTone, String caption, boolean isPrimary, int actorStaffId) throws SQLException {
        DBContext.executeInTransactionVoid(conn -> {
            ensureSchemaUpgraded(conn);
            if (isPrimary) {
                try (PreparedStatement reset = conn.prepareStatement(
                        "UPDATE [theme_gallery] SET [is_primary] = 0 WHERE [theme_id] = ?")) {
                    reset.setInt(1, themeId);
                    reset.executeUpdate();
                }
            }
            String sql = "INSERT INTO [theme_gallery] ([theme_id], [image_url], [color_tone], [caption], [is_primary]) VALUES (?, ?, ?, ?, ?)";
            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                ps.setInt(1, themeId);
                ps.setNString(2, imageUrl);
                setNullableNString(ps, 3, colorTone);
                setNullableNString(ps, 4, caption);
                ps.setBoolean(5, isPrimary);
                ps.executeUpdate();
            }
            logStaffAudit(conn, actorStaffId, "CREATE", "theme_gallery", themeId,
                    "Thêm ảnh mẫu cho chủ đề #" + themeId);
        });
    }

    public void updateGalleryImage(int galleryId, int themeId, String imageUrl, String colorTone, String caption, boolean isPrimary, int actorStaffId) throws SQLException {
        DBContext.executeInTransactionVoid(conn -> {
            ensureSchemaUpgraded(conn);
            if (isPrimary && themeId > 0) {
                try (PreparedStatement reset = conn.prepareStatement(
                        "UPDATE [theme_gallery] SET [is_primary] = 0 WHERE [theme_id] = ?")) {
                    reset.setInt(1, themeId);
                    reset.executeUpdate();
                }
            }
            String sql = imageUrl != null && !imageUrl.isBlank()
                    ? "UPDATE [theme_gallery] SET [image_url] = ?, [color_tone] = ?, [caption] = ?, [is_primary] = ? WHERE [gallery_id] = ?"
                    : "UPDATE [theme_gallery] SET [color_tone] = ?, [caption] = ?, [is_primary] = ? WHERE [gallery_id] = ?";
            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                int idx = 1;
                if (imageUrl != null && !imageUrl.isBlank()) {
                    ps.setNString(idx++, imageUrl);
                }
                setNullableNString(ps, idx++, colorTone);
                setNullableNString(ps, idx++, caption);
                ps.setBoolean(idx++, isPrimary);
                ps.setInt(idx, galleryId);
                ps.executeUpdate();
            }
            logStaffAudit(conn, actorStaffId, "UPDATE", "theme_gallery", galleryId,
                    "Cập nhật ảnh mẫu #" + galleryId);
        });
    }

    public void deleteGalleryImage(int galleryId, int actorStaffId) throws SQLException {
        DBContext.executeInTransactionVoid(conn -> {
            try (PreparedStatement ps = conn.prepareStatement("DELETE FROM [theme_gallery] WHERE [gallery_id] = ?")) {
                ps.setInt(1, galleryId);
                ps.executeUpdate();
            }
            logStaffAudit(conn, actorStaffId, "DELETE", "theme_gallery", galleryId, "Xóa ảnh mẫu #" + galleryId);
        });
    }

    // ---------- Decor Styles ([decor_styles]) ----------

    public List<DecorStyle> findAllDecorStyles(boolean activeOnly) throws SQLException {
        List<DecorStyle> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection()) {
            ensureSchemaUpgraded(conn);
            String sql = activeOnly
                    ? "SELECT * FROM [decor_styles] WHERE [is_active] = 1 ORDER BY [surcharge_price] ASC, [style_id] ASC"
                    : "SELECT * FROM [decor_styles] ORDER BY [style_id] ASC";
            try (PreparedStatement ps = conn.prepareStatement(sql);
                 ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    list.add(mapDecorStyle(rs));
                }
            }
        }
        return list;
    }

    public DecorStyle findDecorStyleById(int styleId) throws SQLException {
        try (Connection conn = DBContext.getConnection()) {
            ensureSchemaUpgraded(conn);
            try (PreparedStatement ps = conn.prepareStatement("SELECT * FROM [decor_styles] WHERE [style_id] = ?")) {
                ps.setInt(1, styleId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next()) return mapDecorStyle(rs);
                }
            }
        }
        return null;
    }

    private DecorStyle mapDecorStyle(ResultSet rs) throws SQLException {
        DecorStyle st = new DecorStyle();
        st.setStyleId(rs.getInt("style_id"));
        st.setStyleCode(rs.getString("style_code"));
        st.setStyleName(rs.getNString("style_name"));
        st.setDescription(rs.getNString("description"));
        st.setDefaultColorTone(rs.getNString("default_color_tone"));
        st.setSurchargePrice(getBigDecimalOrZero(rs, "surcharge_price"));
        st.setPreviewImageUrl(rs.getNString("preview_image_url"));
        st.setActive(rs.getBoolean("is_active"));
        return st;
    }

    public void saveDecorStyle(DecorStyle style, int actorStaffId) throws SQLException {
        DBContext.executeInTransactionVoid(conn -> {
            ensureSchemaUpgraded(conn);
            if (style.getStyleId() > 0) {
                String sql = """
                        UPDATE [decor_styles]
                        SET [style_code] = ?, [style_name] = ?, [description] = ?,
                            [default_color_tone] = ?, [surcharge_price] = ?,
                            [preview_image_url] = COALESCE(?, [preview_image_url]), [is_active] = ?
                        WHERE [style_id] = ?
                        """;
                try (PreparedStatement ps = conn.prepareStatement(sql)) {
                    ps.setString(1, style.getStyleCode());
                    ps.setNString(2, style.getStyleName());
                    setNullableNString(ps, 3, style.getDescription());
                    setNullableNString(ps, 4, style.getDefaultColorTone());
                    ps.setBigDecimal(5, style.getSurchargePrice());
                    setNullableNString(ps, 6, style.getPreviewImageUrl());
                    ps.setBoolean(7, style.isActive());
                    ps.setInt(8, style.getStyleId());
                    ps.executeUpdate();
                }
                logStaffAudit(conn, actorStaffId, "UPDATE", "decor_styles", style.getStyleId(),
                        "Cập nhật phong cách trang trí: " + style.getStyleName());
            } else {
                String sql = """
                        INSERT INTO [decor_styles] ([style_code], [style_name], [description], [default_color_tone], [surcharge_price], [preview_image_url], [is_active])
                        VALUES (?, ?, ?, ?, ?, ?, ?)
                        """;
                int newId;
                try (PreparedStatement ps = conn.prepareStatement(sql, Statement.RETURN_GENERATED_KEYS)) {
                    ps.setString(1, style.getStyleCode());
                    ps.setNString(2, style.getStyleName());
                    setNullableNString(ps, 3, style.getDescription());
                    setNullableNString(ps, 4, style.getDefaultColorTone());
                    ps.setBigDecimal(5, style.getSurchargePrice());
                    setNullableNString(ps, 6, style.getPreviewImageUrl());
                    ps.setBoolean(7, style.isActive());
                    ps.executeUpdate();
                    try (ResultSet keys = ps.getGeneratedKeys()) {
                        newId = keys.next() ? keys.getInt(1) : 0;
                    }
                }
                logStaffAudit(conn, actorStaffId, "CREATE", "decor_styles", newId,
                        "Thêm phong cách trang trí: " + style.getStyleName());
            }
        });
    }

    public boolean deleteDecorStyle(int styleId, int actorStaffId) throws SQLException {
        return DBContext.executeInTransaction(conn -> {
            ensureSchemaUpgraded(conn);
            try (PreparedStatement ps = conn.prepareStatement(
                    "SELECT TOP 1 1 FROM [booking_decor_requests] WHERE [decor_style_id] = ?")) {
                ps.setInt(1, styleId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next()) return false;
                }
            }
            try (PreparedStatement ps = conn.prepareStatement("DELETE FROM [decor_styles] WHERE [style_id] = ?")) {
                ps.setInt(1, styleId);
                ps.executeUpdate();
            }
            logStaffAudit(conn, actorStaffId, "DELETE", "decor_styles", styleId, "Xóa phong cách trang trí #" + styleId);
            return true;
        });
    }

    // ---------- Decor Services ----------

    public List<DecorServiceItem> findDecorServices(String category, BigDecimal minPrice, BigDecimal maxPrice, String sortBy)
            throws SQLException {
        return findDecorServices(category, null, minPrice, maxPrice, sortBy);
    }

    public List<DecorServiceItem> findDecorServices(String category, String keyword, BigDecimal minPrice, BigDecimal maxPrice, String sortBy)
            throws SQLException {
        StringBuilder sql = new StringBuilder("SELECT * FROM [decor_services] WHERE 1=1 ");
        List<Object> params = new ArrayList<>();
        if (category != null && !category.isBlank()) {
            String cat = category.trim().toUpperCase();
            if ("LED_LIGHT".equals(cat) || "STRING_LIGHT".equals(cat)) {
                sql.append(" AND UPPER(LTRIM(RTRIM([category]))) IN (?, N'LIGHTING') ");
                params.add(cat);
            } else {
                sql.append(" AND UPPER(LTRIM(RTRIM([category]))) = ? ");
                params.add(cat);
            }
        }
        if (keyword != null && !keyword.isBlank()) {
            sql.append(" AND ([service_code] LIKE ? OR [service_name] LIKE ? OR [category] LIKE ?) ");
            String kw = "%" + keyword.trim() + "%";
            params.add(kw);
            params.add(kw);
            params.add(kw);
        }
        if (minPrice != null) {
            sql.append(" AND [unit_price] >= ? ");
            params.add(minPrice);
        }
        if (maxPrice != null) {
            sql.append(" AND [unit_price] <= ? ");
            params.add(maxPrice);
        }
        if ("price_desc".equals(sortBy)) {
            sql.append(" ORDER BY [unit_price] DESC");
        } else if ("price_asc".equals(sortBy)) {
            sql.append(" ORDER BY [unit_price] ASC");
        } else {
            sql.append(" ORDER BY [category] ASC, [unit_price] ASC");
        }

        List<DecorServiceItem> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection()) {
            ensureSchemaUpgraded(conn);
            try (PreparedStatement ps = conn.prepareStatement(sql.toString())) {
            for (int i = 0; i < params.size(); i++) {
                Object p = params.get(i);
                if (p instanceof BigDecimal bd) ps.setBigDecimal(i + 1, bd);
                else ps.setNString(i + 1, String.valueOf(p));
            }
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    DecorServiceItem s = new DecorServiceItem();
                    s.setServiceId(rs.getInt("service_id"));
                    s.setServiceCode(rs.getString("service_code"));
                    s.setServiceName(rs.getNString("service_name"));
                    s.setCategory(rs.getNString("category"));
                    s.setUnitPrice(getBigDecimalOrZero(rs, "unit_price"));
                    list.add(s);
                }
            }
            }
        }
        return list;
    }

    public Map<Integer, DecorServiceItem> findDecorServiceMap() throws SQLException {
        Map<Integer, DecorServiceItem> map = new LinkedHashMap<>();
        for (DecorServiceItem item : findDecorServices(null, null, null, null, "price_asc")) {
            map.put(item.getServiceId(), item);
        }
        return map;
    }

    public void saveDecorService(DecorServiceItem item, int actorStaffId) throws SQLException {
        DBContext.executeInTransactionVoid(conn -> {
            if (item.getServiceId() > 0) {
                String sql = """
                        UPDATE [decor_services]
                        SET [service_code] = ?, [service_name] = ?, [category] = ?, [unit_price] = ?
                        WHERE [service_id] = ?
                        """;
                try (PreparedStatement ps = conn.prepareStatement(sql)) {
                    ps.setString(1, item.getServiceCode());
                    ps.setNString(2, item.getServiceName());
                    ps.setNString(3, item.getCategory());
                    ps.setBigDecimal(4, item.getUnitPrice());
                    ps.setInt(5, item.getServiceId());
                    ps.executeUpdate();
                }
                logStaffAudit(conn, actorStaffId, "UPDATE", "decor_services", item.getServiceId(),
                        "Cập nhật dịch vụ trang trí #" + item.getServiceId() + " (" + item.getServiceName() + ")");
            } else {
                String sql = """
                        INSERT INTO [decor_services] ([service_code], [service_name], [category], [unit_price])
                        VALUES (?, ?, ?, ?)
                        """;
                int newId;
                try (PreparedStatement ps = conn.prepareStatement(sql, Statement.RETURN_GENERATED_KEYS)) {
                    ps.setString(1, item.getServiceCode());
                    ps.setNString(2, item.getServiceName());
                    ps.setNString(3, item.getCategory());
                    ps.setBigDecimal(4, item.getUnitPrice());
                    ps.executeUpdate();
                    try (ResultSet keys = ps.getGeneratedKeys()) {
                        newId = keys.next() ? keys.getInt(1) : 0;
                    }
                }
                logStaffAudit(conn, actorStaffId, "CREATE", "decor_services", newId,
                        "Thêm dịch vụ trang trí: " + item.getServiceName());
            }
        });
    }

    public boolean deleteDecorService(int serviceId, int actorStaffId) throws SQLException {
        return DBContext.executeInTransaction(conn -> {
            try (PreparedStatement ps = conn.prepareStatement(
                    "SELECT TOP 1 1 FROM [booking_decor_details] WHERE [service_id] = ?")) {
                ps.setInt(1, serviceId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next()) return false;
                }
            }
            try (PreparedStatement ps = conn.prepareStatement("DELETE FROM [decor_services] WHERE [service_id] = ?")) {
                ps.setInt(1, serviceId);
                ps.executeUpdate();
            }
            logStaffAudit(conn, actorStaffId, "DELETE", "decor_services", serviceId, "Xóa dịch vụ trang trí #" + serviceId);
            return true;
        });
    }

    // ---------- Booking Decor Requests (Staff Approval & Master Booking Persistence) ----------

    public List<BookingDecorRequest> findAllDecorRequests(String statusFilter) throws SQLException {
        List<BookingDecorRequest> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection()) {
            ensureSchemaUpgraded(conn);
            StringBuilder sql = new StringBuilder("""
                    SELECT r.*,
                           ISNULL(t.[theme_name], ISNULL(r.[custom_theme_title], N'Thiết kế riêng theo yêu cầu')) AS theme_name,
                           ISNULL(t.[base_price], 0) AS theme_base_price,
                           ISNULL((SELECT SUM(d.[quantity] * d.[unit_price])
                                   FROM [booking_decor_details] d
                                   WHERE d.[decor_request_id] = r.[decor_request_id]), 0) AS services_total,
                           b.[booking_code], b.[booking_date], b.[booker_name],
                           """ + EventOperationsDAO.progressSql("b", EventOperationsDAO.SVC_DECOR) + """
                     AS [progress_status]
                    FROM [booking_decor_requests] r
                    LEFT JOIN [romantic_themes] t ON r.[theme_id] = t.[theme_id]
                    LEFT JOIN [booking_service_links] l ON r.[decor_request_id] = l.[decor_request_id]
                    LEFT JOIN [bookings] b ON l.[booking_id] = b.[booking_id]
                    WHERE 1=1
                    """);
            if (statusFilter != null && !statusFilter.isBlank()) {
                sql.append(" AND r.[status] = ? ");
            }
            sql.append(" ORDER BY r.[decor_request_id] DESC");

            try (PreparedStatement ps = conn.prepareStatement(sql.toString())) {
                if (statusFilter != null && !statusFilter.isBlank()) {
                    ps.setNString(1, statusFilter.trim());
                }
                try (ResultSet rs = ps.executeQuery()) {
                    Set<String> cols = null;
                    while (rs.next()) {
                        if (cols == null) cols = getColumns(rs);
                        BookingDecorRequest req = new BookingDecorRequest();
                        req.setDecorRequestId(rs.getInt("decor_request_id"));
                        req.setThemeId(getNullableInt(rs, "theme_id"));
                        req.setColorTone(rs.getNString("color_tone"));
                        req.setTableStyle(rs.getNString("table_style"));
                        req.setCustomTextContent(rs.getNString("custom_text_content"));
                        req.setCustomUploadedPhotoUrl(rs.getNString("custom_uploaded_photo_url"));
                        req.setKeepSecret(rs.getBoolean("keep_secret"));
                        req.setSetupDeadlineTime(getLocalTime(rs, "setup_deadline_time"));
                        req.setCustomDesignProofUrl(rs.getNString("custom_design_proof_url"));
                        req.setStatus(rs.getNString("status"));
                        if (cols.contains("is_custom_theme")) req.setCustomTheme(rs.getBoolean("is_custom_theme"));
                        if (cols.contains("custom_theme_title")) req.setCustomThemeTitle(rs.getNString("custom_theme_title"));
                        if (cols.contains("custom_theme_idea")) req.setCustomThemeIdea(rs.getNString("custom_theme_idea"));
                        if (cols.contains("selected_sample_image_url")) req.setSelectedSampleImageUrl(rs.getNString("selected_sample_image_url"));
                        if (cols.contains("decor_style_id")) req.setDecorStyleId(getNullableInt(rs, "decor_style_id"));
                        if (cols.contains("decor_style_fee")) req.setDecorStyleFee(getBigDecimalOrZero(rs, "decor_style_fee"));
                        if (cols.contains("customer_confirmed")) req.setCustomerConfirmed(rs.getBoolean("customer_confirmed"));
                        req.setThemeName(rs.getNString("theme_name"));
                        req.setThemeBasePrice(getBigDecimalOrZero(rs, "theme_base_price"));
                        req.setServicesTotalCost(getBigDecimalOrZero(rs, "services_total"));
                        req.setBookingCode(rs.getString("booking_code"));
                        req.setBookingDate(getLocalDate(rs, "booking_date"));
                        req.setProgressStatus(rs.getString("progress_status"));
                        req.setBookerName(rs.getNString("booker_name"));
                        list.add(req);
                    }
                }
            }
            attachDecorDetails(conn, list);
        }
        return list;
    }

    private void attachDecorDetails(Connection conn, List<BookingDecorRequest> requests) throws SQLException {
        if (requests == null || requests.isEmpty()) return;
        Map<Integer, BookingDecorRequest> map = new LinkedHashMap<>();
        StringBuilder in = new StringBuilder();
        for (int i = 0; i < requests.size(); i++) {
            map.put(requests.get(i).getDecorRequestId(), requests.get(i));
            if (i > 0) in.append(",");
            in.append("?");
        }
        String sql = """
                SELECT d.[decor_request_id], d.[service_id], d.[quantity], d.[unit_price],
                       s.[service_name], s.[category]
                FROM [booking_decor_details] d
                INNER JOIN [decor_services] s ON d.[service_id] = s.[service_id]
                WHERE d.[decor_request_id] IN (""" + in + ") ORDER BY d.[decor_request_id], s.[category]";
        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            int idx = 1;
            for (Integer id : map.keySet()) ps.setInt(idx++, id);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    BookingDecorRequest owner = map.get(rs.getInt("decor_request_id"));
                    if (owner != null) {
                        BookingDecorRequest.DecorDetailItem d = new BookingDecorRequest.DecorDetailItem();
                        d.setServiceId(rs.getInt("service_id"));
                        d.setServiceName(rs.getNString("service_name"));
                        d.setCategory(rs.getNString("category"));
                        d.setQuantity(rs.getInt("quantity"));
                        d.setUnitPrice(getBigDecimalOrZero(rs, "unit_price"));
                        owner.getDetails().add(d);
                    }
                }
            }
        }
    }

    public void updateDecorRequestReview(int decorRequestId, String status, String proofUrl, int actorStaffId)
            throws SQLException {
        DBContext.executeInTransactionVoid(conn -> {
            String sql = proofUrl != null && !proofUrl.isBlank()
                    ? "UPDATE [booking_decor_requests] SET [status] = ?, [custom_design_proof_url] = ? WHERE [decor_request_id] = ?"
                    : "UPDATE [booking_decor_requests] SET [status] = ? WHERE [decor_request_id] = ?";
            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                ps.setNString(1, status);
                if (proofUrl != null && !proofUrl.isBlank()) {
                    ps.setNString(2, proofUrl);
                    ps.setInt(3, decorRequestId);
                } else {
                    ps.setInt(2, decorRequestId);
                }
                ps.executeUpdate();
            }
            // Dong bo voi Quan ly dat ban: duyet -> hang muc trang tri xong; chuyen lai cho duyet / tu choi -> mo lai
            try (PreparedStatement ps = conn.prepareStatement(
                    "SELECT [booking_id] FROM [booking_service_links] WHERE [decor_request_id] = ?")) {
                ps.setInt(1, decorRequestId);
                try (java.sql.ResultSet rs = ps.executeQuery()) {
                    while (rs.next()) {
                        EventOperationsDAO.setServiceChecklist(conn, rs.getInt(1), EventOperationsDAO.SVC_DECOR,
                                "APPROVED".equalsIgnoreCase(status), actorStaffId);
                    }
                }
            }
            logStaffAudit(conn, actorStaffId, "UPDATE", "booking_decor_requests", decorRequestId,
                    "Duyệt yêu cầu trang trí #" + decorRequestId + " -> " + status);
        });
    }

    /**
     * Participates in the Master Booking Transaction to persist
     * [booking_decor_requests] and [booking_decor_details], returning decor_request_id & exact computed cost.
     */
    public record PersistedDecor(int decorRequestId, BigDecimal totalDecorCost) {}

    public PersistedDecor insertDecorForBooking(Connection conn, BookingDraft draft) throws SQLException {
        ensureSchemaUpgraded(conn);
        BigDecimal totalCost = BigDecimal.ZERO;

        if (draft.getThemeId() != null) {
            try (PreparedStatement ps = conn.prepareStatement(
                    "SELECT [base_price] FROM [romantic_themes] WHERE [theme_id] = ?")) {
                ps.setInt(1, draft.getThemeId());
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next()) totalCost = totalCost.add(getBigDecimalOrZero(rs, "base_price"));
                }
            }
        }

        BigDecimal styleFee = BigDecimal.ZERO;
        if (draft.getDecorStyleId() != null) {
            try (PreparedStatement ps = conn.prepareStatement(
                    "SELECT [surcharge_price] FROM [decor_styles] WHERE [style_id] = ?")) {
                ps.setInt(1, draft.getDecorStyleId());
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next()) {
                        styleFee = getBigDecimalOrZero(rs, "surcharge_price");
                        totalCost = totalCost.add(styleFee);
                    }
                }
            }
        }

        String effectiveColor = (draft.getColorTone() != null && !draft.getColorTone().isBlank())
                ? draft.getColorTone()
                : draft.getThemeColorTone();

        String insertReqSql = """
                INSERT INTO [booking_decor_requests]
                    ([theme_id], [color_tone], [table_style], [custom_text_content],
                     [custom_uploaded_photo_url], [keep_secret], [setup_deadline_time], [status],
                     [is_custom_theme], [custom_theme_title], [custom_theme_idea],
                     [selected_sample_image_url], [decor_style_id], [decor_style_fee], [customer_confirmed])
                VALUES (?, ?, ?, ?, ?, ?, ?, 'PENDING', ?, ?, ?, ?, ?, ?, ?)
                """;
        int decorRequestId;
        try (PreparedStatement ps = conn.prepareStatement(insertReqSql, Statement.RETURN_GENERATED_KEYS)) {
            setNullableInt(ps, 1, draft.getThemeId());
            setNullableNString(ps, 2, effectiveColor);
            setNullableNString(ps, 3, draft.getTableStyle());
            setNullableNString(ps, 4, draft.getCustomTextContent());
            setNullableNString(ps, 5, draft.getCustomUploadedPhotoUrl());
            ps.setBoolean(6, draft.isKeepSecret());
            setNullableTime(ps, 7, draft.getSetupDeadlineTime());
            ps.setBoolean(8, draft.isCustomThemeRequested());
            setNullableNString(ps, 9, draft.getCustomThemeTitle());
            setNullableNString(ps, 10, draft.getCustomThemeIdea());
            setNullableNString(ps, 11, draft.getSelectedSampleImageUrl());
            setNullableInt(ps, 12, draft.getDecorStyleId());
            ps.setBigDecimal(13, styleFee);
            ps.setBoolean(14, draft.isDecorConfirmed());
            ps.executeUpdate();
            try (ResultSet keys = ps.getGeneratedKeys()) {
                if (!keys.next()) throw new SQLException("Failed creating booking_decor_requests.");
                decorRequestId = keys.getInt(1);
            }
        }

        if (draft.getDecorServiceQuantities() != null && !draft.getDecorServiceQuantities().isEmpty()) {
            String priceSql = "SELECT [unit_price] FROM [decor_services] WHERE [service_id] = ?";
            String detailSql = """
                    INSERT INTO [booking_decor_details] ([decor_request_id], [service_id], [quantity], [unit_price])
                    VALUES (?, ?, ?, ?)
                    """;
            for (Map.Entry<Integer, Integer> entry : draft.getDecorServiceQuantities().entrySet()) {
                int serviceId = entry.getKey();
                int qty = entry.getValue() != null ? entry.getValue() : 0;
                if (qty <= 0) continue;

                BigDecimal unitPrice = BigDecimal.ZERO;
                try (PreparedStatement ps = conn.prepareStatement(priceSql)) {
                    ps.setInt(1, serviceId);
                    try (ResultSet rs = ps.executeQuery()) {
                        if (!rs.next()) continue;
                        unitPrice = getBigDecimalOrZero(rs, "unit_price");
                    }
                }
                try (PreparedStatement ps = conn.prepareStatement(detailSql)) {
                    ps.setInt(1, decorRequestId);
                    ps.setInt(2, serviceId);
                    ps.setInt(3, qty);
                    ps.setBigDecimal(4, unitPrice);
                    ps.executeUpdate();
                }
                totalCost = totalCost.add(unitPrice.multiply(BigDecimal.valueOf(qty)));
            }
        }

        return new PersistedDecor(decorRequestId, totalCost);
    }

    private void attachGalleries(Connection conn, List<RomanticTheme> themes) throws SQLException {
        if (themes == null || themes.isEmpty()) return;
        Map<Integer, RomanticTheme> map = new LinkedHashMap<>();
        StringBuilder in = new StringBuilder();
        for (int i = 0; i < themes.size(); i++) {
            map.put(themes.get(i).getThemeId(), themes.get(i));
            if (i > 0) in.append(",");
            in.append("?");
        }
        String sql = "SELECT * FROM [theme_gallery] WHERE [theme_id] IN (" + in + ") ORDER BY [is_primary] DESC, [gallery_id] ASC";
        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            int idx = 1;
            for (Integer id : map.keySet()) ps.setInt(idx++, id);
            try (ResultSet rs = ps.executeQuery()) {
                Set<String> cols = null;
                while (rs.next()) {
                    if (cols == null) cols = getColumns(rs);
                    ThemeGallery g = mapGallery(rs, cols);
                    RomanticTheme owner = map.get(g.getThemeId());
                    if (owner != null) owner.getGallery().add(g);
                }
            }
        }
    }

    private ThemeGallery mapGallery(ResultSet rs, Set<String> cols) throws SQLException {
        ThemeGallery g = new ThemeGallery();
        g.setGalleryId(rs.getInt("gallery_id"));
        g.setThemeId(rs.getInt("theme_id"));
        g.setImageUrl(rs.getNString("image_url"));
        g.setColorTone(rs.getNString("color_tone"));
        if (cols.contains("caption")) g.setCaption(rs.getNString("caption"));
        if (cols.contains("is_primary")) g.setPrimaryImage(rs.getBoolean("is_primary"));
        return g;
    }
}
